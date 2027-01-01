import { randomUUID } from "node:crypto";

const phonePattern = /^\+998\d{9}$/;
const datePattern = /^\d{4}-\d{2}-\d{2}$/;
const timePattern = /^\d{2}:\d{2}$/;
const tokenPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export class OrderError extends Error {
  constructor(code) {
    super(code);
    this.code = code;
  }
}

export async function createOrder(pool, payload) {
  if (!payload || typeof payload !== "object" || Array.isArray(payload)) {
    throw new OrderError("BAD_REQUEST");
  }

  const token = String(payload.token ?? "");
  const method = payload.method;
  if (!tokenPattern.test(token) || !["delivery", "pickup"].includes(method)) {
    throw new OrderError("BAD_REQUEST");
  }

  const client = await pool.connect();
  try {
    await client.query("begin");
    await client.query("select pg_advisory_xact_lock(hashtext($1))", [token]);
    const existing = await client.query(
      "select * from orders where access_token = $1",
      [token],
    );
    if (existing.rowCount) {
      const order = await readOrder(client, existing.rows[0]);
      await client.query("commit");
      return order;
    }

    const settings = await readSettings(client);
    if (settings.orders_enabled === false) throw new OrderError("ORDERS_DISABLED");

    const name = String(payload.customer_name ?? "").trim();
    const phone = String(payload.customer_phone ?? "").replace(/[^0-9+]/g, "");
    const payment = String(payload.payment ?? "").trim();
    if (name.length < 2 || name.length > 60) throw new OrderError("BAD_NAME");
    if (!phonePattern.test(phone)) throw new OrderError("BAD_PHONE");
    const allowedPayments = method === "delivery" ? ["Karta"] : ["Karta", "Naqd"];
    if (!allowedPayments.includes(payment)) throw new OrderError("BAD_PAYMENT");

    const branchResult = await client.query(
      "select * from branches where id = $1 and active for update",
      [payload.branch_id],
    );
    const branch = branchResult.rows[0];
    if (!branch) throw new OrderError("BRANCH_UNAVAILABLE");

    const recent = await client.query(
      "select count(*)::integer as count from orders where customer_phone = $1 and created_at > now() - interval '1 hour'",
      [phone],
    );
    if (recent.rows[0].count >= 5) throw new OrderError("TOO_MANY_ORDERS");

    const items = normalizeItems(payload.items);
    const inventory = await client.query(
      `select p.id, p.name, p.price, p.active, p.category_id, c.active as category_active,
              c.lead_days, a.price_override, a.in_stock, a.quantity
       from products p
       join categories c on c.id = p.category_id
       join product_branch_availability a on a.product_id = p.id
       join branch_menu_products menu on menu.product_id = p.id and menu.branch_id = a.branch_id
       where p.id = any($1::text[]) and a.branch_id = $2
         and menu.category_enabled and menu.product_enabled
         and (p.clopos_id is null or exists (
           select 1 from clopos_stock s
           where s.item_id = p.clopos_id and s.branch_id = a.branch_id and s.active
         ))
       for update of a`,
      [items.map((item) => item.product_id), branch.id],
    );
    const byId = new Map(inventory.rows.map((row) => [row.id, row]));
    if (items.some((item) => {
      const row = byId.get(item.product_id);
      return !row || !row.active || !row.category_active || !row.in_stock;
    })) {
      throw new OrderError("ITEM_UNAVAILABLE");
    }

    let itemsTotal = 0;
    let leadDays = 0;
    const lines = items.map((item) => {
      const product = byId.get(item.product_id);
      if (product.quantity != null && product.quantity < item.quantity) {
        throw new OrderError("NOT_ENOUGH");
      }
      const unitPrice = product.price_override ?? product.price;
      itemsTotal += unitPrice * item.quantity;
      leadDays = Math.max(leadDays, product.lead_days ?? 0);
      return {
        product_id: product.id,
        name: product.name,
        quantity: item.quantity,
        price: unitPrice,
      };
    });

    const wantedDate = String(payload.wanted_date ?? "");
    const wantedTime = String(payload.wanted_time ?? "");
    if (!isValidDate(wantedDate) || !isValidTime(wantedTime)) {
      throw new OrderError("BAD_TIME");
    }
    const nowResult = await client.query(
      `select now() at time zone 'Asia/Tashkent' as local_now,
              ($1::date + $2::time) < (now() at time zone 'Asia/Tashkent') + interval '2 hours' as too_early,
              $1::date < (now() at time zone 'Asia/Tashkent')::date + $3::integer as before_lead,
              $1::date > (now() at time zone 'Asia/Tashkent')::date + 60 as too_far`,
      [wantedDate, wantedTime, leadDays],
    );
    const { too_early: tooEarly, before_lead: beforeLead, too_far: tooFar } = nowResult.rows[0];
    if (tooEarly || beforeLead) throw new OrderError("TOO_EARLY");
    if (tooFar) throw new OrderError("BAD_DATE");
    const hoursResult = await client.query(
      `select $1::time as wanted, $2::time as opens, $3::time as closes,
              (now() at time zone 'Asia/Tashkent')::date = $4::date as is_today`,
      [wantedTime, branch.opens_at, branch.closes_at, wantedDate],
    );
    const hours = hoursResult.rows[0];
    if (hours.wanted < hours.opens || (hours.closes > hours.opens && hours.wanted > hours.closes)) {
      throw new OrderError("BAD_TIME");
    }
    if (hours.is_today) {
      const openNow = await client.query(
        `select (now() at time zone 'Asia/Tashkent')::time >= $1::time
                and ($2::time <= $1::time or (now() at time zone 'Asia/Tashkent')::time < $2::time) as open_now`,
        [branch.opens_at, branch.closes_at],
      );
      if (!openNow.rows[0].open_now) throw new OrderError("BRANCH_CLOSED");
    }

    let deliveryFee = 0;
    let deliveryZone = "";
    let latitude = numberOrNull(payload.latitude);
    let longitude = numberOrNull(payload.longitude);
    let address = String(payload.address ?? "").trim().slice(0, 300);
    if (method === "delivery") {
      if (!branch.delivery_enabled) throw new OrderError("DELIVERY_DISABLED");
      if (latitude == null || longitude == null ||
          latitude < 37 || latitude > 46 || longitude < 55 || longitude > 74) {
        throw new OrderError("BAD_LOCATION");
      }
      const zones = deliveryZonesFor(settings, branch);
      if (zones.length) {
        const zone = zones.find((value) => value.id === payload.zone_id);
        if (!zone) throw new OrderError("BAD_ZONE");
        deliveryZone = zone.name;
        deliveryFee = Number(zone.fee);
      } else {
        deliveryFee = Math.max(0, settingNumber(settings.delivery_fee, 15000));
      }
      const radius = settingNumber(settings.delivery_radius_km, 0);
      if (!zones.length && radius > 0 && branch.latitude != null && branch.longitude != null &&
          distanceKm(branch.latitude, branch.longitude, latitude, longitude) > radius) {
        throw new OrderError("TOO_FAR");
      }
    } else {
      latitude = null;
      longitude = null;
      address = "";
    }

    const promoCode = String(payload.promo_code ?? "").trim().toUpperCase();
    let discount = 0;
    if (promoCode) {
      const promoResult = await client.query(
        `select * from promos
         where upper(code) = $1 and active and discount_percent > 0
           and (starts_at is null or starts_at <= now())
           and (ends_at is null or ends_at >= now())
         order by sort_order limit 1`,
        [promoCode],
      );
      const promo = promoResult.rows[0];
      if (!promo) throw new OrderError("BAD_PROMO");
      if (promo.first_order_only) {
        const prior = await client.query(
          "select 1 from orders where customer_phone = $1 and status <> 'cancelled' limit 1",
          [phone],
        );
        if (prior.rowCount) throw new OrderError("PROMO_FIRST_ONLY");
      }
      discount = Math.floor(itemsTotal * promo.discount_percent / 100);
    }

    const total = itemsTotal - discount + deliveryFee;
    if (payload.expected_total != null && Number(payload.expected_total) !== total) {
      throw new OrderError("PRICE_CHANGED");
    }

    const inserted = await client.query(
      `insert into orders (
         number, method, branch_id, customer_name, customer_phone, address, delivery_zone,
         latitude, longitude, courier_note, comment, payment, wanted_date, wanted_time,
         items_total, delivery_fee, discount, promo_code, total, status, access_token
       ) values (
         'TH-' || nextval('order_number_seq'), $1, $2, $3, $4, nullif($5, ''), $6,
         $7, $8, $9, $10, $11, $12::date, $13::time, $14, $15, $16, nullif($17, ''),
         $18, 'new', $19::uuid
       ) returning *`,
      [
        method, branch.id, name, phone, address, deliveryZone, latitude, longitude,
        String(payload.courier_note ?? "").trim().slice(0, 300),
        String(payload.comment ?? "").trim().slice(0, 500), payment, wantedDate,
        wantedTime, itemsTotal, deliveryFee, discount, promoCode, total, token,
      ],
    );
    const order = inserted.rows[0];
    for (const item of lines) {
      await client.query(
        `insert into order_items (order_id, product_id, product_name, quantity, unit_price)
         values ($1, $2, $3, $4, $5)`,
        [order.id, item.product_id, item.name, item.quantity, item.price],
      );
      await client.query(
        `update product_branch_availability
         set quantity = case when quantity is null then null else quantity - $3 end,
             in_stock = case when quantity is null then in_stock else quantity - $3 > 0 end
         where product_id = $1 and branch_id = $2`,
        [item.product_id, branch.id, item.quantity],
      );
    }

    const result = await readOrder(client, order);
    await client.query("commit");
    return result;
  } catch (error) {
    await client.query("rollback");
    throw error;
  } finally {
    client.release();
  }
}

