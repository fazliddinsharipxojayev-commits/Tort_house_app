import express, { Router } from "express";
import {
  decryptSecret,
  encryptSecret,
  hashPassword,
  signToken,
  verifyPassword,
  verifyToken,
} from "./security.js";
import { publishCatalogChanged } from "./catalog_events.js";

const tables = {
  branches: ["id", "name", "address", "phone", "map_url", "latitude", "longitude", "opens_at", "closes_at", "delivery_enabled", "delivery_zones", "active", "sort_order"],
  categories: ["id", "name", "image_key", "lead_days", "active", "sort_order"],
  products: ["id", "category_id", "name", "price", "image_url", "description", "tag", "ingredients", "allergens", "active", "sort_order", "clopos_id", "clopos_price", "created_at"],
  product_branch_availability: ["product_id", "branch_id", "price_override", "in_stock", "quantity"],
  banners: ["id", "image_url", "title", "focus_y", "sort_order", "active", "created_at"],
  promos: ["id", "title", "subtitle", "code", "style", "cta_label", "cta_action", "discount_percent", "first_order_only", "sort_order", "active", "starts_at", "ends_at", "image_url"],
  settings: ["key", "value"],
  orders: ["id", "number", "method", "branch_id", "customer_name", "customer_phone", "address", "delivery_zone", "latitude", "longitude", "courier_note", "comment", "payment", "wanted_date", "wanted_time", "items_total", "delivery_fee", "discount", "promo_code", "total", "status", "was_ready", "access_token", "created_at", "updated_at"],
  clopos_branches: ["branch_id", "brand", "client_id", "venue_id", "integrator_id", "open_api_client_id", "open_api_installation_id", "enabled", "stock_at", "menu_at", "last_error", "error_at", "stock_count"],
  clopos_categories: ["id", "name", "app_category_id", "counted", "auto_import"],
  clopos_items: ["id", "name", "category_id", "price", "image_url", "active", "ignored"],
  clopos_stock: ["branch_id", "item_id", "price", "active", "quantity"],
};

const primaryKeys = {
  branches: ["id"],
  categories: ["id"],
  products: ["id"],
  product_branch_availability: ["product_id", "branch_id"],
  banners: ["id"],
  promos: ["id"],
  settings: ["key"],
  orders: ["id"],
  clopos_branches: ["branch_id"],
  clopos_categories: ["id"],
  clopos_items: ["id"],
  clopos_stock: ["branch_id", "item_id"],
};

const jsonColumns = {
  branches: new Set(["delivery_zones"]),
  settings: new Set(["value"]),
};

let cloposSchedule = Promise.resolve();
let cloposLoginTurn = Promise.resolve();
let cloposOpenApiLoginTurn = Promise.resolve();
const cloposWebhookSyncCooldown = new Map();
const cloposWebhookSyncing = new Set();
const catalogTables = new Set([
  "branches",
  "categories",
  "products",
  "product_branch_availability",
  "banners",
  "promos",
  "settings",
  "clopos_branches",
  "clopos_categories",
  "clopos_items",
  "clopos_stock",
]);

function publishTableChange(table) {
  if (catalogTables.has(table)) publishCatalogChanged();
}

async function removeCategoryReferences(client, categoryIds) {
  if (!categoryIds.length) return;
  const removed = new Set(categoryIds);
  const result = await client.query(
    "select key, value from settings where key = any($1::text[])",
    [["cake_order_category_ids", "product_recommendations"]],
  );
  for (const setting of result.rows) {
    let value = setting.value;
    if (setting.key === "cake_order_category_ids" && Array.isArray(value)) {
      value = value.filter((id) => !removed.has(id));
    } else if (setting.key === "product_recommendations" && Array.isArray(value)) {
      value = value.flatMap((rule) => {
        if (!rule || typeof rule !== "object" || Array.isArray(rule)) return [rule];
        const primary = Array.isArray(rule.primary_category_ids)
          ? rule.primary_category_ids.filter((id) => !removed.has(id))
          : [];
        const recommended = Array.isArray(rule.recommended_category_ids)
          ? rule.recommended_category_ids.filter((id) => !removed.has(id))
          : [];
        return primary.length && recommended.length
          ? [{ ...rule, primary_category_ids: primary, recommended_category_ids: recommended }]
          : [];
      });
    } else {
      continue;
    }
    await client.query(
      "update settings set value = $2::jsonb where key = $1",
      [setting.key, JSON.stringify(value)],
    );
  }
}

export function startCloposSyncSchedule(pool) {
  for (const [mode, interval] of [["stock", 2 * 60_000], ["menu", 30 * 60_000]]) {
    const timer = setInterval(() => {
      cloposSchedule = cloposSchedule
        .then(async () => {
          const result = await syncClopos(pool, { mode });
          publishCatalogChanged();
          return result;
        })
        .catch((error) => console.error(`Scheduled Clopos ${mode} sync failed:`, error));
    }, interval);
    timer.unref();
  }
}

