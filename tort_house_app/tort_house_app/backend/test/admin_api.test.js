import assert from "node:assert/strict";
import { createServer } from "node:http";
import { once } from "node:events";
import express from "express";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { PGlite } from "@electric-sql/pglite";
import { createAdminRouter } from "../src/admin_api.js";
import { hashPassword, signToken } from "../src/security.js";

const schema = await readFile(new URL("../sql/schema.sql", import.meta.url), "utf8");

test("admin settings upsert accepts JSON string values, including empty text", async (t) => {
  const database = new PGlite();
  await database.exec(schema);
  const query = async (sql, params) => {
    const result = await database.query(sql, params);
    return { ...result, rowCount: result.rows.length };
  };
  const pool = {
    query,
    connect: async () => ({ query, release() {} }),
  };
  const credentials = hashPassword("test-password-that-is-long-enough");
  const accountResult = await pool.query(
    `insert into admin_accounts (login, password_salt, password_hash)
     values ('test-admin', $1, $2)
     returning id, login, token_version`,
    [credentials.salt, credentials.hash],
  );
  const account = accountResult.rows[0];
  const previousJwtSecret = process.env.JWT_SECRET;
  process.env.JWT_SECRET = "test-jwt-secret-that-is-at-least-32-characters";

  const app = express();
  app.use(express.json());
  app.use("/v1/admin", createAdminRouter(pool));
  app.use((error, _request, response, _next) => {
    response.status(500).json({ message: error.message });
  });
  const server = createServer(app);
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  t.after(async () => {
    if (previousJwtSecret === undefined) delete process.env.JWT_SECRET;
    else process.env.JWT_SECRET = previousJwtSecret;
    await new Promise((resolve, reject) => {
      server.close((error) => error ? reject(error) : resolve());
    });
    await database.close();
  });

  const response = await fetch(
    `http://127.0.0.1:${server.address().port}/v1/admin/data/settings?on_conflict=key`,
    {
      method: "POST",
      headers: {
        authorization: `Bearer ${signToken(account, process.env.JWT_SECRET)}`,
        "content-type": "application/json",
      },
      body: JSON.stringify([
        { key: "telegram_username", value: "tort_house_chartak" },
        { key: "custom_cake_note", value: "" },
        { key: "orders_enabled", value: true },
        { key: "delivery_fee", value: 15000 },
      ]),
    },
  );

  assert.equal(response.status, 201);
  const rows = await response.json();
  assert.deepEqual(
    Object.fromEntries(rows.map(({ key, value }) => [key, value])),
    {
      telegram_username: "tort_house_chartak",
      custom_cake_note: "",
      orders_enabled: true,
      delivery_fee: 15000,
    },
  );
});

test("admin category deletion removes its products while preserving order snapshots", async (t) => {
  const database = new PGlite();
  await database.exec(schema);
  const query = async (sql, params) => {
    const result = await database.query(sql, params);
    return { ...result, rowCount: result.rows.length };
  };
  const pool = {
    query,
    connect: async () => ({ query, release() {} }),
  };
  const credentials = hashPassword("test-password-that-is-long-enough");
  const accountResult = await pool.query(
    `insert into admin_accounts (login, password_salt, password_hash)
     values ('test-admin', $1, $2)
     returning id, login, token_version`,
    [credentials.salt, credentials.hash],
  );
  const account = accountResult.rows[0];
  const previousJwtSecret = process.env.JWT_SECRET;
  process.env.JWT_SECRET = "test-jwt-secret-that-is-at-least-32-characters";

  const app = express();
  app.use(express.json());
  app.use("/v1/admin", createAdminRouter(pool));
  app.use((error, _request, response, _next) => {
    response.status(500).json({ message: error.message });
  });
  const server = createServer(app);
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  t.after(async () => {
    if (previousJwtSecret === undefined) delete process.env.JWT_SECRET;
    else process.env.JWT_SECRET = previousJwtSecret;
    await new Promise((resolve, reject) => {
      server.close((error) => error ? reject(error) : resolve());
    });
    await database.close();
  });

  await pool.query("insert into branches (id, name) values ('north', 'North')");
  await pool.query(
    `insert into categories (id, name, image_key)
     values ('cakes', 'Cakes', 'cake-image')`,
  );
  await pool.query(
    `insert into products (id, category_id, name, price)
     values ('cake-1', 'cakes', 'Chocolate cake', 20000)`,
  );
  const order = await pool.query(
    `insert into orders (number, method, branch_id, payment, total, access_token)
     values ('TH-1001', 'pickup', 'north', 'Karta', 20000,
             '00000000-0000-4000-8000-000000000001')
     returning id`,
  );
  await pool.query(
    `insert into order_items (order_id, product_id, product_name, quantity, unit_price)
     values ($1, 'cake-1', 'Chocolate cake', 1, 20000)`,
    [order.rows[0].id],
  );
  await pool.query(
    `insert into settings (key, value)
     values ('cake_order_category_ids', '["cakes", "other"]'::jsonb),
            ('product_recommendations', '[{"primary_category_ids":["cakes"],"recommended_category_ids":["other"]}]'::jsonb)`,
  );

  const categoryUrl = `http://127.0.0.1:${server.address().port}/v1/admin/data/categories?filter=${encodeURIComponent(JSON.stringify(["id", "eq", "cakes"]))}`;
  const headers = {
    authorization: `Bearer ${signToken(account, process.env.JWT_SECRET)}`,
  };
  const hidden = await fetch(categoryUrl, {
    method: "PATCH",
    headers: { ...headers, "content-type": "application/json" },
    body: JSON.stringify({ active: false }),
  });
  assert.equal(hidden.status, 200);
  const catalog = await pool.query("select get_catalog() as catalog");
  assert.deepEqual(catalog.rows[0].catalog.categories, []);
  assert.deepEqual(catalog.rows[0].catalog.products, []);

  const response = await fetch(categoryUrl, { method: "DELETE", headers });

  assert.equal(response.status, 200);
  assert.equal((await pool.query("select id from categories where id = 'cakes'")).rowCount, 0);
  assert.equal((await pool.query("select id from products where id = 'cake-1'")).rowCount, 0);
  const item = await pool.query(
    "select product_id, product_name, unit_price from order_items where order_id = $1",
    [order.rows[0].id],
  );
  assert.deepEqual(item.rows[0], {
    product_id: null,
    product_name: "Chocolate cake",
    unit_price: 20000,
  });
  const settings = await pool.query("select key, value from settings order by key");
  assert.deepEqual(settings.rows, [
    { key: "cake_order_category_ids", value: ["other"] },
    { key: "product_recommendations", value: [] },
  ]);
});
