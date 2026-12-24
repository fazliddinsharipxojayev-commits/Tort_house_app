"use client";

import {
  type ReactNode,
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useRef,
  useState,
} from "react";
import { type NewOrder, errorText, money, run } from "@/lib/admin";
import { startRing, steadyInterval, stopRing, unlockAudio } from "@/lib/alarm";
import { db } from "@/lib/supabase";

/** Yangi buyurtma bor-yo‘qligi shuncha vaqtda bir tekshiriladi. */
/** Yangi buyurtma bazadan o‘zi yetib keladi. Bu esa jonli aloqa uzilib qolganda ehtiyot chorasi. */
const POLL_MS = 5_000;
/** Ro‘yxat o‘zgarmasa ham shuncha vaqtda bir yangilanadi. */
const REFRESH_MS = 30_000;
/** «Keyinroq» bosilsa, qabul qilinmagan buyurtma shuncha vaqtdan keyin yana chaladi. */
const SNOOZE_MS = 120_000;

type Status = "loading" | "guest" | "denied" | "ready" | "offline";

type Session = {
  status: Status;
  login: string;
  problem: string;
  retry: () => void;
  signOut: () => Promise<void>;
  /** Shu kompyuter qaysi filial buyurtmalarini kuzatadi (`""` = hammasi). */
  branch: string;
  setBranch: (id: string) => void;
  newOrders: number;
  /** Hozir signal chalayotgan buyurtmalar. Bo‘sh bo‘lsa, signal jim. */
  ringing: NewOrder[];
  /** Bazaga yetib bo‘lmayapti: yangi buyurtma kelsa ham ko‘rinmaydi. */
  offline: boolean;
  /** Signalni vaqtincha to‘xtatadi. Buyurtma qabul qilinmasa, qayta chaladi. */
  snooze: () => void;
  /** Har tekshiruvda o‘sadi: ochiq ro‘yxat o‘zini yangilaydi. */
  tick: number;
  refreshNew: () => void;
  sound: boolean;
  setSound: (on: boolean) => void;
};

const SessionContext = createContext<Session | null>(null);

export function useSession() {
  const session = useContext(SessionContext);
  if (!session) throw new Error("SessionProvider topilmadi");
  return session;
}

/** Bazadagi hisob manzili `admin@…`, foydalanuvchi esa faqat `admin` deb yozadi. */
export const LOGIN_DOMAIN = "torthouse.local";

export function loginToEmail(login: string) {
  const value = login.trim().toLowerCase();
  return value.includes("@") ? value : `${value}@${LOGIN_DOMAIN}`;
}

function emailToLogin(email: string) {
  return email.replace(`@${LOGIN_DOMAIN}`, "");
}

function stored(key: string) {
  try {
    return window.localStorage.getItem(key);
  } catch {
    return null;
  }
}

function store(key: string, value: string) {
  try {
    window.localStorage.setItem(key, value);
  } catch {
    // Maxfiy oynada saqlab bo‘lmasa, sozlama shu oyna yopilguncha amal qiladi.
  }
}

/** Windows burchagidagi xabar: bosilmaguncha o‘zi yo‘qolmaydi. */
function notify(orders: NewOrder[]) {
  if (!("Notification" in window) || Notification.permission !== "granted") return;
  for (const order of orders.slice(0, 3)) {
    try {
      const message = new Notification(`Yangi buyurtma: ${order.number}`, {
        body: `${order.customer_name}, ${money(order.total)}`,
        tag: order.id,
        requireInteraction: true,
      });
      message.onclick = () => {
        window.focus();
        message.close();
      };
    } catch {
      // Telefon brauzerida bunday xabar yo‘q, signal va oyna baribir chiqadi.
    }
  }
}