export function createAdminRouter(pool) {
  const router = Router();

  router.use(async (request, response, next) => {
    try {
      const token = request.get("authorization")?.replace(/^Bearer\s+/i, "");
      const payload = verifyToken(token, requiredEnv("JWT_SECRET"));
      if (!payload) return response.status(401).json({ code: "AUTH_REQUIRED", message: "Kirish muddati tugagan." });
      const result = await pool.query(
        "select id, login, token_version from admin_accounts where id = $1",
        [payload.sub],
      );
      const account = result.rows[0];
      if (!account || account.token_version !== payload.ver) {
        return response.status(401).json({ code: "AUTH_REQUIRED", message: "Kirish muddati tugagan." });
      }
      request.admin = account;
      next();
    } catch (error) {
      next(error);
    }
  });

  router.get("/data/:table", async (request, response, next) => {
    try {
      const table = request.params.table;
      if (table === "admin_users") {
        return response.json([{ user_id: request.admin.id }]);
      }
      const columns = tables[table];
      if (!columns) return response.status(404).json(dbError("42P01", "Unknown table."));

      const { where, values } = buildWhere(request, columns);
      const order = buildOrder(request, columns);
      const limit = Math.max(1, Math.min(1000, Number(request.query.limit) || 1000));
      const offset = Math.max(0, Math.min(1000000, Number(request.query.offset) || 0));
      const result = await pool.query(
        `select * from ${quote(table)}${where}${order} limit ${limit} offset ${offset}`,
        values,
      );
      response.json(await addRelations(pool, table, result.rows, String(request.query.select ?? "")));
    } catch (error) {
      next(error);
    }
  });

  router.post("/data/:table", async (request, response, next) => {
    try {
      const table = request.params.table;
      const columns = tables[table];
      if (!columns) return response.status(404).json(dbError("42P01", "Unknown table."));
      const rows = Array.isArray(request.body) ? request.body : [request.body];
      if (!rows.length || rows.some((row) => !row || typeof row !== "object" || Array.isArray(row))) {
        return response.status(400).json(dbError("22023", "Invalid row payload."));
      }
      const inserted = [];
      for (const row of rows) inserted.push(await upsertRow(pool, table, columns, row, request.query.on_conflict));
      publishTableChange(table);
      response.status(201).json(await addRelations(pool, table, inserted, String(request.query.select ?? "")));
    } catch (error) {
      next(error);
    }
  });

  router.patch("/data/:table", async (request, response, next) => {
    try {
      const table = request.params.table;
      const columns = tables[table];
      if (!columns) return response.status(404).json(dbError("42P01", "Unknown table."));
      const { where, values } = buildWhere(request, columns);
      const entries = Object.entries(request.body ?? {}).filter(([key]) => columns.includes(key));
      if (!entries.length) return response.status(400).json(dbError("22023", "No valid fields to update."));
      const assignments = entries.map(([key, value], index) => `${quote(key)} = $${values.length + index + 1}`);
      const result = await pool.query(
        `update ${quote(table)} set ${assignments.join(", ")}${where} returning *`,
        [...values, ...entries.map(([key, value]) => databaseValue(table, key, value))],
      );
      publishTableChange(table);
      response.json(await addRelations(pool, table, result.rows, String(request.query.select ?? "")));
    } catch (error) {
      next(error);
    }
  });

  router.delete("/data/:table", async (request, response, next) => {
    try {
      const table = request.params.table;
      const columns = tables[table];
      if (!columns) return response.status(404).json(dbError("42P01", "Unknown table."));
      const { where, values } = buildWhere(request, columns);
      if (!where) return response.status(400).json(dbError("22023", "A delete filter is required."));
      let result;
      if (table === "categories") {
        const client = await pool.connect();
        try {
          await client.query("begin");
          await client.query(
            `delete from products
             where category_id in (select id from categories${where})`,
            values,
          );
          result = await client.query(
            `delete from categories${where} returning *`,
            values,
          );
          await removeCategoryReferences(client, result.rows.map((row) => row.id));
          await client.query("commit");
        } catch (error) {
          await client.query("rollback");
          throw error;
        } finally {
          client.release();
        }
      } else {
        result = await pool.query(
          `delete from ${quote(table)}${where} returning *`,
          values,
        );
      }
      publishTableChange(table);
      response.json(result.rows);
    } catch (error) {
      next(error);
    }
  });

  router.post("/rpc/:name", async (request, response, next) => {
    try {
      const result = await runAdminRpc(pool, request.params.name, request.body ?? {}, request.admin);
      if (request.params.name !== "branch_menu") publishCatalogChanged();
      response.json(result);
    } catch (error) {
      next(error);
    }
  });

  router.post("/functions/clopos-sync", async (request, response, next) => {
    try {
      const result = await syncClopos(pool, request.body ?? {});
      publishCatalogChanged();
      response.json(result);
    } catch (error) {
      next(error);
    }
  });

  router.post("/storage/:bucket/:path", express.raw({ type: "image/jpeg", limit: "8mb" }), async (request, response, next) => {
    try {
      const { bucket, path } = request.params;
      const contentType = request.get("content-type") ?? "";
      if (!["products", "banners", "promos"].includes(bucket) ||
          !/^[a-f0-9-]{36}\.jpg$/i.test(path) ||
          contentType !== "image/jpeg" ||
          !Buffer.isBuffer(request.body) || request.body.length === 0) {
        return response.status(400).json(dbError("BAD_IMAGE", "Invalid image."));
      }
      await pool.query(
        `insert into stored_images (bucket, path, content_type, data)
         values ($1, $2, $3, $4)
         on conflict (bucket, path) do update set content_type = excluded.content_type, data = excluded.data`,
        [bucket, path, contentType, request.body],
      );
      response.json({ Key: `${bucket}/${path}` });
    } catch (error) {
      next(error);
    }
  });

  return router;
}

export function createAuthRouter(pool) {
  const router = Router();

  router.post("/login", async (request, response, next) => {
    try {
      const login = String(request.body?.login ?? "").trim().toLowerCase();
      const password = String(request.body?.password ?? "");
      const attempts = await pool.query(
        "select attempts, blocked_until > now() as blocked from login_attempts where login = $1",
        [login],
      );
      if (attempts.rows[0]?.blocked) {
        return response.status(429).json(dbError("RATE_LIMIT", "Juda ko‘p urinish. Birozdan keyin qayta urinib ko‘ring."));
      }
      const result = await pool.query("select * from admin_accounts where login = $1", [login]);
      const account = result.rows[0];
      if (!account || !verifyPassword(password, account.password_salt, account.password_hash)) {
        await pool.query(
          `insert into login_attempts (login, attempts, blocked_until)
           values ($1, 1, null)
           on conflict (login) do update
             set attempts = case when login_attempts.blocked_until <= now() then 1 else login_attempts.attempts + 1 end,
                 blocked_until = case
                   when login_attempts.attempts + 1 >= 8 then now() + interval '5 minutes'
                   when login_attempts.blocked_until <= now() then null
                   else login_attempts.blocked_until
                 end`,
          [login],
        );
        return response.status(401).json(dbError("INVALID_LOGIN", "Login yoki parol noto‘g‘ri."));
      }
      await pool.query("delete from login_attempts where login = $1", [login]);
      response.json(authSession(account));
    } catch (error) {
      next(error);
    }
  });

  router.get("/me", authenticate(pool), (_request, response) => {
    response.json({ user: authUser(response.locals.account) });
  });

  router.post("/logout", authenticate(pool), async (request, response, next) => {
    try {
      await pool.query(
        "update admin_accounts set token_version = token_version + 1 where id = $1",
        [response.locals.account.id],
      );
      response.sendStatus(204);
    } catch (error) {
      next(error);
    }
  });

  router.put("/password", authenticate(pool), async (request, response, next) => {
    try {
      const password = String(request.body?.password ?? "");
      if (password.length < 12) {
        return response.status(400).json(dbError("WEAK_PASSWORD", "Parol kamida 12 belgidan iborat bo‘lsin."));
      }
      const hashed = hashPassword(password);
      await pool.query(
        `update admin_accounts
         set password_salt = $1, password_hash = $2, token_version = token_version + 1
         where id = $3`,
        [hashed.salt, hashed.hash, response.locals.account.id],
      );
      const result = await pool.query(
        "select id, login, token_version from admin_accounts where id = $1",
        [response.locals.account.id],
      );
      response.json(authSession(result.rows[0]));
    } catch (error) {
      next(error);
    }
  });

  return router;
}

export function authenticate(pool) {
  return async (request, response, next) => {
    try {
      const token = request.get("authorization")?.replace(/^Bearer\s+/i, "");
      const payload = verifyToken(token, requiredEnv("JWT_SECRET"));
      if (!payload) return response.status(401).json(dbError("AUTH_REQUIRED", "Kirish muddati tugagan."));
      const result = await pool.query(
        "select id, login, token_version from admin_accounts where id = $1",
        [payload.sub],
      );
      const account = result.rows[0];
      if (!account || account.token_version !== payload.ver) {
        return response.status(401).json(dbError("AUTH_REQUIRED", "Kirish muddati tugagan."));
      }
      response.locals.account = account;
      next();
    } catch (error) {
      next(error);
    }
  };
}

async function upsertRow(pool, table, columns, row, conflictQuery) {
  const entries = Object.entries(row).filter(([key]) => columns.includes(key));
  if (!entries.length) throw Object.assign(new Error("No valid fields to save."), { code: "22023" });
  const primary = (conflictQuery ? String(conflictQuery).split(",") : primaryKeys[table])
    .filter((column) => columns.includes(column));
  if (!primary?.length) throw Object.assign(new Error("Invalid conflict key."), { code: "22023" });
  const values = entries.map(([key, value]) => databaseValue(table, key, value));
  const placeholders = entries.map((_, index) => `$${index + 1}`);
  const updates = entries
    .filter(([key]) => !primary.includes(key))
    .map(([key]) => `${quote(key)} = excluded.${quote(key)}`);
  const onConflict = updates.length
    ? `do update set ${updates.join(", ")}`
    : "do nothing";
  const result = await pool.query(
    `insert into ${quote(table)} (${entries.map(([key]) => quote(key)).join(", ")})
     values (${placeholders.join(", ")})
     on conflict (${primary.map(quote).join(", ")}) ${onConflict}
     returning *`,
    values,
  );
  if (result.rows[0]) return result.rows[0];
  const keyValues = primary.map((key) => row[key]);
  const where = primary.map((key, index) => `${quote(key)} = $${index + 1}`).join(" and ");
  const existing = await pool.query(`select * from ${quote(table)} where ${where}`, keyValues);
  return existing.rows[0];
}

