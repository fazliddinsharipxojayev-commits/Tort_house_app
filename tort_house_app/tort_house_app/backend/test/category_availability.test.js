import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { PGlite } from "@electric-sql/pglite";

const schema = await readFile(new URL("../sql/schema.sql", import.meta.url), "utf8");

test("customer catalog hides legacy generated categories and their products", async (t) => {
  const database = new PGlite();
  await database.exec(schema);
  t.after(() => database.close());

  await database.query(
    `insert into categories (id, name, image_key, active)
     values ('clopos-category-93', 'Generated category', '', true),
            ('my-category', 'My category', 'category-image', true)`,
  );
  await database.query(
    `insert into products (id, category_id, name, price, active)
     values ('clopos-930', 'clopos-category-93', 'Generated product', 1000, true),
            ('manual-product', 'my-category', 'My product', 2000, true)`,
  );

  const catalog = (await database.query("select get_catalog() as catalog")).rows[0].catalog;
  assert.deepEqual(catalog.categories.map((category) => category.id), ["my-category"]);
  assert.deepEqual(catalog.products.map((product) => product.id), ["manual-product"]);
});

test("catalog branch membership follows synced Clopos menus and keeps manual products scoped correctly", async (t) => {
  const database = new PGlite();
  await database.exec(schema);
  const query = async (sql, params) => {
    const result = await database.query(sql, params);
    return { ...result, rowCount: result.rows.length };
  };
  t.after(() => database.close());

  await query(
    `insert into branches (id, name)
     values ('chortoq', 'Chortoq'), ('yangiqorgon', 'Yangiqo‘rg‘on'), ('uchqorgon', 'Uchqo‘rg‘on')`,
  );
  await query(
    `insert into clopos_branches (branch_id, brand, client_id, venue_id)
     values ('chortoq', 'brand', 'client', 1),
            ('yangiqorgon', 'brand', 'client', 2),
            ('uchqorgon', 'brand', 'client', 3)`,
  );
  await query(
    `insert into categories (id, name, image_key)
     values ('sushi', 'Sushi', 'sushi-image'), ('cakes', 'Cakes', 'cake-image')`,
  );
  await query(
    `insert into clopos_categories (id, name, app_category_id)
     values (90, 'Sushi', 'sushi'), (91, 'Cakes', 'cakes')`,
  );

  const menu = async (branch, rows) => query(
    "select store_clopos_menu($1, $2::jsonb, $3::jsonb)",
    [
      branch,
      JSON.stringify([...new Set(rows.map((row) => row.category))].map((id) => ({
        id,
        name: id === 90 ? "Sushi" : "Cakes",
      }))),
      JSON.stringify(rows.map((row) => ({
        id: row.id,
        name: row.name,
        category: row.category,
        price: 20000,
        image: `https://images.example/${row.id}.jpg`,
        active: true,
      }))),
    ],
  );
  await menu("chortoq", [
    { id: 901, name: "Sushi roll", category: 90 },
    { id: 902, name: "Cake", category: 91 },
  ]);
  await menu("yangiqorgon", [{ id: 902, name: "Cake", category: 91 }]);
  await menu("uchqorgon", [{ id: 902, name: "Cake", category: 91 }]);
  await query("select import_clopos_items()");
  for (const [branch, quantity] of [
    ["chortoq", 0],
    ["yangiqorgon", 4],
    ["uchqorgon", 3],
  ]) {
    const items = branch === "chortoq"
      ? [{ id: 901, quantity }, { id: 902, quantity: 2 }]
      : [{ id: 902, quantity }];
    await query("select store_clopos_stock($1, $2::jsonb)", [branch, JSON.stringify(items)]);
  }
  await query("select apply_clopos()");

  await query(
    `insert into products (id, category_id, name, price)
     values ('manual-global', 'cakes', 'Manual global', 10000),
            ('manual-local', 'cakes', 'Manual local', 12000)`,
  );
  await query(
    `insert into product_branch_availability (product_id, branch_id, in_stock)
     values ('manual-local', 'chortoq', true),
            ('manual-local', 'yangiqorgon', false)`,
  );

  const catalog = (await query("select get_catalog() as catalog")).rows[0].catalog;
  const branchIds = Object.fromEntries(catalog.products.map((product) => [
    product.id,
    product.branches?.map((branch) => branch.id).sort() ?? null,
  ]));
  assert.deepEqual(branchIds, {
    "clopos-901": ["chortoq"],
    "clopos-902": ["chortoq", "uchqorgon", "yangiqorgon"],
    "manual-global": null,
    "manual-local": ["chortoq"],
  });
  assert.equal(
    catalog.products.find((product) => product.id === "clopos-901").branches[0].quantity,
    0,
  );

  await query(
    `insert into clopos_items (id, name, category_id, price)
     values (903, 'Old menu item 1', 91, 1000),
            (904, 'Old menu item 2', 91, 1000),
            (905, 'Old menu item 3', 91, 1000)`,
  );
  await query(
    `insert into products (id, category_id, name, price, clopos_id)
     values ('clopos-903', 'cakes', 'Old menu item 1', 1000, 903),
            ('clopos-904', 'cakes', 'Old menu item 2', 1000, 904),
            ('clopos-905', 'cakes', 'Old menu item 3', 1000, 905)`,
  );
  await query(
    `insert into clopos_stock (branch_id, item_id, price, active)
     values ('yangiqorgon', 903, 1000, true),
            ('yangiqorgon', 904, 1000, true),
            ('yangiqorgon', 905, 1000, true)`,
  );
  await query(
    "select store_clopos_menu($1, $2::jsonb, $3::jsonb)",
    [
      "yangiqorgon",
      JSON.stringify([{ id: 91, name: "Cakes" }]),
      JSON.stringify([
        { id: 902, name: "Cake", category: 91, price: 20000, image: "https://images.example/902.jpg", active: true },
      ]),
    ],
  );
  assert.deepEqual(
    (await query("select item_id from clopos_stock where branch_id = 'yangiqorgon' order by item_id")).rows,
    [{ item_id: 902 }],
  );
  const refreshed = (await query("select get_catalog() as catalog")).rows[0].catalog;
  assert.deepEqual(
    refreshed.products
      .filter((product) => ["clopos-903", "clopos-904", "clopos-905"].includes(product.id))
      .map((product) => [product.id, product.branches]),
    [["clopos-903", []], ["clopos-904", []], ["clopos-905", []]],
  );
});

