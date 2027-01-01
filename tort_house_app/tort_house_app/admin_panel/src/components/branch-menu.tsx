"use client";

import { useCallback, useState } from "react";
import { type Branch, errorText, run } from "@/lib/admin";
import { db } from "@/lib/db";
import { Icon, Ready, Switch, useLoaded, useToast } from "@/components/ui";

type Item = { id: string; name: string; active: boolean; enabled: boolean };
type Product = Item & { quantity: number | null };
type Category = Item & { products: Product[] };

export function BranchMenu({ branches }: { branches: Branch[] }) {
  const [selected, select] = useState("");
  const branch = branches.find(b => b.id === selected) ?? branches[0];
  const [saving, setSaving] = useState(false);
  const [search, setSearch] = useState("");

  return (
    <section className="branch-menu" aria-label="Filial menyusi">
      <div className="toolbar">
        <h2>Filial menyusi</h2>
        <input className="search" type="search" aria-label="Menyudan qidirish"
          placeholder="Kategoriya yoki mahsulot" value={search} onChange={e => setSearch(e.target.value)} />
      </div>
      <div className="branch-choices" role="group" aria-label="Filialni tanlang">
        {branches.map(b => (
          <button key={b.id} type="button" aria-pressed={b.id === branch.id}
            className={b.id === branch.id ? "tab active" : "tab"}
            disabled={saving} onClick={() => select(b.id)}>
            <Icon name="pin" size={16} /> {b.name}{!b.active && " (yashirin)"}
          </button>
        ))}
      </div>
      <MenuChoices key={branch.id} branch={branch} search={search} saving={saving} setSaving={setSaving} />
    </section>
  );
}

function MenuChoices({ branch, search, saving, setSaving }: {
  branch: Branch; search: string; saving: boolean; setSaving: (saving: boolean) => void;
}) {
  const toast = useToast();
  const [expanded, setExpanded] = useState<Set<string>>(new Set());
  const [saved, setSaved] = useState(false);
  const state = useLoaded(useCallback(async () =>
    await run(db().rpc("branch_menu", { branch_id: branch.id })) as Category[], [branch.id]));

  async function change(kind: "category" | "product", id: string, enabled: boolean) {
    if (saving) return;
    setSaving(true);
    setSaved(false);
    try {
      await run(db().rpc("set_branch_menu", { branch_id: branch.id, kind, id, enabled }));
      state.setData(rows => rows.map(c => kind === "category"
        ? (c.id === id ? { ...c, enabled } : c)
        : { ...c, products: c.products.map(p => p.id === id ? { ...p, enabled } : p) }));
      setSaved(true);
    } catch (err) {
      toast(errorText(err), true);
      await state.reload();
    } finally {
      setSaving(false);
    }
  }

  const query = search.trim().toLowerCase();
  return (
    <Ready state={state}>
      {rows => {
        const count = rows.reduce((n, c) => n + (c.active && c.enabled
          ? c.products.filter(p => p.active && p.enabled).length : 0), 0);
        const groups = rows.map(c => ({
          category: c,
          products: c.name.toLowerCase().includes(query) ? c.products
            : c.products.filter(p => p.name.toLowerCase().includes(query)),
        })).filter(g => !query || g.products.length || g.category.name.toLowerCase().includes(query));
        return (
          <>
            <div className="menu-summary">
              <strong>{branch.name} · {branch.active ? count + " ta mahsulot" : "Filial yashirilgan"}</strong>
              <span role="status">{saving ? "Saqlanmoqda…" : saved ? "Saqlandi ✓" : "Avtomatik saqlanadi"}</span>
            </div>
            <p className="muted menu-note">Kategoriya o‘chirilsa, undagi mahsulotlar tanlovi saqlanadi. Buyurtma uchun qoldiq alohida tekshiriladi.</p>
            {groups.length === 0 && <p className="muted">{query ? "Hech narsa topilmadi" : "Kategoriya yo‘q"}</p>}
            {groups.length > 0 && <ul className="list">
              {groups.map(({category: c, products}) => {
                const open = !!query || expanded.has(c.id);
                const on = c.enabled && c.active;
                const active = c.products.filter(p => p.active && p.enabled).length;
                return (
                  <li className="menu-group" key={c.id}>
                    <div className="menu-line">
                      <button className="menu-disclosure" type="button" aria-expanded={open}
                        disabled={!!query} onClick={() => setExpanded(previous => {
                          const next = new Set(previous);
                          if (open) next.delete(c.id); else next.add(c.id);
                          return next;
                        })}>
                        <Icon name={open ? "up" : "down"} size={18} />
                        <span>{c.name}</span>
                        <small>{!c.active ? "Umumiy menyuda yashirin" : !on ? "O‘chirilgan" : `${active} / ${c.products.length}`}</small>
                      </button>
                      <Switch label={branch.name + " · " + c.name} checked={c.enabled} disabled={saving}
                        onChange={value => void change("category", c.id, value)} />
                    </div>
                    {open && <ul className="menu-children">
                      {!products.length && <li className="menu-line muted">Bu kategoriyada mahsulot yo‘q</li>}
                      {products.map(p => (
                        <li className="menu-line" key={p.id}>
                          <span className="menu-product">{p.name}
                            {!p.active && <small>Umumiy menyuda yashirin</small>}
                          </span>
                          {p.quantity !== null && <small className="menu-stock">{p.quantity > 0 ? p.quantity + " dona" : "Qoldiq yo‘q"}</small>}
                          <Switch label={branch.name + " · " + c.name + " · " + p.name}
                            checked={p.enabled} disabled={saving || !on}
                            onChange={value => void change("product", p.id, value)} />
                        </li>
                      ))}
                    </ul>}
                  </li>
                );
              })}
            </ul>}
          </>
        );
      }}
    </Ready>
  );
}