function databaseValue(table, column, value) {
  return jsonColumns[table]?.has(column) ? JSON.stringify(value) : value;
}

function buildWhere(request, columns) {
  const expressions = [];
  const values = [];
  for (const filter of asList(request.query.filter)) {
    let parsed;
    try {
      parsed = JSON.parse(filter);
    } catch {
      throw Object.assign(new Error("Invalid filter."), { code: "22023" });
    }
    const [column, operator, value] = parsed;
    if (!columns.includes(column)) throw Object.assign(new Error("Invalid filter column."), { code: "42703" });
    if (operator === "eq" || operator === "gte" || operator === "lte") {
      values.push(value);
      expressions.push(`${quote(column)} ${operator === "eq" ? "=" : operator === "gte" ? ">=" : "<="} $${values.length}`);
    } else if (operator === "in" && Array.isArray(value)) {
      values.push(value);
      expressions.push(`${quote(column)} = any($${values.length})`);
    } else if (operator === "not_in" && Array.isArray(value)) {
      values.push(value);
      expressions.push(`not (${quote(column)} = any($${values.length}))`);
    } else {
      throw Object.assign(new Error("Unsupported filter."), { code: "22023" });
    }
  }
  for (const disjunction of asList(request.query.or)) {
    const conditions = String(disjunction).split(",");
    const alternatives = [];
    for (const condition of conditions) {
      const match = /^([a-z_]+)\.ilike\.\*(.*)\*$/i.exec(condition);
      if (!match || !columns.includes(match[1])) {
        throw Object.assign(new Error("Invalid disjunction."), { code: "22023" });
      }
      const pattern = `%${match[2].replace(/[\\%_]/g, "\\$&")}%`;
      values.push(pattern);
      alternatives.push(`${quote(match[1])} ilike $${values.length} escape '\\'`);
    }
    if (alternatives.length) expressions.push(`(${alternatives.join(" or ")})`);
  }
  return { where: expressions.length ? ` where ${expressions.join(" and ")}` : "", values };
}

function buildOrder(request, columns) {
  const sorts = [];
  for (const order of asList(request.query.order)) {
    const [column, direction = "asc", nulls = "last"] = order.split(":");
    if (!columns.includes(column)) throw Object.assign(new Error("Invalid order column."), { code: "42703" });
    sorts.push(`${quote(column)} ${direction === "desc" ? "desc" : "asc"} nulls ${nulls === "first" ? "first" : "last"}`);
  }
  return sorts.length ? ` order by ${sorts.join(", ")}` : "";
}

async function addRelations(pool, table, rows, selection) {
  if (!rows.length) return rows;
  if (table === "products" && selection.includes("product_branch_availability")) {
    const ids = rows.map((row) => row.id);
    const result = await pool.query(
      "select * from product_branch_availability where product_id = any($1::text[])",
      [ids],
    );
    const grouped = groupBy(result.rows, "product_id");
    return rows.map((row) => ({ ...row, product_branch_availability: grouped.get(row.id) ?? [] }));
  }
  if (table === "orders") {
    const ids = rows.map((row) => row.id);
    const [items, branches] = await Promise.all([
      selection.includes("order_items")
        ? pool.query("select * from order_items where order_id = any($1::uuid[])", [ids])
        : Promise.resolve({ rows: [] }),
      selection.includes("branches")
        ? pool.query("select id, name from branches where id = any($1::text[])", [rows.map((row) => row.branch_id)])
        : Promise.resolve({ rows: [] }),
    ]);
    const grouped = groupBy(items.rows, "order_id");
    const branchMap = new Map(branches.rows.map((branch) => [branch.id, { name: branch.name }]));
    return rows.map((row) => ({
      ...row,
      ...(selection.includes("order_items") ? { order_items: grouped.get(row.id) ?? [] } : {}),
      ...(selection.includes("branches") ? { branches: branchMap.get(row.branch_id) ?? null } : {}),
    }));
  }
  if (table === "clopos_items" && selection.includes("clopos_stock")) {
    const result = await pool.query(
      "select * from clopos_stock where item_id = any($1::integer[])",
      [rows.map((row) => row.id)],
    );
    const grouped = groupBy(result.rows, "item_id");
    return rows.map((row) => ({ ...row, clopos_stock: grouped.get(row.id) ?? [] }));
  }
  return rows;
}