test("catalog omits inactive Clopos branch rows but preserves active zero-stock items", async (t) => {
  const database = new PGlite();
  await database.exec(schema);
  const query = async (sql, params) => {
    const result = await database.query(sql, params);
    return { ...result, rowCount: result.rows.length };
  };
  t.after(() => database.close());

  await query(
    `insert into branches (id, name)
     values ('chortoq', 'Chortoq'), ('yangiqorgon', 'Yangiqo‘rg‘on')`,
  );
  await query(
    `insert into clopos_branches (branch_id, brand, client_id, venue_id)
     values ('chortoq', 'brand', 'client', 1), ('yangiqorgon', 'brand', 'client', 2)`,
  );
  await query("insert into categories (id, name) values ('sushi', 'Sushi')");
  const categories = JSON.stringify([{ id: 90, name: "Sushi" }]);
  const menuItem = (active) => JSON.stringify([{
    id: 901,
    name: "Sushi roll",
    category: 90,
    price: 20000,
    image: "https://images.example/sushi.jpg",
    active,
  }]);
  await query("select store_clopos_menu($1, $2::jsonb, $3::jsonb)", [
    "chortoq",
    categories,
    menuItem(true),
  ]);
  await query("select import_clopos_items()");
  await query("select store_clopos_stock($1, $2::jsonb)", [
    "chortoq",
    JSON.stringify([{ id: 901, quantity: 0 }]),
  ]);
  await query("select store_clopos_menu($1, $2::jsonb, $3::jsonb)", [
    "yangiqorgon",
    categories,
    menuItem(false),
  ]);
  await query("select store_clopos_stock($1, $2::jsonb)", [
    "yangiqorgon",
    JSON.stringify([{ id: 901, quantity: 0 }]),
  ]);
  await query("select apply_clopos()");

  const catalog = (await query("select get_catalog() as catalog")).rows[0].catalog;
  const sushi = catalog.products.find((product) => product.id === "clopos-901");
  assert.deepEqual(sushi.branches.map((branch) => branch.id), ["chortoq"]);
  assert.equal(sushi.branches[0].quantity, 0);
});

