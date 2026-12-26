"use client";

import { type FormEvent, useCallback, useState } from "react";
import { type Category, errorText, run } from "@/lib/admin";
import { db } from "@/lib/db";
import { Field, Heading, Ready, SwitchRow, useLoaded, useToast } from "@/components/ui";

type Settings = Record<string, unknown>;

export function SettingsSection() {
  const state = useLoaded<Settings>(
    useCallback(async () => {
      const rows = (await run(db().from("settings").select("key, value"))) as { key: string; value: unknown }[];
      return Object.fromEntries(rows.map((row) => [row.key, row.value]));
    }, []),
  );
  return (
    <>
      <Heading title="Sozlamalar" />
      <Ready state={state}>
        {(settings) => (
          <div className="settings">
            <ShopForm settings={settings} />
            <LocationSettingsForm settings={settings} />
            <CakeOrderSettingsForm settings={settings} />
            <PasswordForm />
          </div>
        )}
      </Ready>
    </>
  );
}

/** «@nom» yoki «https://t.me/nom» → «nom». */
function username(value: string) {
  return value
    .trim()
    .replace(/^(https?:\/\/)?(www\.)?(t\.me|telegram\.me|instagram\.com)\//i, "")
    .replace(/^@/, "")
    .replace(/[/?].*$/, "");
}

function ShopForm({ settings }: { settings: Settings }) {
  const toast = useToast();
  const text = (key: string, fallback = "") => String(settings[key] ?? fallback);
  const [enabled, setEnabled] = useState(String(settings.orders_enabled ?? true) !== "false");
  const [bonus, setBonus] = useState(text("bonus_percent", "3"));
  const [telegram, setTelegram] = useState(text("telegram_username"));
  const [complaints, setComplaints] = useState(text("complaints_username"));
  const [instagram, setInstagram] = useState(text("instagram_username"));
  const [note, setNote] = useState(text("custom_cake_note"));
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");

  function check(): string {
    if (!/^\d{1,2}$/.test(bonus.trim())) return "Bonus foizi 0 dan 99 gacha bo‘lsin.";
    if (!/^[A-Za-z][A-Za-z0-9_]{3,31}$/.test(username(telegram))) {
      return "Telegram foydalanuvchi nomini yozing, masalan tort_house_chartak. Maxsus tort buyurtmalari shu yerga boradi.";
    }
    return "";
  }

  async function save(event: FormEvent) {
    event.preventDefault();
    const problem = check();
    setError(problem);
    if (problem) return;
    setBusy(true);
    try {
      const values: Settings = {
        orders_enabled: enabled,
        bonus_percent: Number(bonus),
        telegram_username: username(telegram),
        complaints_username: username(complaints),
        instagram_username: username(instagram),
        custom_cake_note: note.trim(),
      };
      await run(
        db()
          .from("settings")
          .upsert(Object.entries(values).map(([key, value]) => ({ key, value })), { onConflict: "key" })
          .select("key"),
      );
      setTelegram(username(telegram));
      setComplaints(username(complaints));
      setInstagram(username(instagram));
      toast("Sozlamalar saqlandi");
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      setBusy(false);
    }
  }

  return (
    <form className="panel" onSubmit={save}>
      <div className="form-grid">
        <SwitchRow
          label="Ilovadan buyurtma qabul qilinsin"
          hint="Bayram yoki uzilish paytida o‘chirib qo‘ying: mijozlar menyuni ko‘radi, lekin buyurtma bera olmaydi."
          checked={enabled}
          onChange={setEnabled}
        />
        <Field label="Maxsus tort uchun Telegram" hint="Mijozning maxsus buyurtmasi shu hisobga yoziladi.">
          <input value={telegram} onChange={(event) => setTelegram(event.target.value)} autoCapitalize="none" spellCheck={false} />
        </Field>
        <Field label="Shikoyat va takliflar Telegrami">
          <input value={complaints} onChange={(event) => setComplaints(event.target.value)} autoCapitalize="none" spellCheck={false} />
        </Field>
        <Field label="Instagram">
          <input value={instagram} onChange={(event) => setInstagram(event.target.value)} autoCapitalize="none" spellCheck={false} />
        </Field>
        <Field label="Bonus foizi" hint="Ilovadagi bonus kartasida ko‘rinadi.">
          <input inputMode="numeric" value={bonus} onChange={(event) => setBonus(event.target.value)} />
        </Field>
        <Field label="Maxsus tort sahifasidagi eslatma" full>
          <textarea rows={2} value={note} onChange={(event) => setNote(event.target.value)} maxLength={200} />
        </Field>
      </div>
      {error && <div className="alert" role="alert">{error}</div>}
      <div className="dialog-actions">
        <span className="spacer" />
        <button type="submit" className="button primary" disabled={busy}>{busy ? "Saqlanmoqda…" : "Saqlash"}</button>
      </div>
    </form>
  );
}

type DeliveryLocationDraft = { id: string; name: string; fee: string };

function readDeliveryLocations(value: unknown): DeliveryLocationDraft[] {
  if (!Array.isArray(value)) return [];
  return value.flatMap((item, index) => {
    if (!item || typeof item !== "object") return [];
    const row = item as Record<string, unknown>;
    if (typeof row.name !== "string") return [];
    return [{
      id: typeof row.id === "string" && row.id ? row.id : `delivery-${index}`,
      name: row.name,
      fee: String(row.fee ?? 0),
    }];
  });
}

function newLocationId() {
  return `delivery-${Date.now()}-${Math.random().toString(36).slice(2, 8)}`;
}

function LocationSettingsForm({ settings }: { settings: Settings }) {
  const toast = useToast();
  const [fee, setFee] = useState(String(settings.delivery_fee ?? 15000));
  const [radius, setRadius] = useState(String(settings.delivery_radius_km ?? 0));
  const [locations, setLocations] = useState(() => readDeliveryLocations(settings.delivery_locations));
  const [editorOpen, setEditorOpen] = useState(locations.length > 0);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");

  async function save(event: FormEvent) {
    event.preventDefault();
    const cleanFee = fee.replace(/\s/g, "");
    if (!/^\d{1,7}$/.test(cleanFee)) return setError("Yetkazib berish haqini so‘mda yozing. Bepul bo‘lsa 0.");
    if (!/^\d{1,3}$/.test(radius.trim())) return setError("Eng uzoq masofani kilometrda butun son bilan yozing. Cheksiz bo‘lsa 0.");
    const names = new Set<string>();
    for (const location of locations) {
      const name = location.name.trim();
      const digits = location.fee.replace(/[\s.,]/g, "");
      if (!name || name.length > 60) return setError("Har bir joy nomini 1–60 belgi bilan yozing.");
      if (!/^\d{1,7}$/.test(digits)) return setError(`«${name}» uchun narxni raqam bilan yozing.`);
      const key = name.toLocaleLowerCase();
      if (names.has(key)) return setError(`«${name}» ro‘yxatda ikki marta bor.`);
      names.add(key);
    }
    if (locations.length > 300) return setError("300 tagacha joy kiritish mumkin.");
    setError("");
    setBusy(true);
    try {
      const values = [
        { key: "delivery_fee", value: Number(cleanFee) },
        { key: "delivery_radius_km", value: Number(radius) },
        {
          key: "delivery_locations",
          value: locations.map((location) => ({
            id: location.id,
            name: location.name.trim(),
            fee: Number(location.fee.replace(/[\s.,]/g, "")),
          })),
        },
      ];
      await run(db().from("settings").upsert(values, { onConflict: "key" }).select("key"));
      toast("Joylashuv sozlamalari saqlandi");
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      setBusy(false);
    }
  }

  return (
    <form className="panel" onSubmit={save}>
      <h2>Joylashuv sozlamalari</h2>
      <div className="form-grid">
        <Field label="Yetkazib berish narxi, so‘m" hint="Joylar ro‘yxati yo‘q filiallar uchun. Filialdagi alohida narxlar saqlanib qoladi.">
          <input inputMode="numeric" value={fee} onChange={(event) => setFee(event.target.value)} />
        </Field>
        <Field label="Eng uzoq masofa, km" hint="Filialdan to‘g‘ri chiziq bo‘yicha. 0 bo‘lsa cheklanmaydi; joylar ro‘yxati tanlangan filialga ta’sir qilmaydi.">
          <input inputMode="numeric" value={radius} onChange={(event) => setRadius(event.target.value)} />
        </Field>
      </div>
      <div className="location-editor">
        <button type="button" className="button" aria-expanded={editorOpen} onClick={() => setEditorOpen((open) => !open)}>
          {editorOpen ? "Joylashuvlar ro‘yxatini yopish" : "Joylashuvlar bo‘limi ochish"}
        </button>
        {editorOpen && (
          <div className="location-list">
            <p className="muted">Mijoz ilovada manzil nomini tanlaydi va shu joy uchun narxni ko‘radi.</p>
            {locations.map((location) => (
              <div className="location-row" key={location.id}>
                <Field label="Joy nomi">
                  <input value={location.name} maxLength={60} onChange={(event) => setLocations((rows) => rows.map((row) => row.id === location.id ? { ...row, name: event.target.value } : row))} />
                </Field>
                <Field label="Kuryer narxi, so‘m">
                  <input inputMode="numeric" value={location.fee} onChange={(event) => setLocations((rows) => rows.map((row) => row.id === location.id ? { ...row, fee: event.target.value } : row))} />
                </Field>
                <button type="button" className="button quiet" onClick={() => setLocations((rows) => rows.filter((row) => row.id !== location.id))}>O‘chirish</button>
              </div>
            ))}
            <button type="button" className="button" onClick={() => setLocations((rows) => [...rows, { id: newLocationId(), name: "", fee: "" }])}>
              + Joy qo‘shish
            </button>
          </div>
        )}
      </div>
      {error && <div className="alert" role="alert">{error}</div>}
      <div className="dialog-actions">
        <span className="spacer" />
        <button type="submit" className="button primary" disabled={busy}>{busy ? "Saqlanmoqda…" : "Saqlash"}</button>
      </div>
    </form>
  );
}

function CakeOrderSettingsForm({ settings }: { settings: Settings }) {
  const toast = useToast();
  const categoriesState = useLoaded<Category[]>(useCallback(async () => {
    const rows = await run(db().from("categories").select("*").order("sort_order").order("name"));
    return (rows as Category[]).filter((category) => category.active && !category.id.startsWith("clopos-category-"));
  }, []));
  const [enabled, setEnabled] = useState(settings.cake_orders_enabled !== false);
  const [selected, setSelected] = useState<string[]>(() => Array.isArray(settings.cake_order_category_ids)
    ? settings.cake_order_category_ids.filter((id): id is string => typeof id === "string")
    : []);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");

  function toggle(id: string) {
    setSelected((current) => current.includes(id) ? current.filter((value) => value !== id) : [...current, id]);
  }

  async function save() {
    setError("");
    setBusy(true);
    try {
      await run(db().from("settings").upsert([
        { key: "cake_orders_enabled", value: enabled },
        { key: "cake_order_category_ids", value: selected },
      ], { onConflict: "key" }).select("key"));
      toast("Tort buyurtmasi sozlamalari uzatildi");
    } catch (failure) {
      setError(errorText(failure));
    } finally {
      setBusy(false);
    }
  }

  return (
    <section className="panel">
      <h2>Tort buyurtmasi</h2>
      <SwitchRow
        label="Ilovada tort buyurtma qilish ishlasin"
        hint="O‘chirilganda sahifa vaqtincha ishlamayotgani haqidagi xabarni ko‘rsatadi va Telegram buyurtmasini to‘sadi."
        checked={enabled}
        onChange={setEnabled}
      />
      <h3 className="settings-subtitle">Tort buyurtmada ko‘rinadigan kategoriyalar</h3>
      <p className="muted">Telefon ilovasidagi tort buyurtma sahifasida ko‘rinadigan kategoriyalarni belgilang.</p>
      <Ready state={categoriesState}>
        {(categories) => (
          <div className="settings-category-grid">
            {categories.map((category) => (
              <button
                type="button"
                key={category.id}
                className={selected.includes(category.id) ? "settings-category selected" : "settings-category"}
                aria-pressed={selected.includes(category.id)}
                onClick={() => toggle(category.id)}
              >
                {category.name}
              </button>
            ))}
          </div>
        )}
      </Ready>
      {error && <div className="alert" role="alert">{error}</div>}
      <div className="dialog-actions">
        <span className="spacer" />
        <button type="button" className="button primary" disabled={busy} onClick={() => void save()}>
          {busy ? "Uzatilyapti…" : "O‘zgarishlarni uzatish"}
        </button>
      </div>
    </section>
  );
}

function PasswordForm() {
  const toast = useToast();
  const [first, setFirst] = useState("");
  const [second, setSecond] = useState("");
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");

  async function save(event: FormEvent) {
    event.preventDefault();
    if (first.length < 10) return setError("Parol kamida 10 ta belgidan iborat bo‘lsin.");
    if (first !== second) return setError("Ikki parol bir xil emas.");
    setError("");
    setBusy(true);
    try {
      const { error: problem } = await db().auth.updateUser({ password: first });
      if (problem) throw problem;
      setFirst("");
      setSecond("");
      toast("Parol almashtirildi");
    } catch (failure) {
      const message = String((failure as { message?: string })?.message ?? "");
      setError(
        /different from the old/i.test(message)
          ? "Yangi parol eskisidan farq qilsin."
          : /weak|should be|at least/i.test(message)
            ? "Parol juda oson. Harf va raqamlarni aralashtirib, uzunroq yozing."
            : errorText(failure),
      );
    } finally {
      setBusy(false);
    }
  }

  return (
    <form className="panel" onSubmit={save}>
      <h2>Parolni almashtirish</h2>
      <div className="form-grid">
        <Field label="Yangi parol" hint="Kamida 10 ta belgi.">
          <input type="password" autoComplete="new-password" value={first} onChange={(event) => setFirst(event.target.value)} required />
        </Field>
        <Field label="Yana bir marta">
          <input type="password" autoComplete="new-password" value={second} onChange={(event) => setSecond(event.target.value)} required />
        </Field>
      </div>
      {error && <div className="alert" role="alert">{error}</div>}
      <div className="dialog-actions">
        <span className="spacer" />
        <button type="submit" className="button" disabled={busy}>{busy ? "Saqlanmoqda…" : "Parolni almashtirish"}</button>
      </div>
    </form>
  );
}