async function runAdminRpc(pool, name, args, admin) {
  if (name === "branch_menu") {
    const { rows } = await pool.query(
      `select c.id, c.name, c.active, h.category_id is null as enabled,
              coalesce(jsonb_agg(jsonb_build_object(
                'id', p.id, 'name', p.name, 'active', p.active,
                'enabled', m.product_enabled, 'quantity', m.quantity
              ) order by p.sort_order, p.name, p.id) filter (where p.id is not null), '[]') as products
       from categories c
       join branches b on b.id = $1
       left join branch_hidden_categories h on h.branch_id = b.id and h.category_id = c.id
       left join products p on p.category_id = c.id
       left join branch_menu_products m on m.branch_id = b.id and m.product_id = p.id
       where c.id not like 'clopos-category-%'
       group by c.id, c.name, c.active, c.sort_order, h.category_id
       order by c.sort_order, c.name, c.id`,
      [args.branch_id],
    );
    return rows;
  }
  if (name === "set_branch_menu") {
    const { branch_id, kind, id, enabled } = args;
    if (typeof branch_id !== "string" || !branch_id || typeof id !== "string" || !id ||
        typeof enabled !== "boolean" || !["category", "product"].includes(kind)) {
      throw Object.assign(new Error("Invalid branch menu selection"), { code: "22023" });
    }
    if (kind === "category") {
      await pool.query(enabled
        ? "delete from branch_hidden_categories where branch_id = $1 and category_id = $2"
        : "insert into branch_hidden_categories (branch_id, category_id) values ($1,$2) on conflict do nothing",
      [branch_id, id]);
    } else {
      await pool.query(
        `insert into branch_product_visibility (branch_id,product_id,visible) values ($1,$2,$3)
         on conflict (branch_id,product_id) do update set visible = excluded.visible`,
        [branch_id, id, enabled],
      );
    }
    return { enabled };
  }
  if (name === "set_product_branches") {
    const client = await pool.connect();
    try {
      await client.query("begin");
      for (const row of args.rows ?? []) {
        await client.query(
          `insert into product_branch_availability (product_id, branch_id, in_stock, price_override)
           values ($1, $2, $3, $4)
           on conflict (product_id, branch_id) do update
             set in_stock = excluded.in_stock, price_override = excluded.price_override`,
          [args.target_product, row.branch_id, row.in_stock ?? false, row.price_override ?? null],
        );
      }
      await client.query("commit");
      return null;
    } catch (error) {
      await client.query("rollback");
      throw error;
    } finally {
      client.release();
    }
  }
  if (name === "admin_cancel_order") {
    const requiredPin = process.env.ADMIN_CANCEL_PIN;
    if (!requiredPin) throw Object.assign(new Error("Cancellation PIN is not configured."), { code: "PIN_NOT_CONFIGURED" });
    const client = await pool.connect();
    try {
      await client.query("begin");
      const result = await client.query("select * from orders where id = $1 for update", [args.target]);
      const order = result.rows[0];
      if (!order) throw Object.assign(new Error("NOT_FOUND"), { code: "NOT_FOUND" });
      if (String(args.pin ?? "") !== requiredPin) throw Object.assign(new Error("BAD_PIN"), { code: "BAD_PIN" });
      await client.query("update orders set status = 'cancelled', updated_at = now() where id = $1", [order.id]);
      await client.query("commit");
      return null;
    } catch (error) {
      await client.query("rollback");
      throw error;
    } finally {
      client.release();
    }
  }
  if (name === "clopos_save_branch") {
    const branch = String(args.target_branch ?? "");
    const brand = String(args.brand ?? "").trim();
    const clientId = String(args.client_id ?? "").trim();
    const clientSecret = String(args.client_secret ?? "").trim();
    const openApiClientId = String(args.open_api_client_id ?? "").trim();
    const openApiClientSecret = String(args.open_api_client_secret ?? "").trim();
    const openApiInstallationId = String(args.open_api_installation_id ?? "").trim();
    const venueId = Number(args.venue_id);
    const openApiConfigured = Boolean(openApiClientId || openApiClientSecret || openApiInstallationId);
    if (!branch || !brand || !clientId || !Number.isInteger(venueId) || venueId < 1) {
      throw Object.assign(new Error("CLOPOS_FIELDS"), { code: "CLOPOS_FIELDS" });
    }
    if (
      openApiConfigured
      && (!openApiClientId || !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(openApiInstallationId))
    ) {
      throw Object.assign(
        new Error("Open API App Client ID va to‘g‘ri Installation ID birga kiritilishi kerak."),
        { code: "22023" },
      );
    }
    const existing = await pool.query(
      "select 1 from clopos_secrets where branch_id = $1",
      [branch],
    );
    if (!clientSecret && !existing.rowCount) {
      throw Object.assign(new Error("CLOPOS_SECRET"), { code: "CLOPOS_SECRET" });
    }
    let reusableOpenApiSecret = null;
    if (openApiConfigured && !openApiClientSecret) {
      const saved = await pool.query(
        `select secret.open_api_encrypted_secret, secret.open_api_iv, secret.open_api_auth_tag
         from clopos_branches branch
         join clopos_secrets secret using (branch_id)
         where branch.open_api_client_id = $1
           and secret.open_api_encrypted_secret is not null
         order by (branch.branch_id = $2) desc
         limit 1`,
        [openApiClientId, branch],
      );
      reusableOpenApiSecret = saved.rows[0] ?? null;
      if (!reusableOpenApiSecret) {
        throw Object.assign(
          new Error("Open API App Client Secret’ni kiriting."),
          { code: "22023" },
        );
      }
    }
    await pool.query(
      `insert into clopos_branches
         (branch_id, brand, client_id, venue_id, integrator_id,
          open_api_client_id, open_api_installation_id, enabled, last_error, error_at)
       values ($1, $2, $3, $4, $5, $6, $7, true, '', null)
       on conflict (branch_id) do update
         set brand = excluded.brand, client_id = excluded.client_id,
             venue_id = excluded.venue_id, integrator_id = excluded.integrator_id,
             open_api_client_id = excluded.open_api_client_id,
             open_api_installation_id = excluded.open_api_installation_id,
             enabled = true, last_error = '', error_at = null`,
      [
        branch,
        brand,
        clientId,
        venueId,
        String(args.integrator_id ?? "").trim(),
        openApiClientId,
        openApiInstallationId,
      ],
    );
    if (clientSecret) {
      const encrypted = encryptSecret(clientSecret, requiredEnv("CLOPOS_ENCRYPTION_KEY"));
      await pool.query(
        `insert into clopos_secrets (branch_id, encrypted_secret, iv, auth_tag)
         values ($1, $2, $3, $4)
         on conflict (branch_id) do update
           set encrypted_secret = excluded.encrypted_secret,
               iv = excluded.iv, auth_tag = excluded.auth_tag`,
        [branch, encrypted.encrypted, encrypted.iv, encrypted.authTag],
      );
    }
    if (openApiClientSecret) {
      const encrypted = encryptSecret(openApiClientSecret, requiredEnv("CLOPOS_ENCRYPTION_KEY"));
      await pool.query(
        `update clopos_secrets
         set open_api_encrypted_secret = $2, open_api_iv = $3, open_api_auth_tag = $4
         where branch_id = $1`,
        [branch, encrypted.encrypted, encrypted.iv, encrypted.authTag],
      );
    } else if (reusableOpenApiSecret && reusableOpenApiSecret.open_api_encrypted_secret) {
      await pool.query(
        `update clopos_secrets
         set open_api_encrypted_secret = $2, open_api_iv = $3, open_api_auth_tag = $4
         where branch_id = $1`,
        [
          branch,
          reusableOpenApiSecret.open_api_encrypted_secret,
          reusableOpenApiSecret.open_api_iv,
          reusableOpenApiSecret.open_api_auth_tag,
        ],
      );
    } else if (!openApiConfigured) {
      await pool.query(
        `update clopos_secrets
         set open_api_encrypted_secret = null, open_api_iv = null, open_api_auth_tag = null
         where branch_id = $1`,
        [branch],
      );
    }
    await pool.query("delete from clopos_tokens where branch_id = $1", [branch]);
    return null;
  }
  if (name === "clopos_remove_branch") {
    const branch = String(args.target_branch ?? "");
    await pool.query("delete from clopos_branches where branch_id = $1", [branch]);
    await pool.query(
      "update product_branch_availability set quantity = null where branch_id = $1 and quantity is not null",
      [branch],
    );
    return null;
  }
  if (name === "clopos_link") {
    const productId = String(args.target_product ?? "");
    const itemId = args.item == null ? null : Number(args.item);
    const linked = await pool.query("select clopos_id from products where id = $1", [productId]);
    if (!linked.rowCount) throw Object.assign(new Error("NOT_FOUND"), { code: "P0002" });
    await pool.query(
      `update clopos_items set ignored = true
       where id = $1 and id is distinct from $2`,
      [linked.rows[0].clopos_id, itemId],
    );
    await pool.query(
      "update products set clopos_id = $1, clopos_price = $2 where id = $3",
      [itemId, args.use_price !== false, productId],
    );
    if (itemId != null) await pool.query("update clopos_items set ignored = false where id = $1", [itemId]);
    else await pool.query("update product_branch_availability set quantity = null where product_id = $1", [productId]);
    await pool.query("select apply_clopos()");
    return null;
  }
  if (name === "clopos_map_category") {
    await pool.query(
      `update clopos_categories
       set app_category_id = nullif($1, ''), counted = $2, auto_import = false
       where id = $3`,
      [String(args.app_category ?? ""), args.is_counted !== false, Number(args.target)],
    );
    const result = await pool.query("select import_clopos_items() as added");
    await pool.query("select apply_clopos()");
    return result.rows[0].added;
  }
  if (name === "clopos_add_item") {
    const itemId = Number(args.item);
    const categoryId = String(args.app_category ?? "");
    const productId = `clopos-${itemId}`;
    const inserted = await pool.query(
      `insert into products
         (id, category_id, name, price, image_url, active, sort_order, clopos_id)
       select $1, $2, upper(left(btrim(item.name), 1)) || substr(btrim(item.name), 2),
              item.price, item.image_url, item.image_url <> '' and item.price > 0,
              (select coalesce(max(sort_order), 0) + 1 from products), item.id
       from clopos_items item where item.id = $3
       on conflict (id) do nothing
       returning id`,
      [productId, categoryId, itemId],
    );
    if (!inserted.rowCount) throw Object.assign(new Error("NOT_FOUND"), { code: "P0002" });
    await pool.query("update clopos_items set ignored = false where id = $1", [itemId]);
    await pool.query(
      `insert into product_branch_availability (product_id, branch_id, in_stock)
       select $1, branch_id, true from clopos_stock where item_id = $2 and active
       on conflict (product_id, branch_id) do nothing`,
      [productId, itemId],
    );
    await pool.query("select apply_clopos()");
    return productId;
  }
  throw Object.assign(new Error(`Unknown RPC: ${name}`), { code: "42883" });
}