export function SessionProvider({ children }: { children: ReactNode }) {
  const [status, setStatus] = useState<Status>("loading");
  const [login, setLogin] = useState("");
  const [problem, setProblem] = useState("");
  const [attempt, setAttempt] = useState(0);
  const [branch, setBranchState] = useState("");
  const [sound, setSoundState] = useState(true);
  const [waiting, setWaiting] = useState<NewOrder[]>([]);
  const [quiet, setQuiet] = useState(false);
  const quietTimer = useRef<ReturnType<typeof setTimeout>>(undefined);
  const [tick, setTick] = useState(0);
  const known = useRef<Set<string> | null>(null);
  const failures = useRef(0);
  const asked = useRef(0);
  const applied = useRef(0);
  const refreshedAt = useRef(0);
  const [offline, setOffline] = useState(false);

  // Kirilgan hisobni va admin ro‘yxatini tekshirish
  useEffect(() => {
    let live = true;
    let checked = "";

    async function check(userId: string, email: string) {
      if (checked === userId) return;
      checked = userId;
      setLogin(emailToLogin(email));
      const { data, error } = await db()
        .from("admin_users")
        .select("user_id")
        .eq("user_id", userId)
        .maybeSingle();
      if (!live) return;
      if (error) {
        checked = "";
        setProblem(errorText(error));
        setStatus("offline");
      } else {
        setStatus(data ? "ready" : "denied");
      }
    }

    const { data } = db().auth.onAuthStateChange((_event, session) => {
      // Bu yerda bazaga to‘g‘ridan-to‘g‘ri murojaat qilib bo‘lmaydi (kutubxona
      // qulflanib qoladi), shuning uchun keyingi navbatga o‘tkazamiz.
      setTimeout(() => {
        if (!live) return;
        if (session) {
          void check(session.user.id, session.user.email ?? "");
        } else {
          checked = "";
          known.current = null;
          setWaiting([]);
          setStatus("guest");
        }
      }, 0);
    });
    return () => {
      live = false;
      data.subscription.unsubscribe();
    };
  }, [attempt]);

  useEffect(() => {
    // Statik sahifa bilan mos kelishi uchun saqlangan sozlama keyin o‘qiladi.
    const timer = setTimeout(() => {
      setBranchState(stored("th-branch") ?? "");
      const on = stored("th-sound") !== "off";
      setSoundState(on);
    }, 0);
    window.addEventListener("pointerdown", unlockAudio);
    window.addEventListener("keydown", unlockAudio);
    return () => {
      clearTimeout(timer);
      window.removeEventListener("pointerdown", unlockAudio);
      window.removeEventListener("keydown", unlockAudio);
    };
  }, []);

  const poll = useCallback(async (changed = false) => {
    const request = ++asked.current;
    let query = db()
      .from("orders")
      .select("id, number, method, customer_name, total, created_at, wanted_date, wanted_time, branches(name)")
      .eq("status", "new")
      .order("created_at")
      .limit(100);
    if (branch) query = query.eq("branch_id", branch);
    try {
      const rows = (await run(query)) as unknown as NewOrder[];
      // Kechikkan eski javob yangisining ustidan yozmasin.
      if (request < applied.current) return;
      applied.current = request;
      const fresh = known.current ? rows.filter((row) => !known.current!.has(row.id)) : [];
      const same = known.current?.size === rows.length && fresh.length === 0;
      known.current = new Set(rows.map((row) => row.id));
      failures.current = 0;
      setOffline(false);
      if (!same) setWaiting(rows);
      if (changed || !same || Date.now() - refreshedAt.current > REFRESH_MS) {
        refreshedAt.current = Date.now();
        setTick((value) => value + 1);
      }
      if (fresh.length > 0) {
        // Boshqa buyurtma uchun jim turgan bo‘lsa ham, yangisi darrov chaladi.
        clearTimeout(quietTimer.current);
        setQuiet(false);
        notify(fresh);
      }
    } catch {
      // Aloqa uzilgan bo‘lsa keyingi tekshiruvda qayta uriniladi.
      failures.current += 1;
      if (failures.current >= 3) setOffline(true);
    }
  }, [branch]);

  useEffect(() => {
    if (status !== "ready") return;
    known.current = null;
    const first = setTimeout(() => void poll(), 0);
    const stopTimer = steadyInterval(() => void poll(), POLL_MS);
    const onVisible = () => {
      if (!document.hidden) void poll(true);
    };
    // Bitta amalda bir necha xabar kelishi mumkin, ular bitta so‘rovga yig‘iladi.
    let soon: ReturnType<typeof setTimeout> | undefined;
    const pull = () => {
      clearTimeout(soon);
      soon = setTimeout(() => void poll(true), 120);
    };
    const live = db()
      .channel("panel-orders")
      .on("postgres_changes", { event: "*", schema: "public", table: "orders" }, pull)
      .subscribe((state) => {
        // Aloqa uzilib qayta ulansa, oradagi buyurtmalar ham olinadi.
        if (state === "SUBSCRIBED") pull();
      });
    document.addEventListener("visibilitychange", onVisible);
    return () => {
      clearTimeout(first);
      clearTimeout(soon);
      stopTimer();
      void db().removeChannel(live);
      document.removeEventListener("visibilitychange", onVisible);
    };
  }, [status, poll]);

  const newOrders = waiting.length;
  const alarm = status === "ready" && newOrders > 0 && !quiet;

  useEffect(() => {
    if (!alarm || !sound) return;
    unlockAudio();
    startRing();
    return stopRing;
  }, [alarm, sound]);

  // Boshqa oynada ishlayotganda ham ko‘zga tashlansin: sarlavha miltillaydi.
  useEffect(() => {
    if (newOrders === 0) {
      document.title = "Tort House boshqaruvi";
      return;
    }
    const text = `(${newOrders}) Yangi buyurtma`;
    document.title = `${text} | Tort House`;
    if (!alarm) return;
    let on = false;
    return steadyInterval(() => {
      on = !on;
      document.title = on ? "❗❗❗ BUYURTMA KELDI" : text;
    }, 1000);
  }, [newOrders, alarm]);

  const snooze = useCallback(() => {
    setQuiet(true);
    clearTimeout(quietTimer.current);
    quietTimer.current = setTimeout(() => setQuiet(false), SNOOZE_MS);
  }, []);
  useEffect(() => () => clearTimeout(quietTimer.current), []);

  const setBranch = useCallback((id: string) => {
    store("th-branch", id);
    setBranchState(id);
  }, []);

  const setSound = useCallback((on: boolean) => {
    store("th-sound", on ? "on" : "off");
    setSoundState(on);
  }, []);

  const signOut = useCallback(async () => {
    await db().auth.signOut({ scope: "local" });
  }, []);

  const retry = useCallback(() => {
    setStatus("loading");
    setAttempt((value) => value + 1);
  }, []);

  const value = useMemo<Session>(
    () => ({
      status, login, problem, retry, signOut, branch, setBranch,
      newOrders, ringing: alarm ? waiting : [], offline, snooze, tick, refreshNew: () => void poll(true), sound, setSound,
    }),
    [status, login, problem, retry, signOut, branch, setBranch, newOrders, alarm, waiting, offline, snooze, tick, poll, sound, setSound],
  );

  return <SessionContext.Provider value={value}>{children}</SessionContext.Provider>;
}
