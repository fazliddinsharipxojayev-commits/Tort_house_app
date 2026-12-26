const subscribers = new Set();

export function subscribeCatalogEvents(request, response) {
  response.status(200);
  response.set({
    "Cache-Control": "no-cache, no-transform",
    Connection: "keep-alive",
    "Content-Type": "text/event-stream; charset=utf-8",
    "X-Accel-Buffering": "no",
  });
  response.flushHeaders?.();
  response.write("retry: 3000\n\n");
  subscribers.add(response);

  const heartbeat = setInterval(() => {
    if (!response.destroyed) response.write(": keep-alive\n\n");
  }, 25_000);
  const cleanup = () => {
    clearInterval(heartbeat);
    subscribers.delete(response);
  };
  response.on("close", cleanup);
}

export function publishCatalogChanged() {
  for (const response of subscribers) {
    if (response.destroyed || response.writableEnded) {
      subscribers.delete(response);
      continue;
    }
    try {
      response.write("event: catalog\ndata: changed\n\n");
    } catch {
      subscribers.delete(response);
    }
  }
}