export async function syncClopos(pool, body) {
  if (body.mode !== undefined && !["stock", "menu"].includes(body.mode)) {
    throw Object.assign(new Error("Invalid Clopos sync mode."), { code: "22023" });
  }
  const withMenu = body.mode === "menu";
  const branchResult = body.branch
    ? await pool.query(
        "select branch_id from clopos_branches where branch_id = $1 and enabled",
        [String(body.branch)],
      )
    : await pool.query("select branch_id from clopos_branches where enabled order by branch_id");
  const branches = branchResult.rows.map((row) => row.branch_id);
  if (body.branch && !branches.length) {
    return { ok: false, error: "Filial topilmadi yoki Clopos ulanmagan.", results: [] };
  }
  if (!branches.length) return { ok: true, results: [] };

  const results = [];
  if (withMenu) {
    for (const branch of branches) results.push(await syncCloposBranch(pool, branch, true));
  } else {
    results.push(...await Promise.all(branches.map((branch) => syncCloposBranch(pool, branch, false))));
  }
  return { ok: results.every((row) => row.ok), results };
}

export async function queueCloposStockSync(pool, installationId, venueId, sync = syncClopos) {
  const result = await pool.query(
    `select branch_id
     from clopos_branches
     where enabled and open_api_installation_id = $1 and venue_id = $2`,
    [installationId, venueId],
  );
  const now = Date.now();
  for (const [branchId, queuedAt] of cloposWebhookSyncCooldown) {
    if (now - queuedAt >= 10 * 60_000 && !cloposWebhookSyncing.has(branchId)) {
      cloposWebhookSyncCooldown.delete(branchId);
    }
  }

  let queued = 0;
  for (const row of result.rows) {
    const lastQueuedAt = cloposWebhookSyncCooldown.get(row.branch_id);
    if ((lastQueuedAt !== undefined && now - lastQueuedAt < 4_000) || cloposWebhookSyncing.has(row.branch_id)) {
      continue;
    }
    cloposWebhookSyncCooldown.set(row.branch_id, now);
    cloposWebhookSyncing.add(row.branch_id);
    queued += 1;
    setImmediate(() => {
      Promise.resolve()
        .then(() => sync(pool, { mode: "stock", branch: row.branch_id }))
        .then((syncResult) => {
          if (syncResult?.ok) publishCatalogChanged();
          if (!syncResult?.ok) {
            console.warn(`Clopos webhook stock sync failed for branch ${row.branch_id}.`);
          }
        })
        .catch((error) => {
          console.error(`Clopos webhook stock sync failed for branch ${row.branch_id}:`, error?.message ?? error);
        })
        .finally(() => cloposWebhookSyncing.delete(row.branch_id));
    });
  }
  return { matched: result.rows.length, queued };
}

async function syncCloposBranch(pool, branchId, withMenu) {
  try {
    const connection = await readCloposConnection(pool, branchId);
    if (!connection) throw new CloposProblem("Bu filial Clopos’ga ulanmagan.");
    const clopos = withMenu || !connection.open_api_installation_id
      ? new CloposClient(pool, connection)
      : null;
    let menu = null;
    if (withMenu) {
      const categories = categoriesOf(await clopos.all("categories"));
      const skipped = new Set(categories.filter((row) => /zakaz/i.test(row.name)).map((row) => row.id));
      const productRows = await clopos.all("products");
      const items = itemsOf(productRows, skipped);
      if (connection.open_api_installation_id) {
        const statuses = await new CloposOpenApiClient(pool, connection).venueStatuses();
        if (!items.some(item => statuses.has(item.id))) {
          throw new CloposProblem("Clopos filial menyusi mahsulotlar bilan mos kelmadi.");
        }
        // Keep brand metadata separate. A later venue must never disable a
        // product globally, and inventory alone cannot add it to a menu.
        for (const item of items) item.venue_active = statuses.get(item.id) === true;
      }
      menu = { categories: categories.filter((row) => !skipped.has(row.id)), items };
    }
    const stock = connection.open_api_installation_id
      ? await fetchOpenApiStock(pool, connection)
      : stockItemsOf(await clopos.all("products/stop-list"));

    const client = await pool.connect();
    let committed = false;
    try {
      await client.query("begin");
      if (menu) {
        await client.query("select store_clopos_menu($1, $2::jsonb, $3::jsonb)", [
          branchId,
          JSON.stringify(menu.categories),
          JSON.stringify(menu.items),
        ]);
        await client.query("select import_clopos_items()");
      }
      // Include newly enabled items on the same sync, even without inventory rows.
      if (connection.open_api_installation_id) {
        await addMissingCountedItems(client, branchId, stock);
      }
      const finishWithStockError = async (message) => {
        if (menu) await client.query("select apply_clopos()");
        await client.query(
          "update clopos_branches set last_error = $2, error_at = now() where branch_id = $1",
          [branchId, message],
        );
        await client.query("commit");
        committed = true;
        return { branch: branchId, ok: false, error: message, items: menu?.items.length ?? null, stock: stock.length };
      };
      if (!stock.length) {
        const message = connection.open_api_installation_id
          ? "Clopos Open API qoldiq ro‘yxati bo‘sh; eski qoldiq saqlandi."
          : "Eski Clopos API qoldiq bermadi; Open API qoldiq ulanishini sozlang. Eski qoldiq saqlandi.";
        return await finishWithStockError(
          message,
        );
      }
      const coverage = await client.query(
        `select count(*) filter (where stock.active)::int as required,
                count(*) filter (
                  where stock.active and exists (
                    select 1
                    from jsonb_to_recordset($2::jsonb) incoming(id integer)
                    where incoming.id = stock.item_id
                  )
                )::int as matched
         from clopos_stock stock
         left join clopos_items item on item.id = stock.item_id
         left join clopos_categories category on category.id = item.category_id
         where stock.branch_id = $1 and coalesce(category.counted, true)`,
        [branchId, JSON.stringify(stock)],
      );
      const required = Number(coverage.rows[0]?.required) || 0;
      const matched = Number(coverage.rows[0]?.matched) || 0;
      if (required > 0 && matched < required) {
        return await finishWithStockError(
          `Clopos qoldiq ma’lumotlari menyudagi mahsulotlar bilan mos kelmadi (${matched}/${required}); eski qoldiq saqlandi.`,
        );
      }
      await client.query("select store_clopos_stock($1, $2::jsonb)", [
        branchId,
        JSON.stringify(stock),
      ]);
      await client.query("select apply_clopos()");
      await client.query("commit");
      return { branch: branchId, ok: true, items: menu?.items.length ?? null, stock: stock.length };
    } catch (error) {
      if (!committed) await client.query("rollback");
      throw error;
    } finally {
      client.release();
    }
  } catch (error) {
    const message = error instanceof CloposProblem
      ? error.message
      : error?.message === "SHORT_MENU"
        ? "Clopos menyuni to‘liq bermadi, eski menyu saqlab qolindi."
        : error?.message === "EMPTY_STOCK"
          ? "Clopos qoldiq ro‘yxati bo‘sh; eski qoldiq saqlandi."
          : "Clopos ma’lumotini yangilab bo‘lmadi.";
    console.error(`Clopos sync failed for branch ${branchId}:`, error?.message ?? error);
    await pool.query(
      `update clopos_branches
       set last_error = $1, error_at = coalesce(error_at, now())
       where branch_id = $2`,
      [message, branchId],
    );
    return { branch: branchId, ok: false, error: message };
  }
}

