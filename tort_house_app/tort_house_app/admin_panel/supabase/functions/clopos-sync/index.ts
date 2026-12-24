// Clopos → ilova bazasi. Uni jadval (pg_cron) va admin paneldagi «Yangilash» tugmasi chaqiradi.
// Clopos’ga faqat o‘qish so‘rovlari ketadi, kassada hech narsa o‘zgarmaydi.
import postgres from "npm:postgres@3.4.7";

const API = Deno.env.get("CLOPOS_API") ?? "https://integrations.clopos.com/open-api";
const PAGE = 100;

const sql = postgres(Deno.env.get("SUPABASE_DB_URL")!, {
  prepare: false,
  max: 3,
  idle_timeout: 20,
  connect_timeout: 15,
});

type Connection = {
  branch: string;
  brand: string;
  client_id: string;
  client_secret: string | null;
  venue_id: number;
  integrator_id: string;
  token: string | null;
};
type Row = Record<string, unknown>;

/** Egasiga ko‘rsatiladigan xato. */
class Problem extends Error {}

const cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, apikey, content-type, x-client-info",
  "access-control-allow-methods": "POST, OPTIONS",
};
const reply = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "content-type": "application/json" },
  });

// --------------------------------------------------------------------- Clopos

/** Kirishlar navbat bilan: Clopos bir brendga faqat oxirgi ikkita tokenni qoldiradi. */
let turn: Promise<unknown> = Promise.resolve();
function inTurn<T>(job: () => Promise<T>): Promise<T> {
  const next = turn.then(job);
  turn = next.catch(() => undefined);
  return next;
}

class Clopos {
  constructor(private readonly at: Connection) {}

  /** Ishlaydigan token: avval umumiysi, u rad etilgan bo‘lsagina yangi kirish. */
  private async token(rejected: string): Promise<string> {
    if (this.at.token && this.at.token !== rejected) return this.at.token;
    return await inTurn(async () => {
      const [row] = await sql<{ token: string | null }[]>`
        select private.clopos_connection(${this.at.branch}) ->> 'token' as token`;
      if (!row?.token || row.token === rejected) return await this.login();
      this.at.token = row.token;
      return row.token;
    });
  }

  private get base() {
    // Integrator ID berilgan bo‘lsa yangi (v2) API, aks holda saytdagi kabi oddiy ulanish.
    return this.at.integrator_id ? `${API}/v2` : API;
  }

  private async send(url: string, init: RequestInit): Promise<{ status: number; json: Row }> {
    for (let attempt = 0; ; attempt++) {
      let status = 0;
      try {
        const response = await fetch(url, { ...init, signal: AbortSignal.timeout(20_000) });
        status = response.status;
        const text = await response.text();
        if (status !== 429 && status < 500) {
          try {
            return { status, json: JSON.parse(text) as Row };
          } catch {
            return { status, json: { success: false, message: "" } };
          }
        }
      } catch {
        // Aloqa uzildi: pastda qayta urinamiz.
      }
      if (attempt === 2) {
        throw new Problem(
          status === 429
            ? "Clopos so‘rovlar sonini chekladi, keyingi yangilanishda qayta urinamiz."
            : "Clopos javob bermayapti, keyingi yangilanishda qayta urinamiz.",
        );
      }
      await new Promise((done) => setTimeout(done, 800 * 2 ** attempt));
    }
  }

  private async login(): Promise<string> {
    const { at } = this;
    if (!at.client_secret) throw new Problem("Client Secret kiritilmagan.");
    const { status, json } = await this.send(`${this.base}/auth`, {
      method: "POST",
      headers: { "content-type": "application/json", accept: "application/json" },
      body: JSON.stringify({
        client_id: at.client_id,
        client_secret: at.client_secret,
        brand: at.brand,
        ...(at.integrator_id ? { integrator_id: at.integrator_id } : { venue_id: at.venue_id }),
      }),
    });
    const token = typeof json.token === "string" ? json.token : "";
    if (!token) {
      const reason = textOf(json.message) || textOf(json.error);
      throw new Problem(
        `Clopos kalitni qabul qilmadi (${status}${reason ? `: ${reason.slice(0, 120)}` : ""}). ` +
          "Brend, Client ID, Client Secret va Venue ID to‘g‘riligini tekshiring.",
      );
    }
    const life = Math.max(Number(json.expires_in) || 3600, 300);
    at.token = token;
    await sql`
      insert into private.clopos_tokens (branch_id, token, expires_at)
      values (${at.branch}, ${token}, now() + ${life} * interval '1 second')
      on conflict (branch_id) do update set token = excluded.token, expires_at = excluded.expires_at`;
    return token;
  }

