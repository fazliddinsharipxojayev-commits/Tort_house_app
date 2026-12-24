import type {
  Availability,
  Banner,
  Branch,
  Category,
  CloposBranch,
  CloposCategory,
  CloposItem,
  Order,
  Product,
  Promo,
} from "@/lib/admin";

type ApiError = { code?: string; message: string; status?: number; context?: Response };
type ApiResult<T> = { data: T; error: ApiError | null };

type ApiUser = {
  id: string;
  email: string;
  aud: string;
  role: string;
  app_metadata: Record<string, unknown>;
  user_metadata: Record<string, unknown>;
};

type ApiSession = {
  access_token: string;
  token_type: string;
  expires_in: number;
  expires_at: number;
  refresh_token: string;
  user: ApiUser;
};

type AuthListener = (event: string, session: ApiSession | null) => void;
type TableRows = {
  branches: Branch;
  categories: Category;
  products: Product;
  product_branch_availability: Availability;
  banners: Banner;
  promos: Promo;
  settings: { key: string; value: unknown };
  orders: Order;
  admin_users: { user_id: string };
  clopos_branches: CloposBranch;
  clopos_categories: CloposCategory;
  clopos_items: CloposItem;
  clopos_stock: CloposItem["clopos_stock"][number];
};

const tokenKey = "tort-house-api-token";
const backendUrl = (process.env.NEXT_PUBLIC_API_URL || "http://localhost:8080").replace(/\/+$/, "");
const authListeners = new Set<AuthListener>();

export function createApiClient() {
  return {
    from: createQuery,
    rpc(name: string, args: Record<string, unknown> = {}) {
      return request(`/v1/admin/rpc/${encodeURIComponent(name)}`, {
        method: "POST",
        body: JSON.stringify(args),
      });
    },
    auth: {
      async signInWithPassword(credentials: { email: string; password: string }) {
        const login = credentials.email.split("@")[0];
        const result = await request<ApiSession>("/v1/auth/login", {
          method: "POST",
          body: JSON.stringify({ login, password: credentials.password }),
          authenticated: false,
        });
        if (!result.error) {
          saveToken(result.data.access_token);
          emitAuth("SIGNED_IN", result.data);
        }
        return result;
      },
      async updateUser(attributes: { password?: string }) {
        const result = await request<ApiSession>("/v1/auth/password", {
          method: "PUT",
          body: JSON.stringify({ password: attributes.password }),
        });
        if (!result.error) {
          saveToken(result.data.access_token);
          emitAuth("USER_UPDATED", result.data);
        }
        return { data: result.error ? null : { user: result.data.user }, error: result.error };
      },
      async signOut(_options?: { scope?: string }) {
        void _options;
        await request("/v1/auth/logout", { method: "POST" });
        saveToken("");
        emitAuth("SIGNED_OUT", null);
        return { error: null };
      },
      onAuthStateChange(listener: AuthListener) {
        authListeners.add(listener);
        void initialSession(listener);
        return {
          data: {
            subscription: {
              unsubscribe: () => authListeners.delete(listener),
            },
          },
        };
      },
    },
    storage: {
      from(bucket: string) {
        return {
          async upload(path: string, body: Blob, options: { contentType?: string; cacheControl?: string } = {}) {
            return request(`/v1/admin/storage/${encodeURIComponent(bucket)}/${encodeURIComponent(path)}`, {
              method: "POST",
              body,
              headers: { "Content-Type": options.contentType ?? body.type ?? "application/octet-stream" },
            });
          },
          getPublicUrl(path: string) {
            return {
              data: {
                publicUrl: `${backendUrl}/v1/images/${encodeURIComponent(bucket)}/${encodeURIComponent(path)}`,
              },
            };
          },
        };
      },
    },
    functions: {
      invoke(name: string, options: { body?: unknown } = {}) {
        return request(`/v1/admin/functions/${encodeURIComponent(name)}`, {
          method: "POST",
          body: JSON.stringify(options.body ?? {}),
        });
      },
    },
    channel(name: string) {
      return new ApiChannel(name);
    },
    async removeChannel(channel: ApiChannel) {
      channel.unsubscribe();
      return "ok";
    },
  };
}

function createQuery<K extends keyof TableRows>(table: K): ApiQuery<TableRows[K][]>;
function createQuery(table: string): ApiQuery<Record<string, unknown>[]>;
function createQuery(table: string) {
  return new ApiQuery(table);
}

class ApiQuery<T> implements PromiseLike<ApiResult<T>> {
  private method = "GET";
  private body: unknown;
  private readonly filters: string[] = [];
  private readonly orders: string[] = [];
  private selection = "*";
  private limitValue: number | undefined;
  private offsetValue: number | undefined;
  private conflict: string | undefined;
  private readonly disjunctions: string[] = [];

  constructor(private readonly table: string) {}

  select(columns = "*") {
    this.selection = columns;
    return this;
  }

  insert(values: unknown) {
    this.method = "POST";
    this.body = values;
    return this;
  }

  upsert(values: unknown, options: { onConflict?: string } = {}) {
    this.method = "POST";
    this.body = values;
    this.conflict = options.onConflict;
    return this;
  }

  update(values: unknown) {
    this.method = "PATCH";
    this.body = values;
    return this;
  }

  delete() {
    this.method = "DELETE";
    return this;
  }

  eq(column: string, value: unknown) {
    return this.filter(column, "eq", value);
  }

  gte(column: string, value: unknown) {
    return this.filter(column, "gte", value);
  }

