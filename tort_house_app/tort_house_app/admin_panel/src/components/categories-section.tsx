"use client";

import { useCallback, useState } from "react";
import {
  type Category,
  errorText,
  makeId,
  moved,
  run,
  saveOrder,
  uploadImage,
} from "@/lib/admin";
import { db } from "@/lib/db";
import {
  Dialog,
  EditorForm,
  Empty,
  Field,
  Heading,
  Icon,
  ImageField,
  MoveButtons,
  Ready,
  Switch,
  SwitchRow,
  Thumb,
  useLoaded,
  useToast,
} from "@/components/ui";

export function CategoriesSection() {
  const toast = useToast();
  const state = useLoaded<Category[]>(
    useCallback(
      () => run(db().from("categories").select("*").order("sort_order").order("name"))
        .then((rows) => rows.filter((row) => !row.id.startsWith("clopos-category-"))),
      [],
    ),
  );
  const { setData, reload } = state;
  const [editing, setEditing] = useState<Category | "new" | null>(null);
  const [updating, setUpdating] = useState<Set<string>>(() => new Set());

  async function toggleActive(category: Category, active: boolean) {
    setUpdating((current) => new Set(current).add(category.id));
    try {
      await run(db().from("categories").update({ active }).eq("id", category.id).select("id"));
      setData((current) => current.map((row) => row.id === category.id ? { ...row, active } : row));
      toast(active ? "Kategoriya ilovada ko‘rinadi" : "Kategoriya va mahsulotlari ilovada yashirildi");
    } catch (error) {
      toast(errorText(error), true);
      await reload();
    } finally {
      setUpdating((current) => {
        const next = new Set(current);
        next.delete(category.id);
        return next;
      });
    }
  }

  async function move(rows: Category[], from: number, to: number) {
    const next = moved(rows, from, to);
    setData(() => next.map((row, index) => ({ ...row, sort_order: index })));
    try {
      await saveOrder("categories", next);
    } catch (error) {
      toast(errorText(error), true);
      await reload();
    }
  }

  return (
    <>
      <Heading title="Kategoriyalar" hint="Tortlar kabi oldindan tayyorlanadigan mahsulotlar uchun kun sonini belgilang.">
        <button type="button" className="button primary" onClick={() => setEditing("new")} disabled={!state.data}>
          <Icon name="plus" size={18} /> Kategoriya qo‘shish
        </button>
      </Heading>
      <Ready state={state}>
        {(rows) => (
          <>
            {rows.length === 0 && <Empty title="Kategoriya yo‘q" />}
            <ul className="list">
              {rows.map((category, index) => (
                <li key={category.id} className={category.active ? "item" : "item off"}>
                  <Thumb src={category.image_key} />
                  <div className="item-text">
                    <button type="button" className="item-title" onClick={() => setEditing(category)}>{category.name}</button>
                    <span className="muted">
                      {category.lead_days > 0 ? `Kamida ${category.lead_days} kun oldin buyurtma` : "Shu kuniga buyurtma bo‘ladi"}
                      {category.active ? "" : ", yashirilgan"}
                    </span>
                  </div>
                  <div className="item-actions">
                    <Switch
                      checked={category.active}
                      disabled={updating.has(category.id)}
                      label={`${category.name}: ilovada ko‘rinsin`}
                      onChange={(active) => void toggleActive(category, active)}
                    />
                    <MoveButtons index={index} count={rows.length} onMove={(to) => void move(rows, index, to)} />
                    <button type="button" className="icon-button" aria-label={`${category.name}: tahrirlash`} title="Tahrirlash" onClick={() => setEditing(category)}>
                      <Icon name="edit" size={18} />
                    </button>
                  </div>
                </li>
              ))}
            </ul>
            {editing && (
              <CategoryEditor
                category={editing === "new" ? null : editing}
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

function CategoryEditor({
  category,
  count,
  onClose,
  onSaved,
}: {
  category: Category | null;
  count: number;
  onClose: () => void;
  onSaved: (text: string) => Promise<void>;
}) {
  const [name, setName] = useState(category?.name ?? "");
  const [leadDays, setLeadDays] = useState(String(category?.lead_days ?? 0));
  const [image, setImage] = useState(category?.image_key ?? "");
  const [file, setFile] = useState<File | null>(null);
  const [active, setActive] = useState(category?.active ?? true);

  async function save() {
    const days = Number(leadDays);
    if (!name.trim()) return "Kategoriya nomini yozing.";
    if (!Number.isInteger(days) || days < 0 || days > 30) return "Kun soni 0 dan 30 gacha bo‘lsin.";
    if (!image && !file) return "Kategoriya rasmini tanlang.";
    let key = image;
    if (file) {
      key = await uploadImage("products", file, { maxWidth: 1000 });
      setImage(key);
      setFile(null);
    }
    const values = { name: name.trim(), lead_days: days, image_key: key, active };
    if (category) {
      await run(db().from("categories").update(values).eq("id", category.id).select("id"));
    } else {
      await run(db().from("categories").insert({ ...values, id: makeId(name), sort_order: count }).select("id"));
    }
    await onSaved(category ? "Kategoriya saqlandi" : "Kategoriya qo‘shildi");
  }

  return (
    <Dialog title={category ? "Kategoriyani tahrirlash" : "Yangi kategoriya"} onClose={onClose}>
      <EditorForm
        onSave={save}
        onClose={onClose}
        onDelete={
          category
            ? async () => {
                await run(db().from("categories").delete().eq("id", category.id).select("id"));
                await onSaved("Kategoriya o‘chirildi");
              }
            : undefined
        }
        deleteQuestion="Butunlay o‘chirilsinmi?"
      >
        <ImageField label="Rasm" hint="JPG yoki PNG." value={image} file={file} onFile={setFile} />
        <Field label="Nomi">
          <input value={name} onChange={(event) => setName(event.target.value)} maxLength={40} required />
        </Field>
        <Field label="Necha kun oldin buyurtma" hint="0 bo‘lsa, shu kuniga ham buyurtma berish mumkin.">
          <input type="number" min={0} max={30} value={leadDays} onChange={(event) => setLeadDays(event.target.value)} required />
        </Field>
        <SwitchRow label="Ilovada ko‘rinsin" hint="O‘chirilsa, ichidagi mahsulotlar ham yashirinadi." checked={active} onChange={setActive} />
      </EditorForm>
    </Dialog>
  );
}
