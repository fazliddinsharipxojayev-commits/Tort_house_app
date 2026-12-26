import { asset } from "@/lib/asset";
import { db } from "@/lib/db";

/** Yetkazib beriladigan joy (mahalla, qishloq) va uning narxi. */
export type DeliveryZone = { id: string; name: string; fee: number };

export type Branch = {
  id: string;
  name: string;
  address: string;
  phone: string;
  map_url: string;
  latitude: number | null;
  longitude: number | null;
  opens_at: string;
  closes_at: string;
  delivery_enabled: boolean;
  delivery_zones: DeliveryZone[];
  active: boolean;
  sort_order: number;
};

export type Category = {
  id: string;
  name: string;
  image_key: string;
  lead_days: number;
  active: boolean;
  sort_order: number;
};

export type Availability = {
  product_id: string;
  branch_id: string;
  in_stock: boolean;
  price_override: number | null;
  /** Clopos’dagi qoldiq. null: sanalmaydi yoki filial ulanmagan. */
  quantity: number | null;
};

export type CloposBranch = {
  branch_id: string;
  brand: string;
  client_id: string;
  venue_id: number;
  integrator_id: string;
  open_api_client_id: string;
  open_api_installation_id: string;
  enabled: boolean;
  stock_at: string | null;
  menu_at: string | null;
  last_error: string;
  error_at: string | null;
  /** Oxirgi yangilanishda sanab berilgan mahsulotlar soni. 0: Clopos’da qoldiq kiritilmagan. */
  stock_count: number | null;
};

export type CloposCategory = {
  id: number;
  name: string;
  app_category_id: string | null;
  counted: boolean;
  auto_import: boolean;
};

export type CloposItem = {
  id: number;
  name: string;
  category_id: number | null;
  price: number;
  image_url: string;
  active: boolean;
  clopos_stock: { branch_id: string; price: number; active: boolean; quantity: number | null }[];
};

export type Product = {
  id: string;
  category_id: string;
  name: string;
  price: number;
  image_url: string;
  description: string;
  tag: string | null;
  ingredients: string;
  allergens: string;
  active: boolean;
  sort_order: number;
  clopos_id: number | null;
  clopos_price: boolean;
  product_branch_availability: Availability[];
};

export type Banner = {
  id: string;
  image_url: string;
  title: string;
  focus_y: number;
  active: boolean;
  sort_order: number;
};

export type PromoStyle = "burgundy" | "gold" | "sand";

export type Promo = {
  id: string;
  title: string;
  subtitle: string;
  code: string | null;
  style: PromoStyle;
  cta_label: string;
  cta_action: string;
  discount_percent: number;
  first_order_only: boolean;
  starts_at: string | null;
  ends_at: string | null;
  active: boolean;
  sort_order: number;
};

export type OrderStatus =
  | "new"
  | "accepted"
  | "preparing"
  | "ready"
  | "courier_on_the_way"
  | "delivered"
  | "cancelled";

export type OrderItem = {
  id: string;
  product_name: string;
  quantity: number;
  unit_price: number;
};

export type Order = {
  id: string;
  number: string;
  method: "delivery" | "pickup";
  branch_id: string;
  customer_name: string;
  customer_phone: string | null;
  address: string | null;
  delivery_zone: string;
  latitude: number | null;
  longitude: number | null;
  courier_note: string;
  comment: string;
  payment: string;
  wanted_date: string | null;
  wanted_time: string | null;
  items_total: number;
  delivery_fee: number;
  discount: number;
  promo_code: string | null;
  total: number;
  status: OrderStatus;
  /** Bir marta bo‘lsa ham tayyor bo‘lgan: endi faqat parol bilan bekor qilinadi. */
  was_ready: boolean;
  created_at: string;
  order_items: OrderItem[];
};

export type NewOrder = Pick<
  Order,
  "id" | "number" | "method" | "customer_name" | "total" | "created_at" | "wanted_date" | "wanted_time"