test("Clopos sync only maps to admin-created categories and imports matching products", async (t) => {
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
  t.after(() => database.close());

  await pool.query("insert into branches (id, name) values ('north', 'North')");
  await pool.query(
    `insert into clopos_branches (branch_id, brand, client_id, venue_id)
     values ('north', 'brand', 'client', 1)`,
  );
  await pool.query(
    "select store_clopos_menu($1, $2::jsonb, $3::jsonb)",
    [
      "north",
      JSON.stringify([
        { id: 90, name: "Seasonal cakes" },
        { id: 91, name: "Unconfigured Clopos category" },
      ]),
      JSON.stringify([
        { id: 901, name: "Available pastry", category: 90, price: 20000, image: "https://images.example/available.jpg", active: true },
        { id: 902, name: "Unmapped pastry", category: 91, price: 18000, image: "https://images.example/unmapped.jpg", active: true },
      ]),
    ],
  );

  assert.deepEqual((await pool.query("select id from categories")).rows, []);
  assert.equal((await pool.query("select import_clopos_items() as added")).rows[0].added, 0);

  await pool.query(
    `insert into categories (id, name, image_key, sort_order)
     values ('seasonal-cakes', 'Seasonal cakes', 'admin-category-image', 0)`,
  );
  await pool.query(
    "select store_clopos_menu($1, $2::jsonb, $3::jsonb)",
    [
      "north",
      JSON.stringify([
        { id: 90, name: "Seasonal cakes" },
        { id: 91, name: "Unconfigured Clopos category" },
      ]),
      JSON.stringify([
        { id: 901, name: "Available pastry", category: 90, price: 20000, image: "https://images.example/available.jpg", active: true },
        { id: 902, name: "Unmapped pastry", category: 91, price: 18000, image: "https://images.example/unmapped.jpg", active: true },
      ]),
    ],
  );
  const mapped = await pool.query("select app_category_id from clopos_categories where id = 90");
  assert.equal(mapped.rows[0].app_category_id, "seasonal-cakes");
  assert.equal((await pool.query("select app_category_id from clopos_categories where id = 91")).rows[0].app_category_id, null);
  assert.equal((await pool.query("select import_clopos_items() as added")).rows[0].added, 1);
  await pool.query(
    "select store_clopos_stock($1, $2::jsonb)",
    ["north", JSON.stringify([{ id: 901, quantity: 3 }, { id: 902, quantity: 0 }])],
  );
  await pool.query("select apply_clopos()");

  const catalog = (await pool.query("select get_catalog() as catalog")).rows[0].catalog;
  assert.deepEqual(catalog.categories.map((category) => category.id), ["seasonal-cakes"]);
  assert.deepEqual(
    catalog.products.map((product) => ({
      id: product.id,
      branchIds: product.branches.map((branch) => branch.id),
    })),
    [{ id: "clopos-901", branchIds: ["north"] }],
  );
});

