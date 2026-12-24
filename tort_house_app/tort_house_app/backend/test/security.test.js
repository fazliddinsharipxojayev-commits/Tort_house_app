import test from "node:test";
import assert from "node:assert/strict";
import { hashPassword, signToken, verifyPassword, verifyToken } from "../src/security.js";
import { distanceKm, normalizeItems, OrderError } from "../src/orders.js";

test("password hashes verify only the original password", () => {
  const hashed = hashPassword("correct horse battery staple");
  assert.equal(verifyPassword("correct horse battery staple", hashed.salt, hashed.hash), true);
  assert.equal(verifyPassword("wrong password", hashed.salt, hashed.hash), false);
});

test("admin access tokens are signed and expire", () => {
  const account = { id: "account-1", login: "admin", token_version: 0 };
  const token = signToken(account, "test-secret", 1000);
  assert.equal(verifyToken(token, "test-secret", 1001)?.sub, account.id);
  assert.equal(verifyToken(token, "incorrect-secret", 1001), null);
  assert.equal(verifyToken(token, "test-secret", 1000 + 60 * 60 * 24 * 7), null);
});

test("order items aggregate duplicates and reject invalid quantities", () => {
  assert.deepEqual(
    normalizeItems([
      { product_id: "cake", quantity: 2 },
      { product_id: "cake", quantity: 3 },
      { product_id: "tea", quantity: 1 },
    ]),
    [
      { product_id: "cake", quantity: 5 },
      { product_id: "tea", quantity: 1 },
    ],
  );
  assert.throws(
    () => normalizeItems([{ product_id: "cake", quantity: 0 }]),
    (error) => error instanceof OrderError && error.code === "BAD_REQUEST",
  );
});

test("delivery distance uses the branch and customer coordinates", () => {
  assert.equal(distanceKm(41.0728, 71.8115, 41.0728, 71.8115), 0);
  assert.ok(distanceKm(41.0728, 71.8115, 41.0828, 71.8115) > 1);
});
