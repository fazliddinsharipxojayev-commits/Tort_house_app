"use client";

import { createApiClient } from "@/lib/api_client";

let client: ReturnType<typeof createApiClient> | null = null;

export function db() {
  client ??= createApiClient();
  return client;
}
