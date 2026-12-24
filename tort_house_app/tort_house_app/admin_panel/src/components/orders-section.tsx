"use client";

import { type FormEvent, useCallback, useEffect, useState } from "react";
import {
  type Branch,
  type Order,
  type OrderStatus,
  activeStatuses,
  errorText,
  mapLink,
  momentText,
  money,
  nextStep,
  orderSelect,
  orderSteps,
  phoneText,
  run,
  statusLabels,
  wantedText,
} from "@/lib/admin";
import { db } from "@/lib/supabase";
import { useSession } from "@/components/session";
import { Dialog, Empty, Heading, Icon, Ready, useLoaded, useToast } from "@/components/ui";

const PAGE = 40;

const tabs = [
  { id: "new", label: "Yangi", statuses: ["new"] },
  { id: "active", label: "Jarayonda", statuses: activeStatuses },
  { id: "done", label: "Tugagan", statuses: ["delivered", "cancelled"] },
  { id: "all", label: "Hammasi", statuses: null },
] as const;

type Tab = (typeof tabs)[number]["id"];

export function OrdersSection() {
  const { branch, setBranch, newOrders, tick, refreshNew } = useSession();
  const toast = useToast();
  const [tab, setTab] = useState<Tab>("new");
  const [search, setSearch] = useState("");
  const [query, setQuery] = useState("");
  const [limit, setLimit] = useState(PAGE);
  const [openId, setOpenId] = useState<string | null>(null);
  const [saving, setSaving] = useState<string | null>(null);

  useEffect(() => {
    const timer = setTimeout(() => setQuery(search.trim()), 350);
    return () => clearTimeout(timer);
  }, [search]);

  const branches = useLoaded<Branch[]>(
    useCallback(() => run(db().from("branches").select("*").order("sort_order")), []),
  );

  const orders = useLoaded<{ rows: Order[]; more: boolean }>(
    useCallback(async () => {
      let request = db()
        .from("orders")
        .select(orderSelect)
        .order("created_at", { ascending: false })
        .limit(limit + 1);
      // Qidiruv barcha holatlar ichidan izlaydi: mijoz qo‘ng‘iroq qilsa darrov topiladi.
      const statuses = tabs.find((item) => item.id === tab)!.statuses;
      const digits = query.replace(/\D/g, "");
      const words = query.replace(/[%,()"\\*]/g, " ").trim();
      if (words) {
        const parts = [`number.ilike.*${words}*`, `customer_name.ilike.*${words}*`];
        if (digits.length >= 3) {
          parts.push(`customer_phone.ilike.*${digits}*`, `number.ilike.*${digits}*`);
        }
        request = request.or(parts.join(","));
      } else if (statuses) {
        request = request.in("status", [...statuses]);
      }
      if (branch) request = request.eq("branch_id", branch);
      const rows = (await run(request)) as unknown as Order[];
      return { rows: rows.slice(0, limit), more: rows.length > limit };
    }, [branch, limit, query, tab]),
  );

  const { reload } = orders;
  useEffect(() => {
    if (tick > 0) void Promise.resolve().then(reload);
  }, [tick, reload]);

  const branchName = (id: string) =>
    branches.data?.find((item) => item.id === id)?.name ?? id;

  async function setStatus(order: Order, status: OrderStatus) {
    if (saving) return;
    setSaving(order.id);
    try {
      // Boshqa odam holatni allaqachon o‘zgartirgan bo‘lsa, uning ustidan yozmaymiz.
      const changed = await run(
        db()
          .from("orders")
          .update({ status })
          .eq("id", order.id)
          .eq("status", order.status)
          .select("id"),
      );
      if (changed.length === 0) {
        toast(`${order.number}: holat boshqa joyda o‘zgargan, ro‘yxat yangilandi.`, true);
      } else {
        toast(`${order.number}: ${statusLabels[status]}`);
      }
      await reload();
      refreshNew();
    } catch (error) {
      toast(errorText(error), true);
    } finally {
      setSaving(null);
    }
  }

  /** Tayyor bo‘lgan buyurtma. Xato bo‘lsa matnini qaytaradi, parolni baza tekshiradi. */
  async function cancelWithPin(order: Order, pin: string): Promise<string> {
    if (saving) return "";
    setSaving(order.id);
    try {
      const { error } = await db().rpc("admin_cancel_order", { target: order.id, pin });
      if (error) return errorText(error);
      toast(`${order.number}: ${statusLabels.cancelled}`);
      await reload();
      refreshNew();
      return "";
    } catch (error) {
      return errorText(error);
    } finally {
      setSaving(null);
    }
  }

  const open = orders.data?.rows.find((order) => order.id === openId) ?? null;

  return (
    <>
      <Heading title="Buyurtmalar" hint="Yangi buyurtma tushsa, qabul qilinmaguncha signal chaladi. Kompyuter ovozi baland, panel ochiq tursin.">
        <select
          aria-label="Filial"
          value={branch}
          onChange={(event) => setBranch(event.target.value)}
        >
          <option value="">Barcha filiallar</option>
          {branches.data?.map((item) => (
            <option key={item.id} value={item.id}>{item.name}</option>
          ))}
        </select>
      </Heading>

      <div className="toolbar">
        <div className="tabs" role="group" aria-label="Holat">
          {tabs.map((item) => (
            <button
              key={item.id}
              type="button"
              aria-pressed={tab === item.id && !query}
              className={tab === item.id && !query ? "tab active" : "tab"}
              onClick={() => {
                setTab(item.id);
                setSearch("");
                setQuery("");
                setLimit(PAGE);
              }}
            >
              {item.label}
              {item.id === "new" && newOrders > 0 && <span className="nav-count">{newOrders}</span>}
            </button>
          ))}
        </div>
        <input
          type="search"
          className="search"
          placeholder="Raqam, ism yoki telefon"
          aria-label="Buyurtma qidirish"
          value={search}
          onChange={(event) => setSearch(event.target.value)}
        />
      </div>

      <Ready state={orders}>
        {({ rows, more }) =>
          rows.length === 0 ? (
            <Empty
              title={query ? "Hech narsa topilmadi" : tab === "new" ? "Yangi buyurtma yo‘q" : "Buyurtma yo‘q"}
              hint={query ? "Raqam, ism yoki telefonning bir qismini yozib ko‘ring." : undefined}
            />
          ) : (
            <>
              <ul className="orders">
                {rows.map((order) => {
                  const step = nextStep(order);
                  return (
                    <li key={order.id} className={`order-card ${order.status}`}>
                      <button type="button" className="order-main" onClick={() => setOpenId(order.id)}>
                        <span className="order-top">
                          <b>{order.number}</b>
                          <StatusBadge status={order.status} />
                          <time>{momentText(order.created_at)}</time>
                        </span>
                        <span className="order-items">
                          {order.order_items.map((item) => `${item.quantity} × ${item.product_name}`).join(", ")}
                        </span>
                        <span className="order-facts">
                          <span><Icon name="clock" size={16} />{wantedText(order)}</span>
                          <span>
                            <Icon name={order.method === "delivery" ? "truck" : "store"} size={16} />
                            {order.method === "delivery"
                              ? [order.delivery_zone, order.address].filter(Boolean).join(", ") || "Kartada belgilangan"
                              : "Olib ketadi"}
                          </span>
                          <span>{order.customer_name}, {phoneText(order.customer_phone)}</span>
                          {!branch && <span>{branchName(order.branch_id)} filiali</span>}
                        </span>
                      </button>
                      <div className="order-side">
                        <b className="money">{money(order.total)}</b>
                        {step && (
                          <button
                            type="button"
                            className="button primary"
                            disabled={saving === order.id}
                            onClick={() => void setStatus(order, step.status)}
                          >
                            {step.label}
                          </button>
                        )}
                      </div>
                    </li>
                  );
                })}
              </ul>
              {more && (
                <button type="button" className="button more" onClick={() => setLimit((value) => value + PAGE)}>
                  Yana ko‘rsatish
                </button>
              )}
            </>
          )
        }
      </Ready>

      {open && (
        <OrderDialog
          order={open}
          branch={branchName(open.branch_id)}
          busy={saving === open.id}
          onStatus={(status) => setStatus(open, status)}
          onCancelWithPin={(pin) => cancelWithPin(open, pin)}
          onClose={() => setOpenId(null)}
        />
      )}
    </>
  );
}

export function StatusBadge({ status }: { status: OrderStatus }) {
  return <span className={`badge ${status}`}>{statusLabels[status]}</span>;
}

function OrderDialog({
  order,
  branch,
  busy,
  onStatus,
  onCancelWithPin,
  onClose,
}: {
  order: Order;
  branch: string;
  busy: boolean;
  onStatus: (status: OrderStatus) => Promise<void>;
  onCancelWithPin: (pin: string) => Promise<string>;
  onClose: () => void;
}) {
  const [cancelling, setCancelling] = useState(false);
  const step = nextStep(order);
  const steps = orderSteps(order.method);

  return (
    <Dialog title={`Buyurtma ${order.number}`} onClose={onClose} side>
      <div className="order-detail">
        <div className="order-top">
          <StatusBadge status={order.status} />
          <time>{momentText(order.created_at)}</time>
        </div>

        <dl>
          <div><dt>Mijoz</dt><dd>{order.customer_name}</dd></div>
          <div>
            <dt>Telefon</dt>
            <dd>
              {order.customer_phone ? (
                <a href={`tel:${order.customer_phone}`}><Icon name="phone" size={16} />{phoneText(order.customer_phone)}</a>
              ) : "Ko‘rsatilmagan"}
            </dd>
          </div>
          <div><dt>Filial</dt><dd>{branch}</dd></div>
          <div><dt>Qachonga</dt><dd>{wantedText(order)}</dd></div>
          <div><dt>Usul</dt><dd>{order.method === "delivery" ? "Yetkazib berish" : "Filialdan olib ketadi"}</dd></div>
          {order.method === "delivery" && (
            <div>
              <dt>Manzil</dt>
              <dd>
                {order.delivery_zone && <b className="zone">{order.delivery_zone}</b>}
                {order.address || "Kartada belgilangan nuqta"}
                {order.latitude !== null && order.longitude !== null && (
                  <a className="below" href={mapLink(order.latitude, order.longitude)} target="_blank" rel="noreferrer">
                    <Icon name="pin" size={16} />Xaritada ochish
                  </a>
                )}
              </dd>
            </div>
          )}
          {order.courier_note && <div><dt>Kuryerga izoh</dt><dd>{order.courier_note}</dd></div>}
          {order.comment && <div><dt>Mijoz izohi</dt><dd>{order.comment}</dd></div>}
          <div><dt>To‘lov</dt><dd>{order.payment}, topshirilganda olinadi</dd></div>
        </dl>

        <ul className="order-lines">
          {order.order_items.map((item) => (
            <li key={item.id}>
              <span>{item.quantity} × {item.product_name}</span>
              <span className="money">{money(item.quantity * item.unit_price)}</span>
            </li>
          ))}
          {order.discount > 0 && (
            <li className="muted">
              <span>Chegirma{order.promo_code ? ` (${order.promo_code})` : ""}</span>
              <span className="money">{money(-order.discount)}</span>
            </li>
          )}
          {order.method === "delivery" && (
            <li className="muted">
              <span>Yetkazib berish{order.delivery_zone ? `, ${order.delivery_zone}` : ""}</span>
              <span className="money">{order.delivery_fee > 0 ? money(order.delivery_fee) : "Bepul"}</span>
            </li>
          )}
          <li className="total"><span>Jami</span><span className="money">{money(order.total)}</span></li>
        </ul>

        {step && (
          <button type="button" className="button primary big" disabled={busy} onClick={() => void onStatus(step.status)}>
            {step.label}
          </button>
        )}

        <label className="field">
          <span>Holatni qo‘lda tanlash</span>
          <select
            value={order.status}
            disabled={busy}
            onChange={(event) => {
              const status = event.target.value as OrderStatus;
              if (status === "cancelled") setCancelling(true);
              else void onStatus(status);
            }}
          >
            {(["new", ...activeStatuses, "delivered", "cancelled"] as OrderStatus[])
              .filter((status) => steps.includes(status) || status === "cancelled" || status === order.status)
              .map((status) => (
                <option key={status} value={status}>{statusLabels[status]}</option>
              ))}
          </select>
        </label>

        {order.status !== "cancelled" &&
          (!cancelling ? (
            <button type="button" className="button quiet" onClick={() => setCancelling(true)}>Buyurtmani bekor qilish</button>
          ) : order.was_ready ? (
            <PinCancel busy={busy} onSubmit={onCancelWithPin} onClose={() => setCancelling(false)} />
          ) : (
            <div className="ask boxed" ref={intoView}>
              <span>Buyurtma bekor qilinsinmi? Mijoz buni ilovada ko‘radi.</span>
              <button type="button" className="button danger" disabled={busy} onClick={() => void onStatus("cancelled").then(() => setCancelling(false))}>
                Ha, bekor qilish
              </button>
              <button type="button" className="button" onClick={() => setCancelling(false)}>Yo‘q</button>
            </div>
          ))}
      </div>
    </Dialog>
  );
}

/** Savol panelning pastida chiqadi, ko‘rinmay qolmasin. */
function intoView(node: HTMLElement | null) {
  node?.scrollIntoView({ block: "nearest" });
}

function PinCancel({
  busy,
  onSubmit,
  onClose,
}: {
  busy: boolean;
  onSubmit: (pin: string) => Promise<string>;
  onClose: () => void;
}) {
  const [pin, setPin] = useState("");
  const [error, setError] = useState("");

  async function submit(event: FormEvent) {
    event.preventDefault();
    const problem = await onSubmit(pin.trim());
    setError(problem);
    if (problem) setPin("");
    else onClose();
  }

  return (
    <form className="ask boxed" ref={intoView} onSubmit={(event) => void submit(event)}>
      <label className="field pin">
        <span>Buyurtma allaqachon tayyor bo‘lgan. Bekor qilish uchun parolni yozing.</span>
        {/* Brauzer bu parolni saqlashni taklif qilmasin, shuning uchun `type="password"` emas. */}
        <input
          value={pin}
          onChange={(event) => setPin(event.target.value)}
          inputMode="numeric"
          autoComplete="off"
          autoFocus
          aria-invalid={error !== ""}
        />
      </label>
      {error && <p className="alert" role="alert">{error}</p>}
      <button type="submit" className="button danger" disabled={busy || !pin.trim()}>Bekor qilish</button>
      <button type="button" className="button" onClick={onClose}>Yo‘q</button>
    </form>
  );
}
