import assert from "node:assert/strict";
import { createHmac } from "node:crypto";
import { createServer } from "node:http";
import { once } from "node:events";
import express from "express";
import test from "node:test";
import { queueCloposStockSync } from "../src/admin_api.js";
import { createCloposWebhookHandler, verifyCloposWebhookSignature } from "../src/clopos_webhook.js";

function makeSignature(secret, webhookId, timestamp, rawBody, encoding = "base64", prefix = "v1,") {
  const key = secret.startsWith("whsec_")
    ? Buffer.from(secret.slice("whsec_".length), "base64")
    : Buffer.from(secret, "utf8");
  const digest = createHmac("sha256", key)
    .update(`${webhookId}.${timestamp}.`)
    .update(rawBody)
    .digest(encoding);
  return `${prefix}${digest}`;
}

test("Clopos webhook signatures accept standard base64 and hex v1 formats", () => {
  const secret = `whsec_${Buffer.from("test-signing-key").toString("base64")}`;
  const webhookId = "evt-test-1";
  const timestamp = String(Math.floor(Date.now() / 1000));
  const rawBody = Buffer.from('{ "event": "receipt.closed" }');

  assert.equal(
    verifyCloposWebhookSignature(
      secret,
      webhookId,
      timestamp,
      makeSignature(secret, webhookId, timestamp, rawBody),
      rawBody,
    ),
    true,
  );
  assert.equal(
    verifyCloposWebhookSignature(
      secret,
      webhookId,
      timestamp,
      makeSignature(secret, webhookId, timestamp, rawBody, "hex", "v1="),
      rawBody,
    ),
    true,
  );
  assert.equal(
    verifyCloposWebhookSignature(secret, webhookId, timestamp, "v1,invalid", rawBody),
    false,
  );
  assert.equal(
    verifyCloposWebhookSignature(
      secret,
      webhookId,
      String(Number(timestamp) - 301),
      makeSignature(secret, webhookId, timestamp, rawBody),
      rawBody,
    ),
    false,
  );
});

test("Clopos webhook verifies and parses the exact raw body before queueing stock sync", async (t) => {
  const secret = "test-webhook-secret";
  const previousSecret = process.env.CLOPOS_WEBHOOK_SECRET;
  process.env.CLOPOS_WEBHOOK_SECRET = secret;
  const queued = [];
  const handler = createCloposWebhookHandler({}, async (...args) => {
    queued.push(args);
    return { queued: 1 };
  });
  const app = express();
  app.post(
    "/api/webhooks/clopos",
    express.raw({ type: "application/json", limit: "32kb" }),
    handler,
  );
  const server = createServer(app);
  server.listen(0, "127.0.0.1");
  await once(server, "listening");
  t.after(async () => {
    if (previousSecret === undefined) delete process.env.CLOPOS_WEBHOOK_SECRET;
    else process.env.CLOPOS_WEBHOOK_SECRET = previousSecret;
    await new Promise((resolve, reject) => {
      server.close((error) => error ? reject(error) : resolve());
    });
  });

  const webhookId = "evt-test-2";
  const timestamp = String(Math.floor(Date.now() / 1000));
  const rawBody = '{ "event" : "receipt.closed", "installation_id" : "install-1", "data" : { "venue" : { "id" : 42 } } }';
  const response = await fetch(`http://127.0.0.1:${server.address().port}/api/webhooks/clopos`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "webhook-id": webhookId,
      "webhook-timestamp": timestamp,
      "webhook-signature": makeSignature(secret, webhookId, timestamp, rawBody),
    },
    body: rawBody,
  });

  assert.equal(response.status, 200);
  assert.equal((await response.json()).ok, true);
  assert.equal(queued.length, 1);
  assert.equal(queued[0][1], "install-1");
  assert.equal(queued[0][2], 42);

  const alternateId = "evt-test-3";
  const alternateTimestamp = String(Math.floor(Date.now() / 1000));
  const alternateBody = JSON.stringify({
    type: "order.updated",
    data: { installation_id: "install-2", venue_id: "7" },
  });
  const alternateResponse = await fetch(`http://127.0.0.1:${server.address().port}/api/webhooks/clopos`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "webhook-id": alternateId,
      "webhook-timestamp": alternateTimestamp,
      "webhook-signature": makeSignature(secret, alternateId, alternateTimestamp, alternateBody),
    },
    body: alternateBody,
  });
  assert.equal(alternateResponse.status, 200);
  assert.equal(queued.length, 2);
  assert.equal(queued[1][1], "install-2");
  assert.equal(queued[1][2], 7);

  const rejectedResponse = await fetch(`http://127.0.0.1:${server.address().port}/api/webhooks/clopos`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "webhook-id": alternateId,
      "webhook-timestamp": alternateTimestamp,
      "webhook-signature": "v1,invalid",
    },
    body: alternateBody,
  });
  assert.equal(rejectedResponse.status, 401);
  assert.equal(queued.length, 2);
});

test("Clopos webhook stock sync matches the installation and venue and applies a cooldown", async () => {
  const calls = [];
  const pool = {
    async query(sql, params) {
      assert.match(sql, /open_api_installation_id = \$1 and venue_id = \$2/);
      assert.deepEqual(params, ["install-cooldown-test", 8142]);
      return { rows: [{ branch_id: "webhook-cooldown-test" }] };
    },
  };
  const sync = async (...args) => {
    calls.push(args);
    return { ok: true };
  };

  assert.deepEqual(
    await queueCloposStockSync(pool, "install-cooldown-test", 8142, sync),
    { matched: 1, queued: 1 },
  );
  assert.deepEqual(
    await queueCloposStockSync(pool, "install-cooldown-test", 8142, sync),
    { matched: 1, queued: 0 },
  );
  await new Promise((resolve) => setImmediate(resolve));
  assert.equal(calls.length, 1);
  assert.equal(calls[0][1].branch, "webhook-cooldown-test");
  assert.equal(calls[0][1].mode, "stock");
});