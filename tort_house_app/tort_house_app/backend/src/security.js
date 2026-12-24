import {
  createCipheriv,
  createDecipheriv,
  createHmac,
  randomBytes,
  scryptSync,
  timingSafeEqual,
} from "node:crypto";

const passwordBytes = 64;
const tokenLifetimeSeconds = 60 * 60 * 24 * 7;

export function hashPassword(password, salt = randomBytes(16).toString("hex")) {
  const hash = scryptSync(password, salt, passwordBytes, { maxmem: 64 * 1024 * 1024 });
  return { salt, hash: hash.toString("hex") };
}

export function verifyPassword(password, salt, expectedHash) {
  const actual = scryptSync(password, salt, passwordBytes, { maxmem: 64 * 1024 * 1024 });
  const expected = Buffer.from(expectedHash, "hex");
  return actual.length === expected.length && timingSafeEqual(actual, expected);
}

export function signToken(account, secret, now = Math.floor(Date.now() / 1000)) {
  const header = encode({ alg: "HS256", typ: "JWT" });
  const payload = encode({
    sub: account.id,
    login: account.login,
    ver: account.token_version,
    iat: now,
    exp: now + tokenLifetimeSeconds,
  });
  const unsigned = `${header}.${payload}`;
  return `${unsigned}.${signature(unsigned, secret)}`;
}

export function verifyToken(token, secret, now = Math.floor(Date.now() / 1000)) {
  if (typeof token !== "string") return null;
  const parts = token.split(".");
  if (parts.length !== 3) return null;
  const unsigned = `${parts[0]}.${parts[1]}`;
  const expected = Buffer.from(signature(unsigned, secret));
  const actual = Buffer.from(parts[2]);
  if (actual.length !== expected.length || !timingSafeEqual(actual, expected)) return null;

  try {
    const header = decode(parts[0]);
    const payload = decode(parts[1]);
    if (header.alg !== "HS256" || typeof payload.sub !== "string") return null;
    if (!Number.isInteger(payload.exp) || payload.exp <= now) return null;
    return payload;
  } catch {
    return null;
  }
}

export function encryptSecret(value, encodedKey) {
  const key = decodeEncryptionKey(encodedKey);
  const iv = randomBytes(12);
  const cipher = createCipheriv("aes-256-gcm", key, iv);
  const encrypted = Buffer.concat([cipher.update(value, "utf8"), cipher.final()]);
  return { encrypted, iv, authTag: cipher.getAuthTag() };
}

export function decryptSecret(value, encodedKey) {
  const key = decodeEncryptionKey(encodedKey);
  const decipher = createDecipheriv("aes-256-gcm", key, value.iv);
  decipher.setAuthTag(value.authTag);
  return Buffer.concat([
    decipher.update(value.encrypted),
    decipher.final(),
  ]).toString("utf8");
}

function encode(value) {
  return Buffer.from(JSON.stringify(value)).toString("base64url");
}

function decode(value) {
  return JSON.parse(Buffer.from(value, "base64url").toString("utf8"));
}

function signature(value, secret) {
  return createHmac("sha256", secret).update(value).digest("base64url");
}

function decodeEncryptionKey(value) {
  if (!value) throw new Error("CLOPOS_ENCRYPTION_KEY is required.");
  const key = /^[a-f0-9]{64}$/i.test(value)
    ? Buffer.from(value, "hex")
    : Buffer.from(value, "base64");
  if (key.length !== 32) throw new Error("CLOPOS_ENCRYPTION_KEY must encode exactly 32 bytes.");
  return key;
}
