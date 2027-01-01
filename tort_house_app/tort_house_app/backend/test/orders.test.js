import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import { randomUUID } from "node:crypto";
import test from "node:test";
import { PGlite } from "@electric-sql/pglite";
import { cancelOrder, createOrder, getOrders, OrderError } from "../src/orders.js";

const schema = await readFile(new URL("../sql/schema.sql", import.meta.url), "utf8");

async function createTestDatabase() {
  const database = new PGlite();
  await database.exec(schema);
  await database.query(
    `insert into branches (id, name, opens_at, closes_at)
     values ('test', 'Test branch', '00:00', '23:59')`,
  );
  await database.query(
    `insert into categories (id, name, image_key)
     values ('cakes', 'Tortlar', 'cake')`,
  );
  await database.query(
    `insert into products (id, category_id, name, price, image_url)
     values ('cake-1', 'cakes', 'Test cake', 50000, '')`,
  );
  await database.query(
    `insert into product_branch_availability (product_id, branch_id, quantity)
     values ('cake-1', 'test', 10)`,
  );
  const query = async (sql, params) => {
    const result = await database.query(sql, params);
    return { ...result, rowCount: result.rows.length };
  };
  return {
    database,
    pool: {
      query,
      connect: async () => ({ query, release() {} }),
    },
  };
}

async function wantedAt(offset) {
  const result = await offset(
    `select to_char((now() at time zone 'Asia/Tashkent' + interval '3 hours')::date, 'YYYY-MM-DD') as date,
            to_char((now() at time zone 'Asia/Tashkent' + interval '3 hours')::time, 'HH24:MI') as time`,
  );
  return result.rows[0];
}

test("schema initializes and the public catalog uses the mobile response shape", async (t) => {
  const { database, pool } = await createTestDatabase();
  t.after(() => database.close());
  const result = await pool.query("select get_catalog() as catalog");
  const catalog = result.rows[0].catalog;
  assert.deepEqual(catalog.branches.map((branch) => branch.id), ["test"]);
  assert.deepEqual(catalog.products[0].branches, [
    { id: "test", price: null, quantity: 10 },
  ]);
});

test("orders accept a two-hour-ahead slot, reserve stock, and are idempotent", async (t) => {
  const { database, pool } = await createTestDatabase();
  t.after(() => database.close());
  const slot = await wantedAt((sql) => pool.query(sql));
  const payload = {
    token: randomUUID(),
    method: "pickup",
    branch_id: "test",
    customer_name: "Test customer",
    customer_phone: "+998901234567",
    payment: "Naqd",
    items: [{ product_id: "cake-1", quantity: 2 }],
    wanted_date: slot.date,
    wanted_time: slot.time,
    expected_total: 100000,
  };

  await pool.query("insert into branch_hidden_categories values ('test','cakes')");
  await assert.rejects(createOrder(pool, payload), { code: "ITEM_UNAVAILABLE" });
  await pool.query("delete from branch_hidden_categories where branch_id='test'");
  await pool.query("insert into branch_product_visibility values ('test','cake-1',false)");
  await assert.rejects(createOrder(pool, payload), { code: "ITEM_UNAVAILABLE" });
  await pool.query("update branch_product_visibility set visible=true where branch_id='test'");
  const first = await createOrder(pool, payload);
  const retry = await createOrder(pool, payload);
  assert.equal(first.number, retry.number);
  assert.equal(first.total, 100000);
  assert.equal(first.items[0].quantity, 2);

  const stock = await pool.query(
    "select quantity from product_branch_availability where product_id = 'cake-1'",
  );
  assert.equal(stock.rows[0].quantity, 8);

  assert.equal((await getOrders(pool, [payload.token]))[0].number, first.number);
  assert.equal((await cancelOrder(pool, payload.token)).status, "cancelled");
});

test("orders scheduled less than two hours ahead are rejected", async (t) => {
  const { database, pool } = await createTestDatabase();
  t.after(() => database.close());
  const result = await pool.query(
    `select to_char((now() at time zone 'Asia/Tashkent' + interval '1 hour')::date, 'YYYY-MM-DD') as date,
            to_char((now() at time zone 'Asia/Tashkent' + interval '1 hour')::time, 'HH24:MI') as time`,
  );
  await assert.rejects(
    createOrder(pool, {
      token: randomUUID(),
      method: "pickup",
      branch_id: "test",
      customer_name: "Test customer",
      customer_phone: "+998901234567",
      payment: "Naqd",
      items: [{ product_id: "cake-1", quantity: 1 }],
      wanted_date: result.rows[0].date,
      wanted_time: result.rows[0].time,
      expected_total: 50000,
    }),
    (error) => error instanceof OrderError && error.code === "TOO_EARLY",
  );
});

