import { createHmac, timingSafeEqual } from "node:crypto";
import { queueCloposStockSync } from "./admin_api.js";

const MAX_TIMESTAMP_AGE_SECONDS = 5 * 60;

export function createCloposWebhookHandler(pool, enqueueStockSync = queueCloposStockSync) {
  return async (request, response) => {
    const secret = process.env.CLOPOS_WEBHOOK_SECRET;
    if (!secret) {
      console.warn("CLOPOS_WEBHOOK_SECRET is not configured; rejecting Clopos webhooks.");
      return response.status(500).json({ code: "WEBHOOK_NOT_CONFIGURED" });
    }

    const webhookId = request.get("Webhook-Id");
    const timestamp = request.get("Webhook-Timestamp");
    const signature = request.get("Webhook-Signature");
    if (!Buffer.isBuffer(request.body)) {
      return response.status(400).json({ code: "INVALID_WEBHOOK_BODY" });
    }
    if (!verifyCloposWebhookSignature(secret, webhookId, timestamp, signature, request.body)) {
      return response.status(401).json({ code: "INVALID_WEBHOOK_SIGNATURE" });
    }

    let payload;
    try {
      payload = JSON.parse(request.body.toString("utf8"));
    } catch {
      return response.status(400).json({ code: "INVALID_WEBHOOK_JSON" });
    }
    if (!payload || typeof payload !== "object" || Array.isArray(payload)) {
      return response.status(400).json({ code: "INVALID_WEBHOOK_JSON" });
    }

    const data = payload.data && typeof payload.data === "object" && !Array.isArray(payload.data)
      ? payload.data
      : {};
    const rawEventType = payload.event ?? payload.type;
    const eventType = typeof rawEventType === "string"
      ? rawEventType
      : typeof rawEventType?.type === "string"
        ? rawEventType.type
        : typeof rawEventType?.name === "string"
          ? rawEventType.name
          : "unknown";
    const installationId = stringId(payload.installation_id ?? data.installation_id);
    const venueValue = data.venue?.id ?? data.venue_id ?? payload.venue_id ?? payload.venue?.id;
    const venueId = positiveIntegerId(venueValue);

    console.info("Clopos webhook received", {
      eventType: eventType.slice(0, 120),
      installationId: installationId?.slice(0, 160) ?? null,
      venueId: venueId ?? null,
    });

    if (!/order|receipt/i.test(eventType)) {
      return response.status(200).json({ ok: true, ignored: true });
    }
    if (!installationId || !venueId) {
      return response.status(400).json({ code: "WEBHOOK_BRANCH_ID_REQUIRED" });
    }

    try {
      const result = await enqueueStockSync(pool, installationId, venueId);
      return response.status(200).json({ ok: true, ...result });
    } catch (error) {
      console.error("Could not queue Clopos webhook stock sync:", error?.message ?? error);
      return response.status(500).json({ code: "WEBHOOK_SYNC_QUEUE_FAILED" });
    }
  };
}

export function verifyCloposWebhookSignature(secret, webhookId, timestamp, signature, rawBody, now = Date.now()) {
  if (
    typeof secret !== "string"
    || !secret
    || typeof webhookId !== "string"
    || !webhookId
    || typeof timestamp !== "string"
    || !/^\d+$/.test(timestamp)
    || typeof signature !== "string"
    || !signature
    || !Buffer.isBuffer(rawBody)
  ) {
    return false;
  }

  const timestampSeconds = Number(timestamp);
  if (
    !Number.isSafeInteger(timestampSeconds)
    || Math.abs(Math.floor(now / 1000) - timestampSeconds) > MAX_TIMESTAMP_AGE_SECONDS
  ) {
    return false;
  }

  const key = webhookSecretKey(secret);
  if (!key?.length) return false;

  const expected = createHmac("sha256", key)
    .update(`${webhookId}.${timestamp}.`)
    .update(rawBody)
    .digest();
  const candidates = signature
    .trim()
    .split(/\s+/)
    .flatMap((value) => {
      const match = /^v1[=,](.+)$/.exec(value);
      if (!match) return [];
      const decoded = signatureBytes(match[1]);
      return decoded ? [decoded] : [];
    });

  return candidates.some((candidate) => (
    candidate.length === expected.length && timingSafeEqual(candidate, expected)
  ));
}

function webhookSecretKey(secret) {
  if (!secret.startsWith("whsec_")) return Buffer.from(secret, "utf8");
  return base64Bytes(secret.slice("whsec_".length));
}

function signatureBytes(value) {
  if (/^[a-f\d]{64}$/i.test(value)) return Buffer.from(value, "hex");
  const decoded = base64Bytes(value);
  return decoded?.length === 32 ? decoded : null;
}

function base64Bytes(value) {
  if (!/^[A-Za-z\d+/]+={0,2}$/.test(value) || value.length % 4 === 1) return null;
  const decoded = Buffer.from(value, "base64");
  return decoded.toString("base64").replace(/=+$/, "") === value.replace(/=+$/, "")
    ? decoded
    : null;
}

function stringId(value) {
  if (typeof value !== "string" && typeof value !== "number") return "";
  return String(value).trim();
}

function positiveIntegerId(value) {
  if (typeof value !== "string" && typeof value !== "number") return null;
  const text = String(value).trim();
  if (!/^\d+$/.test(text)) return null;
  const number = Number(text);
  return Number.isSafeInteger(number) && number > 0 ? number : null;
}