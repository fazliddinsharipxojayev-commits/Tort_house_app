import assert from "node:assert/strict";
import test from "node:test";
import { deliveryZonesFor } from "../src/orders.js";

test("shared delivery locations take precedence while branch zones remain fallback", () => {
  const shared = [{ id: "north-town", name: "North Town", fee: 18000 }];
  const branch = {
    delivery_zones: [{ id: "branch-zone", name: "Branch zone", fee: 9000 }],
  };

  assert.deepEqual(deliveryZonesFor({ delivery_locations: shared }, branch), shared);
  assert.deepEqual(deliveryZonesFor({}, branch), branch.delivery_zones);
  assert.deepEqual(deliveryZonesFor({ delivery_locations: [] }, branch), branch.delivery_zones);
});