export function deliveryZonesFor(settings, branch) {
  const configured = Array.isArray(settings.delivery_locations)
    ? settings.delivery_locations
    : [];
  if (configured.length) return configured;
  return Array.isArray(branch.delivery_zones) ? branch.delivery_zones : [];
}

export async function getOrders(pool, tokens) {
  if (!Array.isArray(tokens)) throw new OrderError("BAD_REQUEST");
  const safeTokens = tokens.slice(0, 50).filter((value) => tokenPattern.test(String(value)));
  if (!safeTokens.length) return [];
  const result = await pool.query(
    "select * from orders where access_token = any($1::uuid[]) order by created_at desc",
    [safeTokens],
  );
  return Promise.all(result.rows.map((row) => readOrder(pool, row)));
}

export async function cancelOrder(pool, token) {
  if (!tokenPattern.test(String(token))) throw new OrderError("BAD_REQUEST");
  const result = await pool.query(
    `update orders set status = 'cancelled', updated_at = now()
     where access_token = $1 and status = 'new' returning *`,
    [token],
  );
  if (!result.rowCount) throw new OrderError("CANNOT_CANCEL");
  return readOrder(pool, result.rows[0]);
}

async function readOrder(client, order) {
  const items = await client.query(
    `select product_id, product_name as name, quantity, unit_price as price
     from order_items where order_id = $1 order by product_name`,
    [order.id],
  );
  return {
    token: order.access_token,
    number: order.number,
    method: order.method,
    status: order.status,
    branch_id: order.branch_id,
    address: order.address,
    delivery_zone: order.delivery_zone,
    latitude: order.latitude,
    longitude: order.longitude,
    courier_note: order.courier_note,
    comment: order.comment,
    payment: order.payment,
    wanted_date: order.wanted_date,
    wanted_time: order.wanted_time?.toString().slice(0, 5) ?? null,
    items_total: order.items_total,
    delivery_fee: order.delivery_fee,
    discount: order.discount,
    promo_code: order.promo_code,
    total: order.total,
    created_at: order.created_at,
    items: items.rows,
  };
}

