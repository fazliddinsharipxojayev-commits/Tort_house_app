"use client";

import { useCallback, useState } from "react";
import {
  type Branch,
  errorText,
  makeId,
  moved,
  normalizePhone,
  phoneText,
  run,
  saveOrder,
} from "@/lib/admin";
import { db } from "@/lib/db";
import { BranchMenu } from "@/components/branch-menu";
import { ZonesEditor, zonesText } from "@/components/zones-editor";
import { MapPicker, type Point, openedFromDisk } from "@/components/map-picker";
import {
  Dialog,
  EditorForm,
  Empty,
  Field,
  Heading,
  Icon,
  MoveButtons,
  Ready,
  SwitchRow,
  useLoaded,
  useToast,
} from "@/components/ui";

export function BranchesSection() {
  const toast = useToast();
  const state = useLoaded<Branch[]>(
    useCallback(() => run(db().from("branches").select("*").order("sort_order").order("name")), []),
  );
  const { setData, reload } = state;
  const [editing, setEditing] = useState<Branch | "new" | null>(null);
  const [pricing, setPricing] = useState<Branch | null>(null);

  async function move(rows: Branch[], from: number, to: number) {
    const next = moved(rows, from, to);
    setData(() => next.map((row, index) => ({ ...row, sort_order: index })));
    try {
      await saveOrder("branches", next);
    } catch (error) {
      toast(errorText(error), true);
      await reload();
    }
  }

  return (
    <>
      <Heading title="Filiallar" hint="Joylashuv, telefon va ish vaqti ilovadagi mijozlarga ko‘rinadi.">
        <button type="button" className="button primary" onClick={() => setEditing("new")} disabled={!state.data}>
          <Icon name="plus" size={18} /> Filial qo‘shish
        </button>
      </Heading>
      <Ready state={state}>
        {(rows) => (
          <>
            {rows.length === 0 && <Empty title="Filial yo‘q" hint="Ilova ishlashi uchun kamida bitta filial qo‘shing." />}
            <ul className="list">
              {rows.map((branch, index) => (
                <li key={branch.id} className={branch.active ? "item" : "item off"}>
                  <div className="item-text">
                    <button type="button" className="item-title" onClick={() => setEditing(branch)}>{branch.name}</button>
                    <span className="muted">{branch.address || "Manzil yozilmagan"}</span>
                    <span className="muted">
                      {phoneText(branch.phone) || "Telefon yo‘q"}, {hours(branch)}
                      {branch.delivery_enabled ? "" : ", yetkazib bermaydi"}
                      {branch.latitude === null ? ", kartada belgilanmagan" : ""}
                      {branch.active ? "" : ", yashirilgan"}
                    </span>
                    {branch.delivery_enabled && (
                      <button type="button" className="button small zones-open" onClick={() => setPricing(branch)}>
                        Yetkazish narxlari: {zonesText(branch.delivery_zones)}
                      </button>
                    )}
                  </div>
                  <div className="item-actions">
                    <MoveButtons index={index} count={rows.length} onMove={(to) => void move(rows, index, to)} />
                    <button type="button" className="icon-button" aria-label={`${branch.name}: tahrirlash`} title="Tahrirlash" onClick={() => setEditing(branch)}>
                      <Icon name="edit" size={18} />
                    </button>
                  </div>
                </li>
              ))}
            </ul>
            {rows.length > 0 && <BranchMenu branches={rows} />}
            {pricing && (
              <ZonesEditor
                branch={pricing}
                onClose={() => setPricing(null)}
                onSaved={async (text) => {
                  toast(text);
                  await reload();
                }}
              />
            )}
            {editing && (
              <BranchEditor
                branch={editing === "new" ? null : editing}
                count={rows.length}
                onClose={() => setEditing(null)}
                onSaved={async (text) => {
                  toast(text);
                  await reload();
                }}
              />
            )}
          </>
        )}
      </Ready>
    </>
  );
}

function hours(branch: Branch) {
  const from = branch.opens_at.slice(0, 5);
  const to = branch.closes_at.slice(0, 5);
  return from === "00:00" && to === "00:00" ? "kecha-kunduz" : `${from} dan ${to} gacha`;
}

/** «41.07277, 71.81150» yoki Google xaritadagi uzun havoladan nuqta oladi. */
export function parsePoint(text: string): Point | null {
  const match =
    /!3d(-?\d+\.\d+)!4d(-?\d+\.\d+)/.exec(text) ??
    /@(-?\d+\.\d+),(-?\d+\.\d+)/.exec(text) ??
    /^\s*(-?\d+(?:\.\d+)?)\s*[,; ]\s*(-?\d+(?:\.\d+)?)\s*$/.exec(text);
  if (!match) return null;
  const point = { latitude: Number(match[1]), longitude: Number(match[2]) };
  // O‘zbekiston hududidan tashqaridagi nuqta deyarli har doim xato yozilgan bo‘ladi.
  return point.latitude > 37 && point.latitude < 46 && point.longitude > 55 && point.longitude < 74
    ? point
    : null;
}