  async get(path: string, params: Record<string, string | number> = {}): Promise<Row> {
    const query = new URLSearchParams(
      Object.entries(params).map(([key, value]) => [key, String(value)]),
    );
    const url = `${this.base}/${path}${query.size ? `?${query}` : ""}`;
    let rejected = "";
    for (let attempt = 0; ; attempt++) {
      const token = await this.token(rejected);
      const { status, json } = await this.send(url, {
        headers: {
          accept: "application/json",
          "x-token": token,
          "x-brand": this.at.brand,
          "x-venue": String(this.at.venue_id),
        },
      });
      if (status < 400 && json.success !== false) return json;
      if (status === 401) {
        rejected = token;
        if (attempt < 3) continue;
        throw new Problem("Clopos ulanishni uzdi, keyingi yangilanishda qayta ulanamiz.");
      }
      const reason = textOf(json.message) || textOf(json.error);
      throw new Problem(`Clopos xato qaytardi (${status}${reason ? `: ${reason.slice(0, 120)}` : ""}).`);
    }
  }

  /** Hamma sahifalar. Clopos sahifa hajmini kichraytirsa yoki `page` ni bilmasa ham to‘xtaydi. */
  async all(path: string): Promise<Row[]> {
    const found = new Map<string, Row>();
    const take = (json: Row) => {
      let fresh = 0;
      for (const row of rowsOf(json)) {
        const id = String(row.id ?? "");
        if (id && !found.has(id)) {
          found.set(id, row);
          fresh++;
        }
      }
      return fresh;
    };
    const first = await this.get(path, { page: 1, limit: PAGE });
    if (take(first) === 0) return [];
    const total = Number(first.total) || 0;
    for (let page = 2; page <= 120; page += 4) {
      if (total > 0 && total > rowsOf(first).length && found.size >= total) break;
      const batch = await Promise.all(
        [0, 1, 2, 3].map((step) => this.get(path, { page: page + step, limit: PAGE })),
      );
      if (batch.map(take).some((fresh) => fresh === 0)) break;
    }
    return [...found.values()];
  }
}

function textOf(value: unknown): string {
  if (typeof value === "string") return value;
  if (Array.isArray(value)) return textOf(value[0]);
  if (value && typeof value === "object") return textOf((value as Row).message);
  return "";
}

function rowsOf(json: Row): Row[] {
  const data = json.data as unknown;
  if (Array.isArray(data)) return data as Row[];
  const inner = (data as Row | null)?.data;
  return Array.isArray(inner) ? (inner as Row[]) : [];
}

// ----------------------------------------------------------------- o‘girish

const integer = (value: unknown) => {
  const number = Math.round(Number(value));
  return Number.isSafeInteger(number) && number > 0 && number < 2_000_000_000 ? number : 0;
};

function imageOf(row: Row): string {
  const media = Array.isArray(row.media) ? (row.media as Row[]) : [];
  for (const source of [row.image, ...media.map((item) => item.urls)]) {
    if (typeof source === "string" && source.startsWith("https://")) return source;
    if (!source || typeof source !== "object") continue;
    const sizes = source as Row;
    for (const key of ["extra_large", "large", "original_large", "original", "thumb"]) {
      const url = sizes[key];
      if (typeof url === "string" && url.startsWith("https://")) return url;
    }
  }
  return "";
}

const sellable = new Set(["GOODS", "DISH", ""]);
const isOn = (row: Row) =>
  Number(row.status ?? 1) === 1 && !row.deleted_at && row.hidden !== true && row.hidden !== 1;

function categoriesOf(rows: Row[]): { id: number; name: string }[] {
  return rows.flatMap((row) => [
    ...(integer(row.id) ? [{ id: integer(row.id), name: String(row.name ?? "").trim() }] : []),
    ...categoriesOf(Array.isArray(row.children) ? (row.children as Row[]) : []),
  ]);
}

function itemsOf(rows: Row[], skipped: Set<number>) {
  const items: Row[] = [];
  const add = (row: Row, name: string, parent: Row) => {
    const id = integer(row.id);
    const category = integer(parent.category_id);
    // Mijoz telefoni yozilgan bir martalik buyurtmalar bizga kerak emas, saqlanmaydi.
    if (!id || !name || skipped.has(category) || /\d{6,}/.test(name.replace(/\D/g, ""))) return;
    items.push({
      id,
      name: name.slice(0, 120),
      category: category || null,
      price: integer(row.price),
      image: imageOf(row) || imageOf(parent),
      active: isOn(row) && isOn(parent),
    });
  };
  for (const row of rows) {
    if (!sellable.has(String(row.type ?? "").toUpperCase())) continue;
    const name = String(row.name ?? "").trim();
    const variants = Array.isArray(row.modifications) ? (row.modifications as Row[]) : [];
    if (variants.length === 0) add(row, name, row);
    for (const variant of variants) add(variant, `${name} ${String(variant.name ?? "").trim()}`.trim(), row);
  }
  return items;
}