> & { branches: { name: string } | null };

export const orderSelect = "*, order_items(id, product_name, quantity, unit_price)";

export const statusLabels: Record<OrderStatus, string> = {
  new: "Yangi",
  accepted: "Qabul qilindi",
  preparing: "Tayyorlanmoqda",
  ready: "Tayyor, mijoz kutilmoqda",
  courier_on_the_way: "Kuryer yo‘lda",
  delivered: "Topshirildi",
  cancelled: "Bekor qilindi",
};

export const activeStatuses: OrderStatus[] = [
  "accepted",
  "preparing",
  "ready",
  "courier_on_the_way",
];

/** Yetkazib berish va olib ketish bosqichlari har xil. */
export function orderSteps(method: Order["method"]): OrderStatus[] {
  return method === "delivery"
    ? ["new", "accepted", "preparing", "courier_on_the_way", "delivered"]
    : ["new", "accepted", "preparing", "ready", "delivered"];
}

export function nextStep(
  order: Pick<Order, "method" | "status">,
): { status: OrderStatus; label: string } | null {
  switch (order.status) {
    case "new":
      return { status: "accepted", label: "Qabul qilish" };
    case "accepted":
      return { status: "preparing", label: "Tayyorlashni boshlash" };
    case "preparing":
      return order.method === "delivery"
        ? { status: "courier_on_the_way", label: "Kuryerga berildi" }
        : { status: "ready", label: "Tayyor bo‘ldi" };
    case "ready":
    case "courier_on_the_way":
      return { status: "delivered", label: "Topshirildi" };
    default:
      return null;
  }
}

// ----------------------------------------------------------------- ko‘rinish

export function money(value: number) {
  const digits = String(Math.abs(Math.round(value))).replace(/\B(?=(\d{3})+$)/g, "\u00a0");
  return `${value < 0 ? "−" : ""}${digits}\u00a0so‘m`;
}

export function phoneText(value: string | null) {
  const digits = (value ?? "").replace(/\D/g, "");
  const match = /^998(\d{2})(\d{3})(\d{2})(\d{2})$/.exec(digits);
  return match ? `+998 ${match.slice(1).join(" ")}` : (value ?? "");
}

/** Bo‘sh yoki to‘liq raqam: +998901234567. Xato bo‘lsa `null`. */
export function normalizePhone(value: string): string | null {
  let digits = value.replace(/\D/g, "");
  if (!digits) return "";
  if (digits.length === 9) digits = `998${digits}`;
  return /^998\d{9}$/.test(digits) ? `+${digits}` : null;
}

const months = [
  "yanvar", "fevral", "mart", "aprel", "may", "iyun",
  "iyul", "avgust", "sentabr", "oktabr", "noyabr", "dekabr",
];

const DAY = 86_400_000;

/** Do‘kon vaqti har doim Toshkentniki (UTC+5), kompyuter soati qanday bo‘lmasin. */
function tashkent(value: string | number) {
  return new Date(new Date(value).getTime() + 5 * 3_600_000);
}

export function tashkentDay(value: string | number = Date.now()) {
  return tashkent(value).toISOString().slice(0, 10);
}

/** Toshkentda shu kun boshlangan payt (UTC ko‘rinishida). */
export function dayStart(daysAgo = 0) {
  return new Date(
    Date.parse(`${tashkentDay()}T00:00:00+05:00`) - daysAgo * DAY,
  ).toISOString();
}

export function dayText(isoDay: string) {
  const today = tashkentDay();
  const difference = Math.round((Date.parse(isoDay) - Date.parse(today)) / DAY);
  if (difference === 0) return "Bugun";
  if (difference === 1) return "Ertaga";
  if (difference === -1) return "Kecha";
  const [, month, day] = isoDay.split("-").map(Number);
  return `${day}-${months[month - 1]}`;
}

export function momentText(value: string) {
  const iso = tashkent(value).toISOString();
  return `${dayText(iso.slice(0, 10))}, ${iso.slice(11, 16)}`;
}