test("Clopos menu and stock imports create available catalog products", async (t) => {
  const { database, pool } = await createTestDatabase();
  t.after(() => database.close());
  await pool.query(
    `insert into clopos_branches (branch_id, brand, client_id, venue_id)
     values ('test', 'brand', 'client', 1)`,
  );
  const menu = {
    categories: [{ id: 12, name: "Tortlar" }],
    items: [{
      id: 34,
      name: "Clopos tort",
      category: 12,
      price: 75000,
      image: "https://images.example/cake.jpg",
      active: true,
    }],
  };
  await pool.query("select store_clopos_menu($1, $2::jsonb, $3::jsonb)", [
    "test",
    JSON.stringify(menu.categories),
    JSON.stringify(menu.items),
  ]);
  await pool.query("update clopos_categories set app_category_id = 'cakes' where id = 12");
  await pool.query("select import_clopos_items()");
  await pool.query("select store_clopos_stock($1, $2::jsonb)", [
    "test",
    JSON.stringify([{ id: 34, quantity: 5 }]),
  ]);
  await pool.query("select apply_clopos()");

  const result = await pool.query(
    `select p.name, p.price, p.image_url, a.in_stock, a.quantity
     from products p
     join product_branch_availability a on a.product_id = p.id
     where p.id = 'clopos-34'`,
  );
  assert.deepEqual(result.rows[0], {
    name: "Clopos tort",
    price: 75000,
    image_url: "https://images.example/cake.jpg",
    in_stock: true,
    quantity: 5,
  });
});

test("Clopos sync rejects an empty menu or stock list instead of deleting good data", async (t) => {
  const { database, pool } = await createTestDatabase();
  t.after(() => database.close());
  await pool.query(
    `insert into clopos_branches (branch_id, brand, client_id, venue_id)
     values ('test', 'brand', 'client', 1)`,
  );
  await pool.query("insert into clopos_categories (id, name) values (12, 'Tortlar')");
  await pool.query(
    `insert into clopos_items (id, name, category_id, price)
     values (34, 'Clopos tort', 12, 75000)`,
  );
  await pool.query(
    `insert into clopos_stock (branch_id, item_id, quantity)
     values ('test', 34, 5)`,
  );

  await assert.rejects(
    pool.query("select store_clopos_menu($1, '[]'::jsonb, '[]'::jsonb)", ["test"]),
    /SHORT_MENU/,
  );
  await assert.rejects(
    pool.query("select store_clopos_stock($1, '[]'::jsonb)", ["test"]),
    /EMPTY_STOCK/,
  );
  const stock = await pool.query("select quantity from clopos_stock where item_id = 34");
  assert.equal(stock.rows[0].quantity, 5);
});

test("Clopos zero stock hides products even in preorder categories", async (t) => {
  const { database, pool } = await createTestDatabase();
  t.after(() => database.close());
  await pool.query(
    `insert into clopos_branches
       (branch_id, brand, client_id, venue_id, stock_at, menu_at)
     values ('test', 'brand', 'client', 1, now(), now())`,
  );
  await pool.query("update categories set lead_days = 1 where id = 'cakes'");
  await pool.query(
    "insert into clopos_categories (id, name, app_category_id) values (12, 'Tortlar', 'cakes')",
  );
  await pool.query(
    `insert into clopos_items (id, name, category_id, price)
     values (34, 'Golden cake', 12, 75000)`,
  );
  await pool.query(
    `insert into clopos_stock (branch_id, item_id, quantity)
     values ('test', 34, 0)`,
  );
  await pool.query(
    `insert into products (id, category_id, name, price, clopos_id)
     values ('golden-cake', 'cakes', 'Golden cake', 75000, 34)`,
  );
  await pool.query(
    `insert into product_branch_availability
       (product_id, branch_id, in_stock, quantity)
     values ('golden-cake', 'test', true, 0)`,
  );

  await pool.query("select apply_clopos()");

  const result = await pool.query(
    `select in_stock, quantity
     from product_branch_availability where product_id = 'golden-cake'`,
  );
  assert.deepEqual(result.rows[0], { in_stock: false, quantity: 0 });
});
