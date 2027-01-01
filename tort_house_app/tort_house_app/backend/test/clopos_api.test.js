import assert from "node:assert/strict";
import { createServer } from "node:http";
import { once } from "node:events";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { PGlite } from "@electric-sql/pglite";
import { syncClopos } from "../src/admin_api.js";
import { encryptSecret } from "../src/security.js";

const schema = await readFile(new URL("../sql/schema.sql", import.meta.url), "utf8");

test("three venues independently switch sushi and individual cakes on and off", async (t) => {
  const db = new PGlite();
  t.after(() => db.close());
  await db.exec(schema);
  const query = db.query.bind(db);
  const pool = { query, connect: async () => ({ query, release() {} }) };
  const key = Buffer.alloc(32, 8).toString("base64");
  const secret = encryptSecret("fixture", key);
  for (const [id, venue] of [["chortoq", 2], ["yangi", 3], ["uch", 4]]) {
    await query("insert into branches(id,name,opens_at,closes_at) values ($1,$1,'00:00','23:59')", [id]);
    await query(`insert into clopos_branches(branch_id,brand,client_id,venue_id,open_api_client_id,open_api_installation_id)
      values ($1,'test','fixture',$2,'test','installation')`, [id, venue]);
    await query(`insert into clopos_secrets(branch_id,encrypted_secret,iv,auth_tag,open_api_encrypted_secret,open_api_iv,open_api_auth_tag)
      values ($1,$2,$3,$4,$2,$3,$4)`, [id, secret.encrypted, secret.iv, secret.authTag]);
  }
  await db.exec(`insert into categories(id,name,image_key) values ('sushi','Sushi','roll'),('cakes','Cakes','cake')`);
  const products = ["Roll", "Honey cake", "Berry cake"].map((name, index) => ({
    id: index + 1, name, category_id: index ? 20 : 10, price: 12000,
    type: "DISH", image: "https://example.com/image.jpg",
  }));
  const enabled = { 2: [1, 2], 3: [2, 3], 4: [3] };
  const server = createServer((req, res) => {
    const path = new URL(req.url, "http://localhost").pathname;
    const venue = req.headers["x-venue-id"];
    const send = payload => res.end(JSON.stringify(payload));
    if (path === "/auth") return send({ token: "legacy", success: true, expires_in: 3600 });
    if (path === "/oauth/token") return send({ access_token: "fixture", expires_in: 3600 });
    if (path === "/products") return send({ data: products, total: products.length });
    if (path === "/categories") return send({ data: [{ id: 10, name: "Sushi" }, { id: 20, name: "Cakes" }], total: 2 });
    if (path === "/v1/menu/products") {
      const items = products.map(({ id }) => ({ id, status: enabled[venue].includes(id) }));
      return send({ data: { items, total: items.length } });
    }
    if (path === "/v1/inventory/stock") {
      // Same inventory everywhere. Berry cake is sold out wherever listed.
      return send({ data: { items: [{ productId: 1, quantity: 5 }, { productId: 2, quantity: 2 }], total: 2 } });
    }
    res.writeHead(404).end();
  });
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  t.after(() => server.close());
  const base = `http://127.0.0.1:${server.address().port}`;
  for (const [name, value] of Object.entries({ CLOPOS_API: base, CLOPOS_OPEN_API: base, CLOPOS_ENCRYPTION_KEY: key })) {
    const old = process.env[name];
    process.env[name] = value;
    t.after(() => { if (old === undefined) delete process.env[name]; else process.env[name] = old; });
  }
  async function menus() {
    const result = await syncClopos(pool, { mode: "menu" });
    assert.equal(result.ok, true, JSON.stringify(result));
    const { catalog } = (await query("select get_catalog() as catalog")).rows[0];
    return Object.fromEntries(catalog.products.map(p => [p.name, p.branches.map(b => b.id)]));
  }
  assert.deepEqual(await menus(), {
    Roll: ["chortoq"], "Honey cake": ["chortoq", "yangi"], "Berry cake": ["uch", "yangi"],
  });
  enabled[2] = [3];
  enabled[3] = [1, 2];
  enabled[4] = [1, 3];
  assert.deepEqual(await menus(), {
    Roll: ["uch", "yangi"], "Honey cake": ["yangi"], "Berry cake": ["chortoq", "uch"],
  });
});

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
  let venueStatus = false;
  let scopedMenu = false;
  const openApiStockRows = [
    { id: 501, productId: 34, storageId: 1, quantity: 5, reserved: 2 },
    { id: 502, productId: 34, storageId: 2, quantity: 3, reserved: 1 },
  ];
  let openApiStockResponse = {
    success: true,
    data: { items: openApiStockRows, total: openApiStockRows.length },
  };
  const server = createServer(async (request, response) => {
    let body = "";
    for await (const chunk of request) body += chunk;
    const json = request.url === "/auth" ? JSON.parse(body) : {};
    if (request.url === "/auth") {
      assert.equal(json.client_secret, "secret");
      response.end(JSON.stringify({ success: true, token: "test-token", expires_in: 3600 }));
      return;
    }
    if (request.url === "/oauth/token") {
      assert.equal(request.headers.authorization, `Basic ${Buffer.from("open-client:open-secret").toString("base64")}`);
      assert.equal(new URLSearchParams(body).get("grant_type"), "client_credentials");
      const params = new URLSearchParams(body);
      if (params.has("audience")) {
        assert.equal(params.get("audience"), "install-8400b1a2-1c3d-4e5f-9a8b-7c6d5e4f3a2b");
        assert.equal(params.get("scope"), "menu.products:read");
        if (scopedMenu) response.end(JSON.stringify({ access_token: "scoped-test" }));
        else response.writeHead(400).end(JSON.stringify({ error: "invalid_scope" }));
        return;
      }
      response.end(JSON.stringify({ access_token: "open-test-token", expires_in: 3600 }));
      return;
    }
    const url = new URL(request.url, "http://localhost");
    if (url.pathname === "/v1/whoami") {
      response.end(JSON.stringify({ data: { scopes: ["menu.products:read"], venues: [1] } }));
      return;
    }
    if (url.pathname === "/v1/menu/products") {
      if (venueStatus === "denied" || (scopedMenu && request.headers.authorization !== "Bearer scoped-test")) {
        response.writeHead(403);
        response.end(JSON.stringify({ error: "insufficient_scope" }));
        return;
      }
      assert.equal(request.headers["x-venue-id"], "1");
      assert.equal(request.headers.authorization, scopedMenu ? "Bearer scoped-test" : "Bearer open-test-token");
      assert.equal(url.searchParams.get("sort"), "id asc");
      const items = url.searchParams.get("offset") === "0"
        ? [{ id: 12, status: true }]
        : [{ id: 34, status: venueStatus }];
      response.end(JSON.stringify({ data: { items, total: 2 } }));
      return;
    }
    if (url.pathname === "/v1/inventory/stock") {
      assert.equal(request.headers.authorization, "Bearer open-test-token");
      assert.equal(request.headers["x-installation-id"], "8400b1a2-1c3d-4e5f-9a8b-7c6d5e4f3a2b");
      assert.equal(request.headers["x-venue-id"], "1");
      response.end(JSON.stringify(openApiStockResponse));
      return;
    }
    assert.equal(request.headers["x-token"], "test-token");
    const route = url.pathname;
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
  const previousOpenApi = process.env.CLOPOS_OPEN_API;
  const previousKey = process.env.CLOPOS_ENCRYPTION_KEY;
  process.env.CLOPOS_API = `http://127.0.0.1:${server.address().port}`;
  process.env.CLOPOS_OPEN_API = `http://127.0.0.1:${server.address().port}`;
  process.env.CLOPOS_ENCRYPTION_KEY = key;
  t.after(async () => {
    if (previousApi === undefined) delete process.env.CLOPOS_API;
    else process.env.CLOPOS_API = previousApi;
    if (previousOpenApi === undefined) delete process.env.CLOPOS_OPEN_API;
    else process.env.CLOPOS_OPEN_API = previousOpenApi;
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
  assert.match(emptyStockResult.results[0].error, /Open API qoldiq ulanishini sozlang/);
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
  assert.match(mismatchedStockResult.results[0].error, /menyudagi mahsulotlar bilan mos kelmadi/);
  stockState = await pool.query(
    `select stock.quantity, branch.stock_at, branch.last_error
     from clopos_stock stock
     join clopos_branches branch using (branch_id)
     where stock.branch_id = 'test' and stock.item_id = 34`,
  );
  assert.equal(stockState.rows[0].quantity, 5);
  assert.equal(stockState.rows[0].stock_at.getTime(), firstStockAt.getTime());

  await pool.query(
    "insert into clopos_categories (id, name, counted) values (13, 'Boshqa', true)",
  );
  await pool.query(
    `insert into clopos_items (id, name, category_id, price)
     values (35, 'Nol qolgan mahsulot', 13, 1000)`,
  );
  await pool.query(
    `insert into clopos_stock (branch_id, item_id, price, active)
     values ('test', 35, 1000, true)`,
  );
  const openApiEncrypted = encryptSecret("open-secret", key);
  await pool.query(
    `update clopos_branches
     set open_api_client_id = 'open-client',
         open_api_installation_id = '8400b1a2-1c3d-4e5f-9a8b-7c6d5e4f3a2b'
     where branch_id = 'test'`,
  );
  await pool.query(
    `update clopos_secrets
     set open_api_encrypted_secret = $1, open_api_iv = $2, open_api_auth_tag = $3
     where branch_id = 'test'`,
    [openApiEncrypted.encrypted, openApiEncrypted.iv, openApiEncrypted.authTag],
  );

  const openApiResult = await syncClopos(pool, { mode: "stock", branch: "test" });
  assert.equal(openApiResult.ok, true);
  assert.equal(openApiResult.results[0].stock, 2);
  const importedStock = await pool.query(
    `select item_id, quantity from clopos_stock
     where branch_id = 'test' order by item_id`,
  );
  assert.deepEqual(importedStock.rows, [
    { item_id: 34, quantity: 5 },
    { item_id: 35, quantity: 0 },
  ]);

  const stockResponseCases = [
    {
      response: {
        items: [
          { item_id: 34, quantity: "12.000", reserved: null },
          { product: { id: 35 }, quantity: "-1" },
          { name: "Raw ingredient", quantity: 900 },
        ],
      },
      expected: [
        { item_id: 34, quantity: 12 },
        { item_id: 35, quantity: 0 },
      ],
    },
    {
      response: [
        { id: 34, quantity: "4", reserved: 0 },
        { sku: "35", quantity: "3", reserved: "1" },
      ],
      expected: [
        { item_id: 34, quantity: 4 },
        { item_id: 35, quantity: 2 },
      ],
    },
    {
      response: [
        { id: 501, productId: "34", storageId: 1, quantity: "10", createdAt: "2026-12-26T12:00:00Z", updatedAt: "2026-12-26T12:00:00Z", deletedAt: null },
        { id: 502, productId: 34, storageId: 2, quantity: -1, reserved: null, deletedAt: null },
        { id: 503, productId: 34, storageId: 2, quantity: 90, deletedAt: "2026-12-26T12:30:00Z" },
      ],
      expected: [
        { item_id: 34, quantity: 9 },
        { item_id: 35, quantity: 0 },
      ],
    },
    {
      response: [
        { productId: 34, quantity: "12.5", reserved: "-0.5" },
        { productId: 34, quantity: 2 },
        { productId: 35, quantity: -1025.547 },
      ],
      expected: [
        { item_id: 34, quantity: 15 },
        { item_id: 35, quantity: 0 },
      ],
    },
    {
      response: {
        data: [
          { product_id: 34, quantity: "6", reserved: "2" },
          { productId: 35, quantity: "5", reserved: "1" },
        ],
        total: 2,
      },
      expected: [
        { item_id: 34, quantity: 4 },
        { item_id: 35, quantity: 4 },
      ],
    },
  ];
  for (const { response: stockResponse, expected } of stockResponseCases) {
    openApiStockResponse = stockResponse;
    const parsedStockResult = await syncClopos(pool, { mode: "stock", branch: "test" });
    assert.equal(parsedStockResult.ok, true);
    const parsedStock = await pool.query(
      `select item_id, quantity from clopos_stock
       where branch_id = 'test' order by item_id`,
    );
    assert.deepEqual(parsedStock.rows, expected);
  }

  const parseWarnings = [];
  const originalWarn = console.warn;
  try {
    console.warn = (...args) => parseWarnings.push(args.join(" "));
    openApiStockResponse = {
      access_token: "sensitive-access-token",
      data: {
        items: [
          { productId: 34, quantity: 5, deletedAt: null },
          { productId: 35, quantity: 2, deletedAt: null },
          { product_id: "invalid-id", quantity: "invalid", client_secret: "sensitive-secret" },
        ],
        total: 3,
      },
    };
    const invalidStockResult = await syncClopos(pool, { mode: "stock", branch: "test" });
    assert.equal(invalidStockResult.ok, false);
  } finally {
    console.warn = originalWarn;
  }
  assert.ok(parseWarnings.some((message) => message.includes("product_id")));
  assert.ok(parseWarnings.some((message) => message.includes('"index":2')));
  assert.ok(parseWarnings.some((message) => message.includes('"product_id":"invalid-id"')));
  assert.doesNotMatch(parseWarnings.join(" "), /sensitive-access-token|sensitive-secret/);

  // The brand lists this cake and the venue has stock, but sales are disabled.
  openApiStockResponse = { data: { items: openApiStockRows, total: 2 } };
  const syncMenu = () => syncClopos(pool, { mode: "menu", branch: "test" });
  const saleState = async () => (await pool.query(
    `select i.active as brand, s.active as venue, a.in_stock,
            (get_catalog()->'products'->0->'branches') as branches
     from clopos_items i join clopos_stock s on s.item_id = i.id
     join product_branch_availability a on a.branch_id = s.branch_id
     where i.id = 34 and a.product_id = 'clopos-34'`,
  )).rows[0];
  assert.equal((await syncMenu()).ok, true);
  assert.deepEqual(await saleState(), { brand: true, venue: false, in_stock: false, branches: [] });
  venueStatus = true;
  assert.equal((await syncMenu()).ok, true);
  const enabled = await saleState();
  assert.equal(enabled.in_stock, true);
  assert.equal(enabled.branches[0].id, "test");
  venueStatus = null;
  assert.equal((await syncMenu()).ok, false);
  assert.deepEqual(await saleState(), enabled);
  venueStatus = "denied";
  const denied = await syncMenu();
  assert.equal(denied.ok, false);
  assert.match(denied.results[0].error, /tasdiqladi.*HTTP 403, scopes=1, venue=true/);
  assert.deepEqual(await saleState(), enabled);
  scopedMenu = true;
  venueStatus = true;
  assert.equal((await syncMenu()).ok, true);
  assert.deepEqual(await saleState(), enabled);
});