/** «hozirgina», «4 daqiqa oldin», «2 soat oldin», keyin sana. */
export function agoText(value: string) {
  const minutes = Math.floor((Date.now() - Date.parse(value)) / 60_000);
  if (minutes < 1) return "hozirgina";
  if (minutes < 60) return `${minutes} daqiqa oldin`;
  if (minutes < 24 * 60) return `${Math.floor(minutes / 60)} soat oldin`;
  return momentText(value);
}

export function wantedText(order: Pick<Order, "wanted_date" | "wanted_time">) {
  if (!order.wanted_date) return "Imkon qadar tez";
  const day = dayText(order.wanted_date);
  return order.wanted_time
    ? `${day}, soat ${order.wanted_time.slice(0, 5)}`
    : `${day}, imkon qadar tez`;
}

export function mapLink(latitude: number, longitude: number) {
  return `https://www.google.com/maps/search/?api=1&query=${latitude},${longitude}`;
}

/** Ilova ichidagi rasm nomi yoki yuklangan rasm manzili. */
export function imageSrc(source: string | null | undefined) {
  const value = (source ?? "").trim();
  if (!value) return "";
  if (/^(https?:|blob:)/.test(value)) return value;
  if (value.startsWith("assets/")) return asset(`/${value}`);
  return asset(`/assets/images/${value.includes(".") ? value : `${value}.jpg`}`);
}

// ---------------------------------------------------------------------- baza

type DbError = { code?: string; message?: string; status?: number } | null | undefined;

export function errorText(error: DbError | unknown) {
  const { code = "", message = "" } = (error ?? {}) as { code?: string; message?: string };
  if (code === "BAD_IMAGE") return "Rasmni o‘qib bo‘lmadi. JPG yoki PNG rasm tanlang.";
  if (code === "SMALL_IMAGE") return "Banner rasmi kamida 1024 piksel kenglikda bo‘lsin, aks holda xira chiqadi.";
  if (code === "23503") {
    return "Bu yozuv buyurtmalarda yoki mahsulotlarda ishlatilgan, o‘chirib bo‘lmaydi. O‘chirish o‘rniga «Ilovada ko‘rinsin» belgisini olib tashlang.";
  }
  if (code === "23505") return "Bunday yozuv allaqachon bor.";
  if (message === "BAD_PIN") return "Parol noto‘g‘ri.";
  if (message === "CANCEL_PIN") return "Tayyor bo‘lgan buyurtma parol bilan bekor qilinadi. Sahifani yangilab, qayta urinib ko‘ring.";
  if (code === "42501" || message.includes("row-level security")) {
    return "Bu amalga ruxsat yo‘q. Chiqib, admin hisobi bilan qayta kiring.";
  }
  if (code === "PGRST301" || code === "PGRST303" || /jwt/i.test(message)) {
    return "Kirish muddati tugagan. Sahifani yangilab, qayta kiring.";
  }
  if (/invalid login credentials/i.test(message)) return "Login yoki parol noto‘g‘ri.";
  if (/rate limit|too many/i.test(message)) return "Juda ko‘p urinish. Bir daqiqadan keyin qayta urinib ko‘ring.";
  if (/fetch|network|load failed/i.test(message)) return "Internetga ulanib bo‘lmadi. Aloqani tekshirib, qayta urinib ko‘ring.";
  if (/exceeded the maximum allowed size|too large/i.test(message)) return "Rasm hajmi juda katta.";
  return message ? `Xato: ${message}` : "Noma’lum xato. Qayta urinib ko‘ring.";
}

/** Supabase javobidagi xatoni oddiy `throw`ga aylantiradi. */
export async function run<T>(
  request: PromiseLike<{ data: T; error: DbError }>,
): Promise<NonNullable<T>> {
  const { data, error } = await request;
  if (error) throw error;
  return data as NonNullable<T>;
}