async function readCloposConnection(pool, branchId) {
  const result = await pool.query(
    `select branch.branch_id, branch.brand, branch.client_id, branch.venue_id,
            branch.integrator_id, branch.open_api_client_id, branch.open_api_installation_id,
            secret.encrypted_secret, secret.iv, secret.auth_tag,
            secret.open_api_encrypted_secret, secret.open_api_iv, secret.open_api_auth_tag,
            case when token.expires_at > now() + interval '2 minutes'
                 then token.token end as token,
            case when token.open_api_expires_at > now() + interval '2 minutes'
                 then token.open_api_token end as open_api_token
     from clopos_branches branch
     left join clopos_secrets secret using (branch_id)
     left join clopos_tokens token
       on token.branch_id = branch.branch_id
      and (token.expires_at > now() + interval '2 minutes'
           or token.open_api_expires_at > now() + interval '2 minutes')
     where branch.branch_id = $1 and branch.enabled`,
    [branchId],
  );
  const row = result.rows[0];
  if (!row?.encrypted_secret) return null;
  return {
    branch: row.branch_id,
    brand: row.brand,
    client_id: row.client_id,
    venue_id: row.venue_id,
    integrator_id: row.integrator_id,
    open_api_client_id: row.open_api_client_id,
    open_api_installation_id: row.open_api_installation_id,
    client_secret: decryptSecret({
      encrypted: row.encrypted_secret,
      iv: row.iv,
      authTag: row.auth_tag,
    }, requiredEnv("CLOPOS_ENCRYPTION_KEY")),
    open_api_client_secret: row.open_api_encrypted_secret
      ? decryptSecret({
          encrypted: row.open_api_encrypted_secret,
          iv: row.open_api_iv,
          authTag: row.open_api_auth_tag,
        }, requiredEnv("CLOPOS_ENCRYPTION_KEY"))
      : "",
    token: row.token,
    open_api_token: row.open_api_token,
  };
}

async function fetchOpenApiStock(pool, connection) {
  const client = new CloposOpenApiClient(pool, connection);
  const rows = await client.allStock();
  const stock = new Map();
  for (const [index, row] of rows.entries()) {
    if (!row || typeof row !== "object" || Array.isArray(row)) {
      logOpenApiStockShape(rows, { index, row, invalidFields: ["row"] });
      throw new CloposProblem("Clopos Open API qoldiq javobidagi mahsulot yoki miqdor noto‘g‘ri.");
    }
    if (row.deletedAt != null) continue;
    const rawId = row.productId ?? row.product_id ?? row.product?.id ?? row.item_id ?? row.id ?? row.sku;
    if (rawId === null || rawId === undefined || (typeof rawId === "string" && !rawId.trim())) continue;
    const id = stockProductId(rawId);
    const quantity = safeStockNumber(row.quantity);
    const reserved = row.reserved === null || row.reserved === undefined
      ? 0
      : safeStockNumber(row.reserved);
    if (id === null || quantity === null || reserved === null) {
      const invalidFields = [];
      if (id === null) invalidFields.push("productId");
      if (quantity === null) invalidFields.push("quantity");
      if (reserved === null) invalidFields.push("reserved");
      logOpenApiStockShape(rows, { index, row, invalidFields });
      throw new CloposProblem("Clopos Open API qoldiq javobidagi mahsulot yoki miqdor noto‘g‘ri.");
    }
    stock.set(id, (stock.get(id) ?? 0) + quantity - reserved);
  }

  return [...stock].map(([id, quantity]) => ({ id, quantity: Math.max(0, quantity) }));
}

async function addMissingCountedItems(client, branchId, stock) {
  const present = new Set(stock.map(item => item.id));
  const countedItems = await client.query(
    `select stock.item_id
     from clopos_stock stock
     left join clopos_items item on item.id = stock.item_id
     left join clopos_categories category on category.id = item.category_id
     where stock.branch_id = $1 and stock.active and coalesce(category.counted, true)`,
    [branchId],
  );
  for (const row of countedItems.rows) {
    if (!present.has(row.item_id)) stock.push({ id: row.item_id, quantity: 0 });
  }
}

class CloposClient {
  constructor(pool, connection) {
    this.pool = pool;
    this.connection = connection;
    this.base = `${process.env.CLOPOS_API || "https://integrations.clopos.com/open-api"}${connection.integrator_id ? "/v2" : ""}`;
  }

  async token(rejected = "") {
    if (this.connection.token && this.connection.token !== rejected) return this.connection.token;
    const pending = cloposLoginTurn.then(async () => {
      if (this.connection.token && this.connection.token !== rejected) return this.connection.token;
      return this.login();
    });
    cloposLoginTurn = pending.catch(() => undefined);
    return pending;
  }

  async login() {
    const { client_secret: clientSecret, ...connection } = this.connection;
    if (!clientSecret) throw new CloposProblem("Client Secret kiritilmagan.");
    const { status, json } = await this.send(`${this.base}/auth`, {
      method: "POST",
      headers: { "content-type": "application/json", accept: "application/json" },
      body: JSON.stringify({
        client_id: connection.client_id,
        client_secret: clientSecret,
        brand: connection.brand,
        ...(connection.integrator_id
          ? { integrator_id: connection.integrator_id }
          : { venue_id: connection.venue_id }),
      }),
    });
    const token = typeof json.token === "string" ? json.token : "";
    if (!token) {
      throw new CloposProblem(
        `Clopos kalitni qabul qilmadi (${status}). Brend va ulanish ma’lumotlarini tekshiring.`,
      );
    }
    const life = Math.max(Number(json.expires_in) || 3600, 300);
    await this.pool.query(
      `insert into clopos_tokens (branch_id, token, expires_at)
       values ($1, $2, now() + $3 * interval '1 second')
       on conflict (branch_id) do update
         set token = excluded.token, expires_at = excluded.expires_at`,
      [connection.branch, token, life],
    );
    this.connection.token = token;
    return token;
  }

  async get(path, params = {}) {
    const query = new URLSearchParams(
      Object.entries(params).map(([key, value]) => [key, String(value)]),
    );
    const url = `${this.base}/${path}${query.size ? `?${query}` : ""}`;
    let rejected = "";
    for (let attempt = 0; ; attempt += 1) {
      const token = await this.token(rejected);
      const { status, json } = await this.send(url, {
        headers: {
          accept: "application/json",
          "x-token": token,
          "x-brand": this.connection.brand,
          "x-venue": String(this.connection.venue_id),
        },
      });
      if (status < 400 && json.success !== false) return json;
      if (status === 401 && attempt < 3) {
        rejected = token;
        this.connection.token = "";
        continue;
      }
      throw new CloposProblem(
        status === 401
          ? "Clopos ulanishni uzdi, keyingi yangilanishda qayta ulanamiz."
          : `Clopos xato qaytardi (${status}).`,
      );
    }
  }

  async all(path) {
    const found = new Map();
    const take = (json) => {
      let fresh = 0;
      for (const row of rowsOf(json)) {
        const id = String(row.id ?? "");
        if (id && !found.has(id)) {
          found.set(id, row);
          fresh += 1;
        }
      }
      return fresh;
    };
    const first = await this.get(path, { page: 1, limit: 100 });
    this.lastPage = first;
    if (take(first) === 0) return [];
    const total = Number(first.total) || 0;
    for (let page = 2; page <= 120; page += 4) {
      if (total > 0 && found.size >= total) break;
      const batch = await Promise.all(
        [0, 1, 2, 3].map((step) => this.get(path, { page: page + step, limit: 100 })),
      );
      if (batch.map(take).some((fresh) => fresh === 0)) break;
    }
    return [...found.values()];
  }