function BranchEditor({
  branch,
  count,
  onClose,
  onSaved,
}: {
  branch: Branch | null;
  count: number;
  onClose: () => void;
  onSaved: (text: string) => Promise<void>;
}) {
  const [name, setName] = useState(branch?.name ?? "");
  const [address, setAddress] = useState(branch?.address ?? "");
  const [phone, setPhone] = useState(phoneText(branch?.phone ?? ""));
  const [mapUrl, setMapUrl] = useState(branch?.map_url ?? "");
  const [opens, setOpens] = useState((branch?.opens_at ?? "08:00").slice(0, 5));
  const [closes, setCloses] = useState((branch?.closes_at ?? "00:00").slice(0, 5));
  const [delivery, setDelivery] = useState(branch?.delivery_enabled ?? true);
  const [active, setActive] = useState(branch?.active ?? true);
  const [point, setPoint] = useState<Point | null>(
    branch && branch.latitude !== null && branch.longitude !== null
      ? { latitude: branch.latitude, longitude: branch.longitude }
      : null,
  );
  const [pointText, setPointText] = useState(point ? pointToText(point) : "");
  const pointBad = pointText.trim() !== "" && !parsePoint(pointText);

  async function save() {
    const number = normalizePhone(phone);
    if (!name.trim()) return "Filial nomini yozing.";
    if (number === null) return "Telefon raqami to‘liq emas. Masalan: +998 90 123 45 67.";
    if (pointBad) return "Koordinata noto‘g‘ri. Kartadan bosib belgilang.";
    if (!point) return "Filial joyini kartadan belgilang.";
    if (closes !== "00:00" && closes <= opens) {
      return "Yopilish vaqti ochilishdan keyin bo‘lsin. Yarim tungacha ishlasa, 00:00 ni tanlang.";
    }
    const values = {
      name: name.trim(),
      address: address.trim(),
      phone: number,
      map_url: mapUrl.trim(),
      latitude: point.latitude,
      longitude: point.longitude,
      opens_at: opens,
      closes_at: closes,
      delivery_enabled: delivery,
      active,
    };
    if (branch) {
      await run(db().from("branches").update(values).eq("id", branch.id).select("id"));
      await onSaved("Filial saqlandi");
    } else {
      await run(db().from("branches").insert({ ...values, id: makeId(name), sort_order: count }).select("id"));
      await onSaved("Filial qo‘shildi. Endi «Mahsulotlar» bo‘limida unda bor mahsulotlarni belgilang.");
    }
  }

  return (
    <Dialog title={branch ? `${branch.name} filiali` : "Yangi filial"} onClose={onClose}>
      <EditorForm
        onSave={save}
        onClose={onClose}
        onDelete={
          branch
            ? async () => {
                await run(db().from("branches").delete().eq("id", branch.id).select("id"));
                await onSaved("Filial o‘chirildi");
              }
            : undefined
        }
        deleteQuestion="Butunlay o‘chirilsinmi?"
      >
        <Field label="Nomi">
          <input value={name} onChange={(event) => setName(event.target.value)} maxLength={60} required />
        </Field>
        <Field label="Telefon">
          <input type="tel" value={phone} onChange={(event) => setPhone(event.target.value)} placeholder="+998 90 123 45 67" />
        </Field>
        <Field label="Manzil" full>
          <input value={address} onChange={(event) => setAddress(event.target.value)} maxLength={200} placeholder="Ko‘cha, uy, mo‘ljal" />
        </Field>
        <div className="field full">
          <span>Kartadagi joyi</span>
          <MapPicker
            value={point}
            onChange={(next) => {
              setPoint(next);
              setPointText(pointToText(next));
            }}
          />
          <input
            aria-label="Koordinata"
            aria-invalid={pointBad}
            value={pointText}
            placeholder="41.07277, 71.81150"
            onChange={(event) => {
              setPointText(event.target.value);
              const next = parsePoint(event.target.value);
              if (next) setPoint(next);
            }}
          />
          {!openedFromDisk() && (
            <small>Xaritani bosing yoki belgini suring. Koordinatani shu yerga yozsa ham bo‘ladi.</small>
          )}
        </div>
        <Field label="Ochilish">
          <TimeSelect value={opens} onChange={setOpens} />
        </Field>
        <Field label="Yopilish" hint="Yarim tungacha ishlasa, 00:00.">
          <TimeSelect value={closes} onChange={setCloses} />
        </Field>
        <Field label="Google xarita havolasi" hint="Mijoz «Yo‘lni ko‘rsatish»ni bossa shu ochiladi. Bo‘sh qolsa, kartadagi nuqta ishlatiladi." full>
          <input type="url" value={mapUrl} onChange={(event) => setMapUrl(event.target.value)} placeholder="https://maps.app.goo.gl/…" />
        </Field>
        <SwitchRow label="Yetkazib beradi" hint="O‘chirilsa, bu filialdan faqat olib ketish mumkin." checked={delivery} onChange={setDelivery} />
        <SwitchRow label="Ilovada ko‘rinsin" checked={active} onChange={setActive} />
      </EditorForm>
    </Dialog>
  );
}

function pointToText(point: Point) {
  return `${point.latitude.toFixed(6)}, ${point.longitude.toFixed(6)}`;
}

const halfHours = Array.from({ length: 48 }, (_, index) =>
  `${String(Math.floor(index / 2)).padStart(2, "0")}:${index % 2 ? "30" : "00"}`,
);

/** Brauzer til sozlamasiga qarab AM/PM ko‘rsatmasligi uchun oddiy ro‘yxat. */
function TimeSelect({ value, onChange }: { value: string; onChange: (value: string) => void }) {
  const options = halfHours.includes(value) ? halfHours : [...halfHours, value].sort();
  return (
    <select value={value} onChange={(event) => onChange(event.target.value)}>
      {options.map((time) => <option key={time} value={time}>{time}</option>)}
    </select>
  );
}