/** `Qulupnayli tort` → `qulupnayli-tort-k3f9`: egasi ID o‘ylab topmaydi. */
export function makeId(name: string) {
  const slug = name
    .toLowerCase()
    .replace(/[‘’ʻʼ`'"“”«»]/g, "")
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 32);
  const suffix = Math.random().toString(36).slice(2, 6).padEnd(4, "0");
  return slug ? `${slug}-${suffix}` : `id-${suffix}`;
}

/** Filialning menyusi, narxi va qoldig‘ini hozir oladi. Xato bo‘lsa matnini qaytaradi. */
export async function syncClopos(branch: string): Promise<string> {
  const { data, error } = await db().functions.invoke("clopos-sync", {
    body: { mode: "menu", branch },
  });
  if (error) {
    const response = (error as { context?: unknown }).context;
    if (response instanceof Response) {
      if (response.status === 401) return "Kirish muddati tugagan. Sahifani yangilab, qayta kiring.";
      const body = (await response.json().catch(() => null)) as { error?: string } | null;
      return body?.error || "Yangilash ishlamadi. Birozdan keyin qayta urinib ko‘ring.";
    }
    return "Internetga ulanib bo‘lmadi. Aloqani tekshirib, qayta urinib ko‘ring.";
  }
  const failed = (data as { results?: { ok: boolean; error?: string }[] } | null)?.results?.find((row) => !row.ok);
  return failed ? (failed.error ?? "Yangilash ishlamadi.") : "";
}

export type SortableTable = "branches" | "categories" | "products" | "banners" | "promos";

/** Ro‘yxatdagi joyini almashtiradi va faqat o‘zgargan qatorlarni saqlaydi. */
export async function saveOrder(
  table: SortableTable,
  rows: { id: string; sort_order: number }[],
) {
  await Promise.all(
    rows.flatMap((row, index) =>
      row.sort_order === index
        ? []
        : [run(db().from(table).update({ sort_order: index }).eq("id", row.id).select("id"))],
    ),
  );
}

export function moved<T>(rows: T[], from: number, to: number): T[] {
  if (to < 0 || to >= rows.length) return rows;
  const next = [...rows];
  const [item] = next.splice(from, 1);
  next.splice(to, 0, item);
  return next;
}

/** Telefondan olingan 5–10 MB rasm ilovani sekinlashtiradi: kichraytirib yuklaymiz. */
export async function uploadImage(
  bucket: "products" | "banners",
  file: File,
  { maxWidth, minWidth = 0 }: { maxWidth: number; minWidth?: number },
): Promise<string> {
  let bitmap: ImageBitmap;
  try {
    bitmap = await createImageBitmap(file, { imageOrientation: "from-image" });
  } catch {
    throw { message: "", code: "BAD_IMAGE" };
  }
  if (bitmap.width < minWidth) throw { code: "SMALL_IMAGE" };
  const scale = Math.min(1, maxWidth / bitmap.width);
  const canvas = document.createElement("canvas");
  canvas.width = Math.round(bitmap.width * scale);
  canvas.height = Math.round(bitmap.height * scale);
  const context = canvas.getContext("2d");
  if (!context) throw { code: "BAD_IMAGE" };
  // Shaffof PNG foni qora bo‘lib qolmasin.
  context.fillStyle = "#ffffff";
  context.fillRect(0, 0, canvas.width, canvas.height);
  context.drawImage(bitmap, 0, 0, canvas.width, canvas.height);
  bitmap.close();
  const blob = await new Promise<Blob | null>((resolve) =>
    canvas.toBlob(resolve, "image/jpeg", 0.86),
  );
  if (!blob) throw { code: "BAD_IMAGE" };
  const path = `${crypto.randomUUID()}.jpg`;
  await run(
    db().storage.from(bucket).upload(path, blob, {
      contentType: "image/jpeg",
      cacheControl: "31536000",
    }),
  );
  return db().storage.from(bucket).getPublicUrl(path).data.publicUrl;
}