  async send(url, init) {
    for (let attempt = 0; attempt < 3; attempt += 1) {
      try {
        const response = await fetch(url, { ...init, signal: AbortSignal.timeout(20_000) });
        const text = await response.text();
        let json = {};
        try {
          json = JSON.parse(text);
        } catch {
          json = {};
        }
        if (response.status !== 429 && response.status < 500) {
          return {
            status: response.status,
            json,
            contentType: response.headers.get("content-type") ?? "",
          };
        }
        if (attempt === 2) throw new CloposProblem("Clopos vaqtincha javob bermayapti.");
      } catch (error) {
        if (error instanceof CloposProblem || attempt === 2) {
          throw error instanceof CloposProblem ? error : new CloposProblem("Clopos bilan aloqa uzildi.");
        }
      }
      await new Promise((resolve) => setTimeout(resolve, 800 * 2 ** attempt));
    }
    throw new CloposProblem("Clopos bilan aloqa uzildi.");
  }
}

class CloposOpenApiClient extends CloposClient {
  constructor(pool, connection) {
    super(pool, connection);
    this.base = (process.env.CLOPOS_OPEN_API || "https://open-api.clopos.com").replace(/\/+$/, "");
  }

  async token(rejected = "") {
    if (this.connection.open_api_token && this.connection.open_api_token !== rejected) {
      return this.connection.open_api_token;
    }
    const pending = cloposOpenApiLoginTurn.then(async () => {
      if (this.connection.open_api_token && this.connection.open_api_token !== rejected) {
        return this.connection.open_api_token;
      }
      return this.login();
    });
    cloposOpenApiLoginTurn = pending.catch(() => undefined);
    return pending;
  }

  async login(menuOnly = false) {
    const clientId = this.connection.open_api_client_id;
    const clientSecret = this.connection.open_api_client_secret;
    if (!clientId || !clientSecret) {
      throw new CloposProblem("Clopos Open API uchun Developer App Client ID va Secret kerak.");
    }
    const basic = Buffer.from(`${clientId}:${clientSecret}`).toString("base64");
    const { status, json } = await this.send(`${this.base}/oauth/token`, {
      method: "POST",
      headers: {
        accept: "application/json",
        authorization: `Basic ${basic}`,
        "content-type": "application/x-www-form-urlencoded",
      },
      body: new URLSearchParams({
        grant_type: "client_credentials",
        ...(menuOnly ? {
          audience: `install-${this.connection.open_api_installation_id}`,
          scope: "menu.products:read",
        } : {}),
      }),
    });
    const token = typeof json.access_token === "string" ? json.access_token : "";
    if (!token) {
      if (status === 401 || json.error === "invalid_client") {
        throw new CloposProblem("Clopos Developer App Client ID yoki Secret noto‘g‘ri.");
      }
      throw new CloposProblem(`Clopos Open API token bermadi (${status}).`);
    }
    // A narrowly scoped token belongs to this menu read only, never the stock client.
    if (menuOnly) return token;
    const life = Math.max(Number(json.expires_in) || 3600, 300);
    await this.pool.query(
      `insert into clopos_tokens (branch_id, token, expires_at, open_api_token, open_api_expires_at)
       values ($1, '', now(), $2, now() + $3 * interval '1 second')
       on conflict (branch_id) do update
         set open_api_token = excluded.open_api_token,
             open_api_expires_at = excluded.open_api_expires_at`,
      [this.connection.branch, token, life],
    );
    this.connection.open_api_token = token;
    return token;
  }

  async get(path, params) {
    const query = new URLSearchParams(
      Object.entries(params).map(([key, value]) => [key, String(value)]),
    );
    const url = `${this.base}/v1/${path}${query.size ? `?${query}` : ""}`;
    let rejected = "";
    for (let attempt = 0; ; attempt += 1) {
      const token = this.menuToken ?? await this.token(rejected);
      const { status, json } = await this.send(url, {
        headers: {
          accept: "application/json",
          authorization: `Bearer ${token}`,
          "x-installation-id": this.connection.open_api_installation_id,
          "x-venue-id": String(this.connection.venue_id),
        },
      });
      if (status < 400 && json.success !== false) return json;
      if (!this.menuToken && status === 401 && attempt < 2) {
        rejected = token;
        this.connection.open_api_token = "";
        await this.pool.query(
          "update clopos_tokens set open_api_token = null, open_api_expires_at = null where branch_id = $1",
          [this.connection.branch],
        );
        continue;
      }
      const problem = openApiError(status, json, path);
      if (path === "menu/products" && problem instanceof MenuPermissionError) {
        // An app token can still see the old grants after a reinstall.
        // Ask Clopos to explicitly authorize just the installation's menu.
        if (!this.menuToken) {
          this.menuToken = await this.login(true).catch(() => null);
          if (this.menuToken) continue;
        }
        // Check the actual installation grant. Never return raw auth responses.
        const identity = await this.get("whoami", {}).catch(() => null);
        const grant = identity?.data ?? identity;
        const scopes = grant?.scopes;
        const venues = grant?.venues;
        const required = String(json.message ?? json.error?.message ?? "")
          .match(/[a-z]+\.[a-z.-]+:read/g) ?? [];
        const reason = Array.isArray(scopes) && scopes.includes("menu.products:read")
          ? "Clopos menu.products:read ruxsatini tasdiqladi, lekin menyu so‘rovini rad etdi."
          : problem.message;
        const count = Array.isArray(scopes) ? scopes.length : "?";
        const venue = Array.isArray(venues) ? venues.includes(this.connection.venue_id) : "?";
        throw new CloposProblem(`${reason} (HTTP ${status}, scopes=${count}, venue=${venue}, required=${required.join(",")})`);
      }
      throw problem;
    }
  }

  async venueStatuses() {
    const statuses = new Map();
    let total;
    const invalid = () => new CloposProblem("Clopos filial menyusi to‘liq olinmadi. Eski menyu saqlandi.");
    do {
      const { data } = await this.get("menu/products", {
        limit: 100, offset: statuses.size, sort: "id asc",
      });
      if (!Array.isArray(data?.items) || !data.items.length ||
          !Number.isSafeInteger(data.total) || data.total < 1 || data.total > 100000 ||
          (total !== undefined && total !== data.total)) throw invalid();
      total = data.total;
      for (const row of data.items) {
        const id = stockProductId(row?.id);
        if (!id || statuses.has(id) || typeof row.status !== "boolean") throw invalid();
        statuses.set(id, row.status);
      }
    } while (statuses.size < total);
    if (statuses.size !== total) throw invalid();
    return statuses;
  }

  async allStock() {
    const rows = [];
    let total = null;
    for (let offset = 0; offset <= 10_000; offset += 100) {
      const json = await this.get("inventory/stock", { limit: 100, offset });
      const page = openApiStockPage(json);
      if (!page) {
        logOpenApiStockShape(json);
        throw new CloposProblem("Clopos Open API qoldiq javobining formati hujjatga mos emas.");
      }
      if (total === null) total = page.total;
      rows.push(...page.items);
      if (rows.length >= total) return rows;
      if (page.items.length === 0 || offset === 10_000) break;
    }
    throw new CloposProblem("Clopos Open API qoldiq ro‘yxati to‘liq olinmadi; eski qoldiq saqlandi.");
  }
}

class CloposProblem extends Error {}
class MenuPermissionError extends CloposProblem {}

