import assert from "node:assert/strict";
import { readFile } from "node:fs/promises";
import test from "node:test";
import { PGlite } from "@electric-sql/pglite";

const schema = await readFile(new URL("../sql/schema.sql", import.meta.url), "utf8");

test("Clopos imports products from new categories and marks availability per branch", async (t) => {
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
      JSON.stringify([{ id: 90, name: "Seasonal cakes" }]),
      JSON.stringify([
        { id: 901, name: "Available pastry", category: 90, price: 20000, image: "https://images.example/available.jpg", active: true },
        { id: 902, name: "Sold out pastry", category: 90, price: 18000, image: "https://images.example/sold-out.jpg", active: true },
      ]),
    ],
  );

  const mapped = await pool.query("select app_category_id from clopos_categories where id = 90");
  assert.equal(mapped.rows[0].app_category_id, "clopos-category-90");
  await pool.query("select import_clopos_items()");
  await pool.query(
    "select store_clopos_stock($1, $2::jsonb)",
    ["north", JSON.stringify([{ id: 901, quantity: 3 }, { id: 902, quantity: 0 }])],
  );
  await pool.query("select apply_clopos()");

  const catalog = (await pool.query("select get_catalog() as catalog")).rows[0].catalog;
  assert.ok(catalog.categories.some((category) => category.id === "clopos-category-90"));
  assert.deepEqual(
    catalog.products.map((product) => ({
      id: product.id,
      branchIds: product.branches.map((branch) => branch.id),
    })),
    [
      { id: "clopos-901", branchIds: ["north"] },
      { id: "clopos-902", branchIds: [] },
    ],
  );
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