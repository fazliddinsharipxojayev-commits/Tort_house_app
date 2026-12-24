"use client";

import { type FormEvent, useCallback, useState } from "react";
import { errorText, run } from "@/lib/admin";
import { db } from "@/lib/supabase";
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
  const [fee, setFee] = useState(text("delivery_fee", "15000"));
  const [radius, setRadius] = useState(text("delivery_radius_km", "0"));
  const [bonus, setBonus] = useState(text("bonus_percent", "3"));
  const [telegram, setTelegram] = useState(text("telegram_username"));
  const [complaints, setComplaints] = useState(text("complaints_username"));
  const [instagram, setInstagram] = useState(text("instagram_username"));
  const [note, setNote] = useState(text("custom_cake_note"));
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");

  function check(): string {
    if (!/^\d{1,7}$/.test(fee.replace(/\s/g, ""))) return "Yetkazish haqini so‘mda yozing. Bepul bo‘lsa 0.";
    if (!/^\d{1,3}$/.test(radius.trim())) return "Yetkazish masofasini kilometrda butun son bilan yozing. Cheksiz bo‘lsa 0.";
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
        delivery_fee: Number(fee.replace(/\s/g, "")),
        delivery_radius_km: Number(radius),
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
        <Field label="Yetkazib berish narxi, so‘m" hint="Joylar ro‘yxati yo‘q filiallar uchun. Joyiga qarab narx «Filiallar» bo‘limida yoziladi.">
          <input inputMode="numeric" value={fee} onChange={(event) => setFee(event.target.value)} />
        </Field>
        <Field label="Eng uzoq masofa, km" hint="Filialdan to‘g‘ri chiziq bo‘yicha. 0 bo‘lsa cheklanmaydi. Joylar ro‘yxati bor filialga ta’sir qilmaydi.">
          <input inputMode="numeric" value={radius} onChange={(event) => setRadius(event.target.value)} />
        </Field>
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
