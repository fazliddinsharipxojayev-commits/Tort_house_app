"use client";

import { type FormEvent, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { loginToEmail, useSession } from "@/components/session";
import { errorText } from "@/lib/admin";
import { asset } from "@/lib/asset";
import { db } from "@/lib/supabase";

export default function LoginPage() {
  const router = useRouter();
  const { status } = useSession();
  const [message, setMessage] = useState("");
  const [busy, setBusy] = useState(false);

  // Kirgandan keyingi har qanday holatni (ruxsat yo‘q, aloqa yo‘q) panelning o‘zi ko‘rsatadi.
  useEffect(() => {
    if (status === "ready" || status === "denied" || status === "offline") {
      router.replace("/dashboard/");
    }
  }, [status, router]);

  async function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const form = new FormData(event.currentTarget);
    setMessage("");
    setBusy(true);
    try {
      const { error } = await db().auth.signInWithPassword({
        email: loginToEmail(String(form.get("login") ?? "")),
        password: String(form.get("password") ?? ""),
      });
      if (error) setMessage(errorText(error));
    } catch (error) {
      setMessage(errorText(error));
    } finally {
      setBusy(false);
    }
  }

  return (
    <main className="login-page">
      <form className="login-card" onSubmit={submit}>
        {/* eslint-disable-next-line @next/next/no-img-element */}
        <img src={asset("/assets/images/logo_icon_burgundy.png")} alt="" width={64} height={64} />
        <h1>Tort House</h1>
        <p>Buyurtmalar va mahsulotlar boshqaruvi</p>
        <label className="field">
          <span>Login</span>
          <input name="login" autoComplete="username" autoCapitalize="none" spellCheck={false} required autoFocus />
        </label>
        <label className="field">
          <span>Parol</span>
          <input name="password" type="password" autoComplete="current-password" required />
        </label>
        {message && <div className="alert" role="alert">{message}</div>}
        <button className="button primary" type="submit" disabled={busy || status === "loading"}>
          {busy ? "Kirilmoqda…" : "Kirish"}
        </button>
      </form>
    </main>
  );
}