async function readSettings(client) {
  const result = await client.query("select key, value from settings");
  return Object.fromEntries(result.rows.map((row) => [row.key, row.value]));
}

export function normalizeItems(items) {
  if (!Array.isArray(items) || items.length < 1 || items.length > 50) {
    throw new OrderError("EMPTY_CART");
  }
  const quantities = new Map();
  for (const item of items) {
    const quantity = Number(item?.quantity);
    const productId = String(item?.product_id ?? "");
    if (!/^\d{1,2}$/.test(String(item?.quantity)) || quantity < 1 || !productId) {
      throw new OrderError("BAD_REQUEST");
    }
    quantities.set(productId, (quantities.get(productId) ?? 0) + quantity);
    if (quantities.get(productId) > 99) throw new OrderError("BAD_REQUEST");
  }
  return [...quantities].map(([product_id, quantity]) => ({ product_id, quantity }));
}

function settingNumber(value, fallback) {
  const number = Number(value);
  return Number.isFinite(number) ? number : fallback;
}

function numberOrNull(value) {
  if (value == null || value === "") return null;
  const number = Number(value);
  return Number.isFinite(number) ? number : null;
}

export function distanceKm(lat1, lon1, lat2, lon2) {
  const radians = (degrees) => degrees * Math.PI / 180;
  const a = Math.sin(radians(lat2 - lat1) / 2) ** 2 +
    Math.cos(radians(lat1)) * Math.cos(radians(lat2)) *
    Math.sin(radians(lon2 - lon1) / 2) ** 2;
  return 6371 * 2 * Math.asin(Math.min(1, Math.sqrt(a)));
}

function isValidDate(value) {
  if (!datePattern.test(value)) return false;
  const [year, month, day] = value.split("-").map(Number);
  const date = new Date(Date.UTC(year, month - 1, day));
  return date.getUTCFullYear() === year &&
    date.getUTCMonth() === month - 1 &&
    date.getUTCDate() === day;
}

function isValidTime(value) {
  if (!timePattern.test(value)) return false;
  const [hour, minute] = value.split(":").map(Number);
  return hour >= 0 && hour < 24 && minute >= 0 && minute < 60;
}

export function newOrderToken() {
  return randomUUID();
}