// ---------------------------------------------------------------- yangilash

async function syncBranch(branch: string, withMenu: boolean) {
  const [found] = await sql<{ value: Connection | null }[]>`
    select private.clopos_connection(${branch}) as value`;
  if (!found?.value) throw new Problem("Bu filial Clopos’ga ulanmagan.");
  const clopos = new Clopos(found.value);
  try {
    let menu: { categories: Row[]; items: Row[] } | null = null;
    if (withMenu) {
      const categories = categoriesOf(await clopos.all("categories"));
      // «Zakaz tortlar»: har bir mijoz buyurtmasi alohida nom bilan yozilgan bo‘lim.
      const skipped = new Set(categories.filter((row) => /zakaz/i.test(row.name)).map((row) => row.id));
      const items = itemsOf(await clopos.all("products"), skipped);
      menu = { categories: categories.filter((row) => !skipped.has(row.id)), items };
    }
    const stock = rowsOf(await clopos.get("products/stop-list")).map((row) => ({
      id: integer(row.id),
      quantity: Math.max(0, Math.floor(Number(row.limit) || 0)),
    }));
    await sql.begin(async (tx) => {
      if (menu) {
        await tx`select private.clopos_store_menu(${branch}, ${tx.json(menu.categories as never)}, ${tx.json(menu.items as never)})`;
      }
      await tx`select private.clopos_store_stock(${branch}, ${tx.json(stock as never)})`;
      await tx`select private.clopos_finish(${withMenu})`;
    });
    return { branch, ok: true, items: menu?.items.length ?? null, stock: stock.length };
  } catch (error) {
    const message = String((error as Error)?.message ?? error);
    const text =
      error instanceof Problem ? message
      : message.includes("SHORT_MENU") ? "Clopos menyuni to‘liq bermadi, eski menyu saqlab qolindi."
      : "Bazaga yozib bo‘lmadi.";
    console.error(branch, message);
    await sql`update public.clopos_branches set last_error = ${text}, error_at = coalesce(error_at, now())
              where branch_id = ${branch}`;
    return { branch, ok: false, error: text };
  }
}

/** Jadval maxfiy kalit bilan, admin esa o‘z hisobi bilan chaqiradi. */
async function allowed(request: Request): Promise<boolean> {
  const key = request.headers.get("x-sync-key");
  if (key) {
    const [row] = await sql<{ ok: boolean }[]>`select private.is_sync_key(${key}) as ok`;
    return row?.ok === true;
  }
  const authorization = request.headers.get("authorization");
  const apikey = request.headers.get("apikey");
  if (!authorization?.startsWith("Bearer ") || !apikey) return false;
  const response = await fetch(`${Deno.env.get("SUPABASE_URL")}/auth/v1/user`, {
    headers: { authorization, apikey },
    signal: AbortSignal.timeout(10_000),
  });
  if (!response.ok) return false;
  const { id } = (await response.json()) as { id?: string };
  if (!id) return false;
  const [row] = await sql<{ ok: boolean }[]>`
    select exists (select 1 from public.admin_users where user_id = ${id}::uuid) as ok`;
  return row?.ok === true;
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response(null, { headers: cors });
  if (request.method !== "POST") return reply({ error: "POST kerak" }, 405);
  try {
    if (!(await allowed(request))) return reply({ error: "Ruxsat yo‘q" }, 401);
    const body = (await request.json().catch(() => ({}))) as { mode?: string; branch?: string };
    const withMenu = body.mode === "menu";
    const branches = body.branch
      ? [String(body.branch)]
      : (await sql<{ branch_id: string }[]>`
          select branch_id from public.clopos_branches where enabled order by branch_id`).map((row) => row.branch_id);
    let results: Awaited<ReturnType<typeof syncBranch>>[] = [];
    if (withMenu) {
      // Navbat bilan: bir vaqtda to‘rtta to‘liq menyu Clopos’ni ham, funksiyani ham qiynaydi.
      for (const branch of branches) results.push(await syncBranch(branch, true));
    } else {
      // Qoldiq yengil so‘rov: bitta filial sekinlashsa, qolganlari kutib qolmaydi.
      results = await Promise.all(branches.map((branch) => syncBranch(branch, false)));
    }
    return reply({ ok: results.every((row) => row.ok), results });
  } catch (error) {
    if (error instanceof Problem) return reply({ ok: false, error: error.message }, 400);
    console.error(error);
    return reply({ ok: false, error: "Kutilmagan xato" }, 500);
  }
});
