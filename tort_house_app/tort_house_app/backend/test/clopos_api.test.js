import assert from "node:assert/strict";
import { createServer } from "node:http";
import { once } from "node:events";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { PGlite } from "@electric-sql/pglite";
import { syncClopos } from "../src/admin_api.js";
import { encryptSecret } from "../src/security.js";

const schema = await readFile(new URL("../sql/schema.sql", import.meta.url), "utf8");

test("Clopos API sync encrypts credentials, imports menu, and updates stock", async (t) => {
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
  await pool.query(
    `insert into branches (id, name, opens_at, closes_at)
     values ('test', 'Test branch', '00:00', '23:59')`,
  );
  await pool.query(
    `insert into categories (id, name, image_key)
     values ('cakes', 'Tortlar', 'cake')`,
  );
  await pool.query(
    `insert into clopos_branches (branch_id, brand, client_id, venue_id)
     values ('test', 'brand', 'client', 1)`,
  );
  await pool.query(
    "insert into clopos_categories (id, name, app_category_id) values (12, 'Tortlar', 'cakes')",
  );

  const key = Buffer.alloc(32, 7).toString("base64");
  const encrypted = encryptSecret("secret", key);
  await pool.query(
    `insert into clopos_secrets (branch_id, encrypted_secret, iv, auth_tag)
     values ('test', $1, $2, $3)`,
    [encrypted.encrypted, encrypted.iv, encrypted.authTag],
  );

  let stockRows = [{ id: 34, quantity: 5 }];
  const server = createServer(async (request, response) => {
    let body = "";
    for await (const chunk of request) body += chunk;
    const json = request.method === "POST" ? JSON.parse(body) : {};
    if (request.url === "/auth") {
      assert.equal(json.client_secret, "secret");
      response.end(JSON.stringify({ success: true, token: "test-token", expires_in: 3600 }));
      return;
    }
    assert.equal(request.headers["x-token"], "test-token");
    const route = new URL(request.url, "http://localhost").pathname;
    const payload = route === "/categories"
      ? [{ id: 12, name: "Tortlar" }]
      : route === "/products"
        ? [{
            id: 34,
            name: "Clopos tort",
            category_id: 12,
            price: 75000,
            image: { large: "https://images.example/cake.jpg" },
            type: "GOODS",
            quantity: 5,
          }]
        : route === "/products/stop-list"
          ? stockRows
          : null;
    if (!payload) {
      response.writeHead(404);
      response.end(JSON.stringify({ success: false }));
      return;
    }
    response.end(JSON.stringify({ success: true, data: payload, total: payload.length }));
  });
  server.listen(0, "127.0.0.1");
  await once(server, "listening");

  const previousApi = process.env.CLOPOS_API;
  const previousKey = process.env.CLOPOS_ENCRYPTION_KEY;
  process.env.CLOPOS_API = `http://127.0.0.1:${server.address().port}`;
  process.env.CLOPOS_ENCRYPTION_KEY = key;
  t.after(async () => {
    if (previousApi === undefined) delete process.env.CLOPOS_API;
    else process.env.CLOPOS_API = previousApi;
    if (previousKey === undefined) delete process.env.CLOPOS_ENCRYPTION_KEY;
    else process.env.CLOPOS_ENCRYPTION_KEY = previousKey;
    await new Promise((resolve, reject) => {
      server.close((error) => error ? reject(error) : resolve());
    });
    await database.close();
  });

  const result = await syncClopos(pool, { mode: "menu", branch: "test" });
  assert.deepEqual(result, {
    ok: true,
    results: [{ branch: "test", ok: true, items: 1, stock: 1 }],
  });
  const products = await pool.query(
    `select p.name, p.price, p.image_url, a.quantity
     from products p
     join product_branch_availability a on a.product_id = p.id
     where p.id = 'clopos-34'`,
  );
  assert.deepEqual(products.rows[0], {
    name: "Clopos tort",
    price: 75000,
    image_url: "https://images.example/cake.jpg",
    quantity: 5,
  });

  stockRows = [{ id: 34, limit: 0 }];
  const zeroStockResult = await syncClopos(pool, { mode: "stock", branch: "test" });
  assert.equal(zeroStockResult.ok, true);
  let savedQuantity = await pool.query(
    "select quantity from clopos_stock where branch_id = 'test' and item_id = 34",
  );
  assert.equal(savedQuantity.rows[0].quantity, 0);

  stockRows = [{ id: 34, quantity: 5 }];
  const restoredStockResult = await syncClopos(pool, { mode: "stock", branch: "test" });
  assert.equal(restoredStockResult.ok, true);
  const firstStockAt = (await pool.query(
    "select stock_at from clopos_branches where branch_id = 'test'",
  )).rows[0].stock_at;
  stockRows = [];
  const emptyStockResult = await syncClopos(pool, { mode: "menu", branch: "test" });
  assert.equal(emptyStockResult.ok, false);
  assert.match(emptyStockResult.results[0].error, /miqdorlari topilmadi/);
  assert.match(emptyStockResult.results[0].error, /response keys \[success,data,total\]/);
  assert.match(emptyStockResult.results[0].error, /product fields \[id,name,category_id,price,image,type,quantity\]/);
  let stockState = await pool.query(
    `select stock.quantity, branch.stock_at, branch.last_error
     from clopos_stock stock
     join clopos_branches branch using (branch_id)
     where stock.branch_id = 'test' and stock.item_id = 34`,
  );
  assert.equal(stockState.rows[0].quantity, 5);
  assert.equal(stockState.rows[0].stock_at.getTime(), firstStockAt.getTime());

  stockRows = [{ id: 999, quantity: 2 }];
  const mismatchedStockResult = await syncClopos(pool, { mode: "stock", branch: "test" });
  assert.equal(mismatchedStockResult.ok, false);
  assert.match(mismatchedStockResult.results[0].error, /menyu bilan mos kelmadi/);
  stockState = await pool.query(
    `select stock.quantity, branch.stock_at, branch.last_error
     from clopos_stock stock
     join clopos_branches branch using (branch_id)
     where stock.branch_id = 'test' and stock.item_id = 34`,
  );
  assert.equal(stockState.rows[0].quantity, 5);
  assert.equal(stockState.rows[0].stock_at.getTime(), firstStockAt.getTime());

  const probe = await syncClopos(pool, { mode: "probe", branch: "test" });
  assert.equal(probe.ok, true);
  assert.ok(probe.results[0].probes.length >= 20);
  const stopList = probe.results[0].probes.find((row) => row.path === "products/stop-list");
  assert.equal(stopList.status, 200);
  assert.equal(stopList.rows, 1);
  const productsProbe = probe.results[0].probes.find((row) => row.path === "products");
  assert.equal(productsProbe.rows, 1);
  assert.deepEqual(productsProbe.quantityFields, ["quantity:number"]);
  assert.ok(probe.results[0].probes.some((row) => row.path === "products?page=2"));
  assert.ok(probe.results[0].probes.every((row) => !Object.hasOwn(row, "data")));
});
