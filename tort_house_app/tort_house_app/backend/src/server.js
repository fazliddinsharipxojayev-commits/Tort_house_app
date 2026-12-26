import { readFile } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import path from "node:path";
import express from "express";
import pg from "pg";
import { createAdminRouter, createAuthRouter, startCloposSyncSchedule } from "./admin_api.js";
import { createCloposWebhookHandler } from "./clopos_webhook.js";
import { subscribeCatalogEvents } from "./catalog_events.js";
import { hashPassword } from "./security.js";
import { cancelOrder, createOrder, getOrders, OrderError } from "./orders.js";

const directory = path.dirname(fileURLToPath(import.meta.url));
const app = express();
const pool = new pg.Pool({ connectionString: process.env.DATABASE_URL });

app.disable("x-powered-by");
app.use((request, response, next) => {
  const origin = request.get("origin");
  const allowed = (process.env.CORS_ORIGINS ?? "")
    .split(",")
    .map((value) => value.trim())
    .filter(Boolean);
  if (!origin || allowed.includes(origin)) {
    if (origin) {
      response.set("Access-Control-Allow-Origin", origin);
      response.set("Vary", "Origin");
    }
    response.set("Access-Control-Allow-Headers", "Authorization, Content-Type");
    response.set("Access-Control-Allow-Methods", "GET, POST, PATCH, DELETE, OPTIONS");
    if (request.method === "OPTIONS") return response.sendStatus(204);
    return next();
  }
  return response.status(403).json({ code: "ORIGIN_NOT_ALLOWED", message: "Origin is not allowed." });
});
app.post(
  "/api/webhooks/clopos",
  express.raw({ type: "application/json", limit: "32kb" }),
  createCloposWebhookHandler(pool),
);
app.use(express.json({ limit: "32kb" }));
app.use("/v1/auth", createAuthRouter(pool));
app.use("/v1/admin", createAdminRouter(pool));

app.get("/v1/images/:bucket/:path", async (request, response, next) => {
  try {
    const { bucket, path } = request.params;
    const result = await pool.query(
      "select content_type, data from stored_images where bucket = $1 and path = $2",
      [bucket, path],
    );
    if (!result.rowCount) return response.sendStatus(404);
    response.set("Content-Type", result.rows[0].content_type);
    response.set("Cache-Control", "public, max-age=31536000, immutable");
    response.send(result.rows[0].data);
  } catch (error) {
    next(error);
  }
});

app.get("/health", async (_request, response) => {
  try {
    await pool.query("select 1");
    response.json({ status: "ok", database: "connected" });
  } catch {
    response.status(503).json({ status: "unavailable", database: "disconnected" });
  }
});

app.get("/v1/catalog", async (_request, response, next) => {
  try {
    const result = await pool.query("select get_catalog() as catalog");
    response.json(result.rows[0].catalog);
  } catch (error) {
    next(error);
  }
});

app.get("/v1/catalog/events", subscribeCatalogEvents);

app.post("/v1/orders", async (request, response, next) => {
  try {
    response.status(201).json(await createOrder(pool, request.body));
  } catch (error) {
    next(error);
  }
});

app.post("/v1/orders/lookup", async (request, response, next) => {
  try {
    response.json(await getOrders(pool, request.body?.tokens));
  } catch (error) {
    next(error);
  }
});

app.post("/v1/orders/:token/cancel", async (request, response, next) => {
  try {
    response.json(await cancelOrder(pool, request.params.token));
  } catch (error) {
    next(error);
  }
});

app.use((error, _request, response, _next) => {
  if (error instanceof OrderError) {
    return response.status(400).json({ code: "P0001", message: error.code });
  }
  if (error?.code && /^[0-9A-Z]{5}$/.test(error.code)) {
    const status = error.code === "23505" ? 409 :
      error.code === "23503" ? 409 :
      error.code === "23514" || error.code === "22P02" || error.code === "22023" ? 400 : 500;
    return response.status(status).json({ code: error.code, message: status === 500 ? "The request could not be completed." : error.message });
  }
  if (error?.type === "entity.too.large") {
    return response.status(413).json({ code: "PAYLOAD_TOO_LARGE", message: "The request is too large." });
  }
  console.error("Unhandled API error:", error);
  return response.status(500).json({ code: "INTERNAL", message: "The request could not be completed." });
});

async function start() {
  if (!process.env.DATABASE_URL) throw new Error("DATABASE_URL is required.");
  if (!process.env.JWT_SECRET || process.env.JWT_SECRET.length < 32) {
    throw new Error("JWT_SECRET must be at least 32 characters.");
  }
  if (!process.env.ADMIN_LOGIN || !process.env.ADMIN_PASSWORD || process.env.ADMIN_PASSWORD.length < 12) {
    throw new Error("Set ADMIN_LOGIN and an ADMIN_PASSWORD of at least 12 characters.");
  }
  if (!/^\d{4,8}$/.test(process.env.ADMIN_CANCEL_PIN ?? "")) {
    throw new Error("ADMIN_CANCEL_PIN must contain 4 to 8 digits.");
  }
  const schema = await readFile(path.resolve(directory, "../sql/schema.sql"), "utf8");
  await pool.query(schema);
  const credential = hashPassword(process.env.ADMIN_PASSWORD);
  await pool.query(
    `insert into admin_accounts (login, password_salt, password_hash)
     values ($1, $2, $3)
     on conflict (login) do nothing`,
    [process.env.ADMIN_LOGIN.trim().toLowerCase(), credential.salt, credential.hash],
  );
  const port = Number(process.env.PORT) || 8080;
  startCloposSyncSchedule(pool);
  app.listen(port, "0.0.0.0", () => {
    console.log(`Tort House API listening on ${port}`);
  });
}

start().catch((error) => {
  console.error("API startup failed:", error);
  process.exitCode = 1;
});