test("Clopos sync repairs products previously imported under generated categories", async (t) => {
  const database = new PGlite();
  await database.exec(schema);
  const query = async (sql, params) => {
    const result = await database.query(sql, params);
    return { ...result, rowCount: result.rows.length };
  };
  t.after(() => database.close());

  await query("insert into branches (id, name) values ('north', 'North')");
  await query(
    `insert into clopos_branches (branch_id, brand, client_id, venue_id)
     values ('north', 'brand', 'client', 1)`,
  );
  await query(
    `insert into categories (id, name, image_key)
     values ('clopos-category-92', 'Seasonal cakes', '')`,
  );
  await query(
    `insert into clopos_categories (id, name, app_category_id, auto_import)
     values (92, 'Seasonal cakes', 'clopos-category-92', false)`,
  );
  await query(
    `insert into clopos_items (id, name, category_id, price, image_url)
     values (921, 'Imported pastry', 92, 20000, 'https://images.example/pastry.jpg')`,
  );
  await query(
    `insert into products (id, category_id, name, price, image_url, active, clopos_id)
     values ('clopos-921', 'clopos-category-92', 'Imported pastry', 20000,
             'https://images.example/pastry.jpg', true, 921)`,
  );
  await query(
    `insert into categories (id, name, image_key, sort_order)
     values ('seasonal-cakes', 'Seasonal cakes', 'admin-category-image', 0)`,
  );
  await query(
    "select store_clopos_menu($1, $2::jsonb, $3::jsonb)",
    [
      "north",
      JSON.stringify([{ id: 92, name: "Seasonal cakes" }]),
      JSON.stringify([
        { id: 921, name: "Imported pastry", category: 92, price: 20000, image: "https://images.example/pastry.jpg", active: true },
      ]),
    ],
  );
  await query("select import_clopos_items()");

  const product = await query("select category_id from products where clopos_id = 921");
  assert.equal(product.rows[0].category_id, "seasonal-cakes");
  assert.equal((await query("select active from categories where id = 'clopos-category-92'")).rows.length, 0);
});

test("Clopos categories explicitly excluded in admin stay unmapped", async (t) => {
  const database = new PGlite();
  await database.exec(schema);
  const query = async (sql, params) => {
    const result = await database.query(sql, params);
    return { ...result, rowCount: result.rows.length };
  };
  t.after(() => database.close());

  await query("insert into branches (id, name) values ('north', 'North')");
  await query(
    `insert into clopos_branches (branch_id, brand, client_id, venue_id)
     values ('north', 'brand', 'client', 1)`,
  );
  await query(
    `insert into clopos_categories (id, name, auto_import)
     values (91, 'Hidden category', false)`,
  );
  await query(
    "select store_clopos_menu($1, $2::jsonb, $3::jsonb)",
    [
      "north",
      JSON.stringify([{ id: 91, name: "Hidden category" }]),
      JSON.stringify([
        { id: 903, name: "Hidden pastry", category: 91, price: 18000, image: "https://images.example/hidden.jpg", active: true },
      ]),
    ],
  );

  const category = await query("select app_category_id from clopos_categories where id = 91");
  assert.equal(category.rows[0].app_category_id, null);
  const imported = await query("select import_clopos_items() as added");
  assert.equal(imported.rows[0].added, 0);
});

test("Clopos menu sync refreshes images for products already imported into the app", async (t) => {
  const database = new PGlite();
  await database.exec(schema);
  const query = async (sql, params) => {
    const result = await database.query(sql, params);
    return { ...result, rowCount: result.rows.length };
  };
  t.after(() => database.close());

  await query("insert into branches (id, name) values ('north', 'North')");
  await query(
    `insert into clopos_branches (branch_id, brand, client_id, venue_id)
     values ('north', 'brand', 'client', 1)`,
  );
  await query(
    `insert into categories (id, name, image_key)
     values ('cakes', 'Cakes', 'cake-category')`,
  );
  await query(
    `insert into clopos_categories (id, name, app_category_id)
     values (90, 'Cakes', 'cakes')`,
  );
  await query(
    `insert into clopos_items (id, name, category_id, price, image_url)
     values (901, 'Cake', 90, 20000, 'https://images.example/old-cake.jpg')`,
  );
  await query(
    `insert into products (id, category_id, name, price, image_url, active, clopos_id)
     values ('clopos-901', 'cakes', 'Cake', 20000,
             'https://images.example/old-cake.jpg', true, 901)`,
  );

  await query(
    "select store_clopos_menu($1, $2::jsonb, $3::jsonb)",
    [
      "north",
      JSON.stringify([{ id: 90, name: "Cakes" }]),
      JSON.stringify([
        { id: 901, name: "Cake", category: 90, price: 20000, image: "https://images.example/new-cake.jpg", active: true },
      ]),
    ],
  );
  await query("select import_clopos_items()");

  const product = await query("select image_url from products where clopos_id = 901");
  assert.equal(product.rows[0].image_url, "https://images.example/new-cake.jpg");
});