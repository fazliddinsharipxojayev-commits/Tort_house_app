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

async function adminFixture(t) {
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

  return { pool, server, account };
}

test("branch switches preserve child choices, survive sync, and isolate new branches", async (t) => {
  const { pool, server, account } = await adminFixture(t);
  const rpc = async (name, args) => {
    const response = await fetch(`http://127.0.0.1:${server.address().port}/v1/admin/rpc/${name}`, {
      method: "POST",
      headers: { authorization: `Bearer ${signToken(account, process.env.JWT_SECRET)}`, "content-type": "application/json" },
      body: JSON.stringify(args),
    });
    const data = await response.json();
    assert.equal(response.status, 200, JSON.stringify(data));
    return data;
  };
  const set = (kind, id, enabled, branch_id = "east") => rpc("set_branch_menu", { kind, id, enabled, branch_id });
  const menu = (branch_id) => rpc("branch_menu", { branch_id });
  const ids = async (id) => {
    const catalog = (await pool.query("select get_catalog() as data")).rows[0].data;
    return catalog.products.find(p => p.id === id).branches?.map(b => b.id) ?? null;
  };
  await pool.query("insert into branches(id,name) values ('east','East'),('west','West')");
  await pool.query("insert into categories(id,name) values ('cakes','Cakes'),('empty','Empty')");
  await pool.query("insert into products(id,category_id,name,price) values ('one','cakes','One',100),('two','cakes','Two',200)");
  assert.equal((await menu("east"))[1].products.length, 0);
  await set("product", "one", false);
  assert.deepEqual(await ids("one"), ["west"]);
  await set("category", "cakes", false);
  await set("category", "cakes", false, "west");
  assert.deepEqual(await ids("one"), []);
  assert.deepEqual(await ids("two"), []);
  await set("category", "cakes", true, "west");
  await pool.query("insert into products(id,category_id,name,price) values ('new','cakes','New',100)");
  assert.deepEqual(await ids("new"), ["west"]);
  assert.equal((await menu("east"))[0].enabled, false);
  assert.equal((await menu("west"))[0].enabled, true);
  await pool.query("insert into branches(id,name) values ('uychi','Uychi')");
  assert.equal((await menu("uychi"))[0].products.length, 3);
  await set("category", "cakes", true);
  assert.deepEqual(await ids("one"), ["uychi", "west"]);
  assert.equal(await ids("two"), null);
  await set("product", "one", true);
  assert.equal(await ids("one"), null);
  await pool.query("insert into clopos_items(id,name,price) values(101,'Two',200)");
  await pool.query("update products set clopos_id=101 where id='two'");
  await pool.query("insert into clopos_branches(branch_id,brand,client_id,venue_id,stock_at,menu_at) values ('west','test','test',1,now(),now())");
  await pool.query("insert into clopos_stock(branch_id,item_id,price,active) values('west',101,200,true)");
  await set("product", "two", false, "west");
  await set("product", "two", true);
  await pool.query("select apply_clopos()");
  assert.deepEqual(await ids("two"), ["east"]);
  const products = (await menu("east"))[0].products;
  assert.equal(products.find(p => p.id === "two").quantity, 0);
  assert.equal((await menu("west"))[0].products.find(p => p.id === "two").enabled, false);
  await pool.query("delete from products where id='two'");
  assert.equal((await pool.query("select * from branch_product_visibility where product_id='two'")).rowCount, 0);
});

test("admin settings upsert accepts JSON string values, including empty text", async (t) => {
  const { server, account } = await adminFixture(t);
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
