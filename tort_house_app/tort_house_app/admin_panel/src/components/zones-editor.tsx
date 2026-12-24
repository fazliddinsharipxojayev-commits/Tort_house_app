"use client";

import { useState } from "react";
import { type Branch, type DeliveryZone, money, run } from "@/lib/admin";
import { db } from "@/lib/supabase";
import { Dialog, EditorForm, Field, Icon } from "@/components/ui";

/** Bitta narx va shu narxga yetkaziladigan joylar, har qatorda bittadan. */
type Group = { key: number; fee: string; names: string };

export function zonesText(zones: DeliveryZone[]) {
  if (zones.length === 0) return "hamma joyga bir xil";
  const fees = [...new Set(zones.map((zone) => zone.fee))].sort((a, b) => a - b);
  const range = fees.length === 1 ? money(fees[0]) : `${money(fees[0])} dan ${money(fees[fees.length - 1])} gacha`;
  return `${zones.length} ta joy, ${range}`;
}

function toGroups(zones: DeliveryZone[]): Group[] {
  const byFee = new Map<number, string[]>();
  for (const zone of zones) byFee.set(zone.fee, [...(byFee.get(zone.fee) ?? []), zone.name]);
  const groups = [...byFee].map(([fee, names], key) => ({ key, fee: String(fee), names: names.join("\n") }));
  return groups.length > 0 ? groups : [{ key: 0, fee: "", names: "" }];
}

const nameKey = (name: string) => name.toLowerCase().replace(/[‘’ʻʼ`'´]/g, "");

/** Ro‘yxatni qator yoki vergul bilan yozish mumkin. */
const splitNames = (text: string) =>
  text.split(/[\n,;]+/).map((name) => name.replace(/\s+/g, " ").trim()).filter(Boolean);

/** Nomi o‘zgarmagan joyning ID’si saqlanadi: mijozning telefondagi manzili eskirmaydi. */
function zoneId(branch: string, name: string, taken: Set<string>) {
  const slug = nameKey(name).replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 40) || "joy";
  const base = `${branch.replace(/[^a-z0-9-]/g, "").slice(0, 30)}-${slug}`;
  let id = base;
  for (let next = 2; taken.has(id); next += 1) id = `${base}-${next}`;
  return id;
}

export function readZones(branch: string, groups: Group[], old: DeliveryZone[]): DeliveryZone[] | string {
  const zones: DeliveryZone[] = [];
  const known = new Map(old.map((zone) => [nameKey(zone.name), zone.id]));
  const taken = new Set(known.values());
  const seen = new Set<string>();
  for (const group of groups) {
    const names = splitNames(group.names);
    const digits = group.fee.replace(/[\s.,]/g, "");
    if (names.length === 0 && digits === "") continue;
    if (!/^\d{1,7}$/.test(digits)) {
      return names.length > 0
        ? `«${names[0]}» joylari uchun narxni raqam bilan yozing.`
        : "Narxni raqam bilan yozing.";
    }
    if (names.length === 0) return `${money(Number(digits))} narxiga kamida bitta joy yozing.`;
    for (const name of names) {
      const key = nameKey(name);
      if (name.length > 60) return `«${name.slice(0, 30)}…» nomi juda uzun.`;
      if (seen.has(key)) return `«${name}» ikki marta yozilgan. Bittasini o‘chiring.`;
      seen.add(key);
      const id = known.get(key) ?? zoneId(branch, name, taken);
      taken.add(id);
      zones.push({ id, name, fee: Number(digits) });
    }
  }
  return zones.length > 300 ? "Bitta filialga 300 tagacha joy yozish mumkin." : zones;
}

export function ZonesEditor({
  branch,
  onClose,
  onSaved,
}: {
  branch: Branch;
  onClose: () => void;
  onSaved: (text: string) => Promise<void>;
}) {
  const [groups, setGroups] = useState(() => toGroups(branch.delivery_zones));

  const change = (key: number, values: Partial<Group>) =>
    setGroups((rows) => rows.map((row) => (row.key === key ? { ...row, ...values } : row)));

  async function save() {
    const zones = readZones(branch.id, groups, branch.delivery_zones);
    if (typeof zones === "string") return zones;
    await run(db().from("branches").update({ delivery_zones: zones }).eq("id", branch.id).select("id"));
    await onSaved(
      zones.length > 0
        ? `${branch.name}: ${zones.length} ta joy narxi saqlandi`
        : `${branch.name}: hamma joyga bir xil narx`,
    );
  }

  return (
    <Dialog title={`${branch.name}: yetkazish narxlari`} onClose={onClose}>
      <EditorForm onSave={save} onClose={onClose}>
        <p className="muted full">
          Mijoz ilovada shu ro‘yxatdan o‘z joyini tanlaydi va narxini darhol ko‘radi. Ro‘yxat bo‘sh bo‘lsa, hamma joyga
          «Sozlamalar»dagi bitta narx olinadi.
        </p>
        {groups.map((group) => (
          <div key={group.key} className="zone-group full">
            <Field label="Narxi, so‘m">
              <input
                inputMode="numeric"
                value={group.fee}
                placeholder="15000"
                onChange={(event) => change(group.key, { fee: event.target.value })}
              />
            </Field>
            <button
              type="button"
              className="icon-button"
              aria-label="Shu narxni ro‘yxatdan olib tashlash"
              title="Shu narxni ro‘yxatdan olib tashlash"
              onClick={() => setGroups((rows) => rows.filter((row) => row.key !== group.key))}
            >
              <Icon name="trash" size={18} />
            </button>
            <Field label={`Joylar: ${splitNames(group.names).length} ta`} hint="Har qatorga bitta joy yozing." full>
              <textarea
                rows={Math.min(12, Math.max(4, splitNames(group.names).length + 1))}
                value={group.names}
                onChange={(event) => change(group.key, { names: event.target.value })}
              />
            </Field>
          </div>
        ))}
        <button
          type="button"
          className="button full"
          onClick={() =>
            setGroups((rows) => [...rows, { key: Math.max(-1, ...rows.map((row) => row.key)) + 1, fee: "", names: "" }])
          }
        >
          <Icon name="plus" size={18} /> Yana bir narx qo‘shish
        </button>
      </EditorForm>
    </Dialog>
  );
}
