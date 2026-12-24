"use client";

import { useRouter } from "next/navigation";
import { useEffect, useState, useSyncExternalStore } from "react";
import { type NewOrder, agoText, errorText, money, run, wantedText } from "@/lib/admin";
import { audioReady, onAudioChange, startRing, unlockAudio } from "@/lib/alarm";
import { db } from "@/lib/supabase";
import { useSession } from "@/components/session";
import { Dialog, Icon, useToast } from "@/components/ui";

/** Har qaysi bo‘lim ustidan chiqadi: yangi buyurtma qabul qilinmaguncha yopilmaydi. */
export function OrderAlarm() {
  const { ringing } = useSession();
  return (
    <>
      <SignalCheck />
      {ringing.length > 0 && <AlarmDialog orders={ringing} />}
    </>
  );
}

function AlarmDialog({ orders }: { orders: NewOrder[] }) {
  const router = useRouter();
  const toast = useToast();
  const { snooze, refreshNew } = useSession();
  const [saving, setSaving] = useState("");

  async function accept(order: NewOrder) {
    if (saving) return;
    setSaving(order.id);
    try {
      const changed = await run(
        db().from("orders").update({ status: "accepted" }).eq("id", order.id).eq("status", "new").select("id"),
      );
      toast(changed.length ? `${order.number}: qabul qilindi` : `${order.number} boshqa joyda qabul qilingan.`);
      refreshNew();
    } catch (error) {
      toast(errorText(error), true);
    } finally {
      setSaving("");
    }
  }

  return (
    <Dialog title={orders.length === 1 ? "Yangi buyurtma keldi" : `${orders.length} ta yangi buyurtma`} onClose={snooze} alarm>
      <SoundBlocked />
      <ul className="alarm-list">
        {orders.map((order) => (
          <li key={order.id}>
            <div>
              <b>{order.number}</b>
              <span>
                {order.customer_name}, {money(order.total)}
              </span>
              <span>
                {[
                  order.branches && `${order.branches.name} filiali`,
                  order.method === "delivery" ? "yetkazib berish" : "olib ketadi",
                  wantedText(order).toLowerCase(),
                ]
                  .filter(Boolean)
                  .join(", ")}
              </span>
              <span className="muted">{agoText(order.created_at)} tushdi</span>
            </div>
            <button type="button" className="button primary" disabled={saving !== ""} onClick={() => void accept(order)}>
              {saving === order.id ? "Saqlanmoqda…" : "Qabul qilish"}
            </button>
          </li>
        ))}
      </ul>
      <div className="dialog-actions">
        <button
          type="button"
          className="button"
          onClick={() => {
            snooze();
            router.push("/orders/");
          }}
        >
          Batafsil ko‘rish
        </button>
        <span className="muted">Qabul qilinmasa, 2 daqiqadan keyin yana chaladi.</span>
      </div>
    </Dialog>
  );
}

function SoundBlocked() {
  const { sound } = useSession();
  const ready = useSyncExternalStore(onAudioChange, audioReady, () => true);
  if (!sound || ready) return null;
  return (
    <button type="button" className="signal-strip" onClick={unlockAudio}>
      <Icon name="bellOff" size={18} />
      Brauzer signalni to‘sib turibdi. Yoqish uchun shu yerni bosing.
    </button>
  );
}

/** Tovush yoki xabar brauzerda yopiq bo‘lsa, buyurtma kelmasidan oldin aytadi. */
function SignalCheck() {
  const { sound, offline } = useSession();
  const ready = useSyncExternalStore(onAudioChange, audioReady, () => true);
  const [permission, setPermission] = useState("granted");

  useEffect(() => {
    const timer = setTimeout(() => {
      if ("Notification" in window) setPermission(Notification.permission);
    }, 0);
    return () => clearTimeout(timer);
  }, []);

  if (offline) {
    return (
      <p className="signal-strip" role="alert">
        Internet uzilgan. Yangi buyurtmalar hozir kelmayapti, ulanishni tekshiring.
      </p>
    );
  }
  if (sound && !ready) {
    return <SoundBlocked />;
  }
  if (permission === "default") {
    return (
      <button
        type="button"
        className="signal-strip calm"
        onClick={() => void Notification.requestPermission().then(setPermission)}
      >
        <Icon name="bell" size={18} />
        Boshqa oynada ishlayotganingizda ham xabar chiqsin: bosing va «Ruxsat berish»ni tanlang.
      </button>
    );
  }
  return null;
}

/** Signal qanchalik baland ekanini tekshirish uchun bir marta chaladi. */
export function testSignal() {
  unlockAudio();
  startRing(false);
}