  lte(column: string, value: unknown) {
    return this.filter(column, "lte", value);
  }

  in(column: string, values: unknown[]) {
    return this.filter(column, "in", values);
  }

  not(column: string, operator: string, value: string) {
    if (operator === "in") {
      const values = value.replace(/^\(|\)$/g, "").split(",").filter(Boolean);
      return this.filter(column, "not_in", values);
    }
    return this.filter(column, `not_${operator}`, value);
  }

  or(expression: string) {
    this.disjunctions.push(expression);
    return this;
  }

  order(column: string, options: { ascending?: boolean; nullsFirst?: boolean } = {}) {
    this.orders.push(`${column}:${options.ascending === false ? "desc" : "asc"}:${options.nullsFirst ? "first" : "last"}`);
    return this;
  }

  limit(value: number) {
    this.limitValue = value;
    return this;
  }

  range(from: number, to: number) {
    this.offsetValue = from;
    this.limitValue = Math.max(0, to - from + 1);
    return this;
  }

  async maybeSingle(): Promise<ApiResult<T extends Array<infer Row> ? Row | null : T>> {
    const result = await this.execute();
    return {
      ...result,
      data: (Array.isArray(result.data) ? result.data[0] ?? null : result.data) as
        T extends Array<infer Row> ? Row | null : T,
    };
  }

  async single(): Promise<ApiResult<T extends Array<infer Row> ? Row : T>> {
    const result = await this.maybeSingle();
    if (!result.error && result.data == null) {
      return { data: null as T extends Array<infer Row> ? Row : T, error: { code: "PGRST116", message: "No rows found.", status: 406 } };
    }
    return result as ApiResult<T extends Array<infer Row> ? Row : T>;
  }

  then<TResult1 = ApiResult<T>, TResult2 = never>(
    onfulfilled?: ((value: ApiResult<T>) => TResult1 | PromiseLike<TResult1>) | null,
    onrejected?: ((reason: unknown) => TResult2 | PromiseLike<TResult2>) | null,
  ): PromiseLike<TResult1 | TResult2> {
    return this.execute().then(onfulfilled, onrejected);
  }

  private filter(column: string, operator: string, value: unknown) {
    this.filters.push(JSON.stringify([column, operator, value]));
    return this;
  }

  private execute(): Promise<ApiResult<T>> {
    const query = new URLSearchParams({ select: this.selection });
    for (const filter of this.filters) query.append("filter", filter);
    for (const order of this.orders) query.append("order", order);
    for (const disjunction of this.disjunctions) query.append("or", disjunction);
    if (this.limitValue != null) query.set("limit", String(this.limitValue));
    if (this.offsetValue != null) query.set("offset", String(this.offsetValue));
    if (this.conflict) query.set("on_conflict", this.conflict);
    return request<T>(`/v1/admin/data/${encodeURIComponent(this.table)}?${query}`, {
      method: this.method,
      ...(this.body === undefined ? {} : { body: JSON.stringify(this.body) }),
    });
  }
}

class ApiChannel {
  constructor(readonly name: string) {}

  on(_event: string, _filter: Record<string, unknown>, _callback: () => void) {
    void _event;
    void _filter;
    void _callback;
    return this;
  }

  subscribe(callback?: (state: string) => void) {
    queueMicrotask(() => callback?.("SUBSCRIBED"));
    return this;
  }

  unsubscribe() {}
}

async function request<T = unknown>(
  path: string,
  options: RequestInit & { authenticated?: boolean } = {},
): Promise<ApiResult<T>> {
  const { authenticated = true, ...fetchOptions } = options;
  const headers = new Headers(fetchOptions.headers);
  if (fetchOptions.body && !(fetchOptions.body instanceof Blob) && !headers.has("Content-Type")) {
    headers.set("Content-Type", "application/json");
  }
  if (authenticated) {
    const token = readToken();
    if (token) headers.set("Authorization", `Bearer ${token}`);
  }

  try {
    const response = await fetch(`${backendUrl}${path}`, { ...fetchOptions, headers });
    const body = await response.json().catch(() => null);
    if (!response.ok) {
      return {
        data: null as T,
        error: {
          code: body?.code,
          message: body?.message ?? `Request failed (${response.status}).`,
          status: response.status,
          context: response,
        },
      };
    }
    return { data: body as T, error: null };
  } catch (error) {
    return {
      data: null as T,
      error: { message: error instanceof Error ? error.message : "Network request failed." },
    };
  }
}

function readToken() {
  try {
    return window.localStorage.getItem(tokenKey) ?? "";
  } catch {
    return "";
  }
}

function saveToken(token: string) {
  try {
    if (token) window.localStorage.setItem(tokenKey, token);
    else window.localStorage.removeItem(tokenKey);
  } catch {
    emitAuth("SIGNED_OUT", null);
  }
}

async function initialSession(listener: AuthListener) {
  const token = readToken();
  if (!token) {
    listener("INITIAL_SESSION", null);
    return;
  }
  const result = await request<{ user: ApiUser }>("/v1/auth/me");
  if (result.error) {
    saveToken("");
    listener("INITIAL_SESSION", null);
    return;
  }
  listener("INITIAL_SESSION", {
    access_token: token,
    token_type: "bearer",
    expires_in: 0,
    expires_at: 0,
    refresh_token: "",
    user: result.data.user,
  });
}

function emitAuth(event: string, session: ApiSession | null) {
  for (const listener of authListeners) listener(event, session);
}
