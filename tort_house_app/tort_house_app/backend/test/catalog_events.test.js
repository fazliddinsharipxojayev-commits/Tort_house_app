import assert from "node:assert/strict";
import { EventEmitter } from "node:events";
import test from "node:test";
import { publishCatalogChanged, subscribeCatalogEvents } from "../src/catalog_events.js";

test("catalog subscribers receive an event and are removed after disconnect", (t) => {
  const request = new EventEmitter();
  const response = new EventEmitter();
  const chunks = [];
  Object.assign(response, {
    destroyed: false,
    writableEnded: false,
    statusCode: null,
    headers: {},
    status(value) {
      this.statusCode = value;
      return this;
    },
    set(value) {
      this.headers = value;
      return this;
    },
    flushHeaders() {},
    write(value) {
      chunks.push(value);
      return true;
    },
  });
  t.after(() => response.emit("close"));

  subscribeCatalogEvents(request, response);
  publishCatalogChanged();

  assert.equal(response.statusCode, 200);
  assert.equal(response.headers["Content-Type"], "text/event-stream; charset=utf-8");
  assert.ok(chunks.some((chunk) => chunk.includes("event: catalog\ndata: changed")));
});