function openApiError(status, json, path) {
  const error = typeof json.error === "string" ? json.error : json.error?.code;
  if (error === "insufficient_scope" || /insufficient.scope/i.test(String(json.message ?? ""))) {
    if (path === "menu/products") {
      return new MenuPermissionError("Clopos filial menyusi uchun menu.products:read ruxsati kerak. Oxirgi saqlangan menyu ko‘rsatilmoqda.");
    }
    return new CloposProblem("Clopos Open API ruxsati yetishmaydi. Developer Portal’da inventory.stock:read scope’ini qo‘shib, ilovani filialga qayta o‘rnating.");
  }
  if (error === "invalid_venue") {
    return new CloposProblem("Clopos Open API’da Venue ID ushbu installation uchun ruxsat etilmagan.");
  }
  if (error === "forbidden") {
    return new CloposProblem("Clopos Open API installation faol emas yoki ilovaga tegishli emas.");
  }
  const message = String(json.message ?? json.error_description ?? "").trim().slice(0, 180);
  return new CloposProblem(`Clopos Open API xato qaytardi (${status})${message ? `: ${message}` : "."}`);
}

function integer(value) {
  const number = Math.round(Number(value));
  return Number.isSafeInteger(number) && number > 0 && number < 2_000_000_000 ? number : 0;
}

function stockProductId(value) {
  if (
    (typeof value !== "number" && typeof value !== "string")
    || (typeof value === "string" && !value.trim())
  ) {
    return null;
  }
  const number = Number(value);
  return Number.isSafeInteger(number) && number > 0 && number < 2_000_000_000
    ? number
    : null;
}

function safeStockNumber(value) {
  if (
    (typeof value !== "number" && typeof value !== "string")
    || (typeof value === "string" && !value.trim())
  ) {
    return null;
  }
  const number = Number(value);
  return Number.isFinite(number) ? number : null;
}

function openApiStockPage(json) {
  if (!json || typeof json !== "object") return null;
  const data = Array.isArray(json) ? null : json.data;
  const items = Array.isArray(json)
    ? json
    : Array.isArray(json.items)
      ? json.items
      : Array.isArray(data)
        ? data
        : Array.isArray(data?.items)
          ? data.items
          : Array.isArray(data?.data)
            ? data.data
            : null;
  if (!items) return null;
  const rawTotal = data && !Array.isArray(data) ? data.total ?? json.total : json.total;
  const total = rawTotal === undefined || rawTotal === null ? items.length : Number(rawTotal);
  if (!Number.isSafeInteger(total) || total < 0) return null;
  return { items, total };
}

function logOpenApiStockShape(value, rejected = null) {
  console.warn(
    "Clopos Open API stock response parsing failed; response shape:",
    JSON.stringify({
      shape: openApiStockShape(value),
      ...(rejected ? {
        index: rejected.index,
        invalidFields: rejected.invalidFields,
        rejectedRow: openApiStockRow(rejected.row),
      } : {}),
    }),
  );
}

function openApiStockRow(row) {
  if (!row || typeof row !== "object" || Array.isArray(row)) return typeof row;
  const keys = ["id", "productId", "product_id", "item_id", "sku", "quantity", "reserved", "deletedAt"];
  const values = Object.fromEntries(
    keys
      .filter((key) => Object.hasOwn(row, key))
      .map((key) => [key, loggableStockValue(row[key])]),
  );
  if (row.product && typeof row.product === "object" && Object.hasOwn(row.product, "id")) {
    values.productIdNested = loggableStockValue(row.product.id);
  }
  return values;
}

function loggableStockValue(value) {
  if (value === null || typeof value === "number" || typeof value === "boolean") return value;
  if (typeof value === "string") return value.slice(0, 100);
  return typeof value;
}

function openApiStockShape(value) {
  if (Array.isArray(value)) return value.slice(0, 2).map(openApiStockShape);
  if (!value || typeof value !== "object") return typeof value;
  return Object.fromEntries(Object.entries(value).map(([key, item]) => [key, openApiStockShape(item)]));
}

function rowsOf(json) {
  if (Array.isArray(json.data)) return json.data;
  return Array.isArray(json.data?.data) ? json.data.data : [];
}

function stockItemsOf(json) {
  const rows = Array.isArray(json) ? json : rowsOf(json);
  return rows.flatMap((row) => {
    const id = integer(row.id ?? row.product_id);
    const rawQuantity = row.quantity ?? row.limit;
    if (
      !id
      || rawQuantity === null
      || rawQuantity === undefined
      || (typeof rawQuantity !== "number" && typeof rawQuantity !== "string")
      || String(rawQuantity).trim() === ""
    ) {
      return [];
    }
    const quantity = Number(rawQuantity);
    return Number.isFinite(quantity) && quantity >= 0
      ? [{ id, quantity: Math.floor(quantity) }]
      : [];
  });
}

function categoriesOf(rows) {
  return rows.flatMap((row) => [
    ...(integer(row.id) ? [{ id: integer(row.id), name: String(row.name ?? "").trim() }] : []),
    ...categoriesOf(Array.isArray(row.children) ? row.children : []),
  ]);
}

function itemsOf(rows, skipped) {
  const items = [];
  const add = (row, name, parent) => {
    const id = integer(row.id);
    const category = integer(parent.category_id);
    if (!id || !name || skipped.has(category) || /\d{6,}/.test(name.replace(/\D/g, ""))) return;
    items.push({
      id,
      name: name.slice(0, 120),
      category: category || null,
      price: integer(row.price),
      image: imageOf(row) || imageOf(parent),
      active: isOn(row) && isOn(parent),
    });
  };
  for (const row of rows) {
    if (!["GOODS", "DISH", ""].includes(String(row.type ?? "").toUpperCase())) continue;
    const name = String(row.name ?? "").trim();
    const variants = Array.isArray(row.modifications) ? row.modifications : [];
    if (!variants.length) add(row, name, row);
    for (const variant of variants) {
      add(variant, `${name} ${String(variant.name ?? "").trim()}`.trim(), row);
    }
  }
  return items;
}

function imageOf(row) {
  const media = Array.isArray(row.media) ? row.media : [];
  for (const source of [row.image, ...media.map((item) => item.urls)]) {
    if (typeof source === "string" && source.startsWith("https://")) return source;
    if (!source || typeof source !== "object") continue;
    for (const key of ["extra_large", "large", "original_large", "original", "thumb"]) {
      const url = source[key];
      if (typeof url === "string" && url.startsWith("https://")) return url;
    }
  }
  return "";
}

function isOn(row) {
  return Number(row.status ?? 1) === 1 && !row.deleted_at && row.hidden !== true && row.hidden !== 1;
}

function authSession(account) {
  const expiresAt = Math.floor(Date.now() / 1000) + 60 * 60 * 24 * 7;
  const accessToken = signToken(account, requiredEnv("JWT_SECRET"), Math.floor(Date.now() / 1000));
  return {
    access_token: accessToken,
    token_type: "bearer",
    expires_in: expiresAt - Math.floor(Date.now() / 1000),
    expires_at: expiresAt,
    refresh_token: "",
    user: authUser(account),
  };
}

function authUser(account) {
  return {
    id: account.id,
    email: `${account.login}@torthouse.local`,
    aud: "authenticated",
    role: "authenticated",
    app_metadata: {},
    user_metadata: { login: account.login },
  };
}

function groupBy(rows, key) {
  const grouped = new Map();
  for (const row of rows) {
    const current = grouped.get(row[key]) ?? [];
    current.push(row);
    grouped.set(row[key], current);
  }
  return grouped;
}

function quote(identifier) {
  return `"${identifier.replaceAll('"', '""')}"`;
}

function dbError(code, message) {
  return { code, message };
}

function asList(value) {
  if (value == null) return [];
  return Array.isArray(value) ? value : [value];
}

function requiredEnv(name) {
  const value = process.env[name];
  if (!value) throw new Error(`${name} is required.`);
  return value;
}

