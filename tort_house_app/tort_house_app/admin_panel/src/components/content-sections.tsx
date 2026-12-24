"use client";

import { useCallback, useState } from "react";
import {
  type Banner,
  type Promo,
  type PromoStyle,
  dayText,
  errorText,
  moved,
  run,
  saveOrder,
  tashkentDay,
  uploadImage,
} from "@/lib/admin";
import { db } from "@/lib/supabase";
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

// ---------------------------------------------------------------- Bannerlar

export function BannersSection() {
  const toast = useToast();
  const state = useLoaded<Banner[]>(
    useCallback(() => run(db().from("banners").select("*").order("sort_order").order("created_at")), []),
  );
  const { setData, reload } = state;
  const [editing, setEditing] = useState<Banner | "new" | null>(null);

  async function act(action: () => Promise<unknown>, update: (rows: Banner[]) => Banner[]) {
    setData(update);
    try {
      await action();
    } catch (error) {
      toast(errorText(error), true);
      await reload();
    }
  }

  return (
    <>
      <Heading title="Bannerlar" hint="Ilovaning bosh sahifasi tepasida navbat bilan almashib turadigan rasmlar.">
        <button type="button" className="button primary" onClick={() => setEditing("new")} disabled={!state.data}>
          <Icon name="plus" size={18} /> Banner qo‘shish
        </button>
      </Heading>
      <Ready state={state}>
        {(rows) => (
          <>
            {rows.length === 0 && <Empty title="Banner yo‘q" hint="Kamida bitta banner qo‘shing, aks holda bosh sahifa tepasi bo‘sh qoladi." />}
            <ul className="list">
              {rows.map((banner, index) => (
                <li key={banner.id} className={banner.active ? "item" : "item off"}>
                  <Thumb src={banner.image_url} wide focusY={banner.focus_y} />
                  <div className="item-text">
                    <button type="button" className="item-title" onClick={() => setEditing(banner)}>{banner.title || "Yozuvsiz banner"}</button>
                    <span className="muted">{banner.active ? "Ilovada ko‘rinadi" : "Yashirilgan"}</span>
                  </div>
                  <div className="item-actions">
                    <Switch
                      checked={banner.active}
                      label={`${banner.title || "Banner"} ilovada ko‘rinsin`}
                      onChange={(active) =>
                        void act(
                          () => run(db().from("banners").update({ active }).eq("id", banner.id).select("id")),
                          (all) => all.map((row) => (row.id === banner.id ? { ...row, active } : row)),
                        )
                      }
                    />
                    <MoveButtons
                      index={index}
                      count={rows.length}
                      onMove={(to) => {
                        const next = moved(rows, index, to);
                        void act(
                          () => saveOrder("banners", next),
                          () => next.map((row, place) => ({ ...row, sort_order: place })),
                        );
                      }}
                    />
                    <button type="button" className="icon-button" aria-label="Tahrirlash" title="Tahrirlash" onClick={() => setEditing(banner)}>
                      <Icon name="edit" size={18} />
                    </button>
                  </div>
                </li>
              ))}
            </ul>
            {editing && (
              <BannerEditor
                banner={editing === "new" ? null : editing}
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

type EditorProps = {
  count: number;
  onClose: () => void;
  onSaved: (text: string) => Promise<void>;
};

function BannerEditor({ banner, count, onClose, onSaved }: EditorProps & { banner: Banner | null }) {
  const [title, setTitle] = useState(banner?.title ?? "");
  const [image, setImage] = useState(banner?.image_url ?? "");
  const [file, setFile] = useState<File | null>(null);
  const [focus, setFocus] = useState(banner?.focus_y ?? 0);
  const [active, setActive] = useState(banner?.active ?? true);

  async function save() {
    if (!image && !file) return "Banner rasmini tanlang.";
    let url = image;
    if (file) {
      url = await uploadImage("banners", file, { maxWidth: 1600, minWidth: 1024 });
      setImage(url);
      setFile(null);
    }
    const values = { title: title.trim(), image_url: url, focus_y: focus, active };
    if (banner) {
      await run(db().from("banners").update(values).eq("id", banner.id).select("id"));
    } else {
      await run(db().from("banners").insert({ ...values, sort_order: count }).select("id"));
    }
    await onSaved(banner ? "Banner saqlandi" : "Banner qo‘shildi");
  }

  return (
    <Dialog title={banner ? "Bannerni tahrirlash" : "Yangi banner"} onClose={onClose}>
      <EditorForm
        onSave={save}
        onClose={onClose}
        onDelete={
          banner
            ? async () => {
                await run(db().from("banners").delete().eq("id", banner.id).select("id"));
                await onSaved("Banner o‘chirildi");
              }
            : undefined
        }
      >
        <ImageField
          label="Rasm"
          hint="Yotiq rasm, kengligi kamida 1024 piksel."
          value={image}
          file={file}
          onFile={setFile}
          wide
          focusY={focus}
        />
        <Field label="Rasmning qaysi qismi ko‘rinsin" hint="Chapga sursangiz tepasi, o‘ngga sursangiz pasti ko‘rinadi." full>
          <input type="range" min={-1} max={1} step={0.05} value={focus} onChange={(event) => setFocus(Number(event.target.value))} />
        </Field>
        <Field label="Yozuv" full>
          <input value={title} onChange={(event) => setTitle(event.target.value)} maxLength={60} placeholder="Yangi yil shukuhiga mos tortlar" />
        </Field>
        <SwitchRow label="Ilovada ko‘rinsin" checked={active} onChange={setActive} />
      </EditorForm>
    </Dialog>
  );
}

// ----------------------------------------------------------------- Aksiyalar

const styles: { id: PromoStyle; label: string }[] = [
  { id: "burgundy", label: "To‘q qizil" },
  { id: "gold", label: "Oltin" },
  { id: "sand", label: "Och krem" },
];

const actions = [
  { id: "copy_code", label: "Promokodni nusxalash", button: "Nusxalash" },
  { id: "open_menu", label: "Menyuni ochish", button: "Menyuni ko‘rish" },
  { id: "open_coffee", label: "Kofe va ichimliklarni ochish", button: "Ko‘rish" },
  { id: "invite", label: "Do‘stiga ulashish", button: "Taklif qilish" },
];

function promoTerm(promo: Promo) {
  const now = Date.now();
  if (promo.ends_at && Date.parse(promo.ends_at) < now) return "Muddati tugagan";
  if (promo.starts_at && Date.parse(promo.starts_at) > now) return `${dayText(tashkentDay(promo.starts_at))} boshlanadi`;
  if (promo.ends_at) return `${dayText(tashkentDay(promo.ends_at))} tugaydi`;
  return "Muddatsiz";
}

export function PromosSection() {
  const toast = useToast();
  const state = useLoaded<Promo[]>(
    useCallback(() => run(db().from("promos").select("*").order("sort_order").order("title")), []),
  );
  const { setData, reload } = state;
  const [editing, setEditing] = useState<Promo | "new" | null>(null);

  async function act(action: () => Promise<unknown>, update: (rows: Promo[]) => Promo[]) {
    setData(update);
    try {
      await action();
    } catch (error) {
      toast(errorText(error), true);
      await reload();
    }
  }

  return (
    <>
      <Heading title="Aksiyalar" hint="Promokodli chegirma buyurtmada o‘zi hisoblanadi. Qolgan aksiyalar faqat e’lon bo‘lib ko‘rinadi.">
        <button type="button" className="button primary" onClick={() => setEditing("new")} disabled={!state.data}>
          <Icon name="plus" size={18} /> Aksiya qo‘shish
        </button>
      </Heading>
      <Ready state={state}>
        {(rows) => (
          <>
            {rows.length === 0 && <Empty title="Aksiya yo‘q" />}
            <ul className="list">
              {rows.map((promo, index) => (
                <li key={promo.id} className={promo.active ? "item" : "item off"}>
                  <span className={`swatch ${promo.style}`} aria-hidden="true" />
                  <div className="item-text">
                    <button type="button" className="item-title" onClick={() => setEditing(promo)}>{promo.title}</button>
                    <span className="muted">
                      {promo.code && promo.discount_percent > 0
                        ? `${promo.code}: ${promo.discount_percent}% chegirma${promo.first_order_only ? ", faqat birinchi buyurtmaga" : ""}`
                        : "E’lon"}
                    </span>
                    <span className="muted">{promo.active ? promoTerm(promo) : "Yashirilgan"}</span>
                  </div>
                  <div className="item-actions">
                    <Switch
                      checked={promo.active}
                      label={`${promo.title} ilovada ko‘rinsin`}
                      onChange={(active) =>
                        void act(
                          () => run(db().from("promos").update({ active }).eq("id", promo.id).select("id")),
                          (all) => all.map((row) => (row.id === promo.id ? { ...row, active } : row)),
                        )
                      }
                    />
                    <MoveButtons
                      index={index}
                      count={rows.length}
                      onMove={(to) => {
                        const next = moved(rows, index, to);
                        void act(
                          () => saveOrder("promos", next),
                          () => next.map((row, place) => ({ ...row, sort_order: place })),
                        );
                      }}
                    />
                    <button type="button" className="icon-button" aria-label={`${promo.title}: tahrirlash`} title="Tahrirlash" onClick={() => setEditing(promo)}>
                      <Icon name="edit" size={18} />
                    </button>
                  </div>
                </li>
              ))}
            </ul>
            {editing && (
              <PromoEditor
                promo={editing === "new" ? null : editing}
                others={rows.filter((row) => editing === "new" || row.id !== editing.id)}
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

function PromoEditor({
  promo,
  others,
  count,
  onClose,
  onSaved,
}: EditorProps & { promo: Promo | null; others: Promo[] }) {
  const [title, setTitle] = useState(promo?.title ?? "");
  const [subtitle, setSubtitle] = useState(promo?.subtitle ?? "");
  const [style, setStyle] = useState<PromoStyle>(promo?.style ?? "burgundy");
  const [action, setAction] = useState(promo?.cta_action ?? "copy_code");
  const [button, setButton] = useState(promo?.cta_label ?? actions[0].button);
  const [code, setCode] = useState(promo?.code ?? "");
  const [discount, setDiscount] = useState(String(promo?.discount_percent || ""));
  const [firstOnly, setFirstOnly] = useState(promo?.first_order_only ?? false);
  const [starts, setStarts] = useState(promo?.starts_at ? tashkentDay(promo.starts_at) : "");
  const [ends, setEnds] = useState(promo?.ends_at ? tashkentDay(promo.ends_at) : "");
  const [active, setActive] = useState(promo?.active ?? true);
  const withCode = action === "copy_code";

  async function save() {
    const cleanCode = withCode ? code.trim().toUpperCase() : "";
    const percent = withCode ? Number(discount) : 0;
    if (!title.trim()) return "Aksiya nomini yozing.";
    if (withCode && !/^[A-Z0-9]{3,20}$/.test(cleanCode)) {
      return "Promokod lotin harflari va raqamdan iborat bo‘lsin, masalan TORT15.";
    }
    if (withCode && (!Number.isInteger(percent) || percent < 1 || percent > 90)) {
      return "Chegirma foizi 1 dan 90 gacha bo‘lsin.";
    }
    if (withCode && others.some((row) => row.active && row.code?.toUpperCase() === cleanCode)) {
      return `«${cleanCode}» kodi boshqa aksiyada ishlatilgan.`;
    }
    if (starts && ends && ends < starts) return "Tugash sanasi boshlanishdan oldin bo‘lib qolgan.";
    const values = {
      title: title.trim(),
      subtitle: subtitle.trim(),
      style,
      cta_action: action,
      cta_label: button.trim() || actions.find((item) => item.id === action)?.button || "Ko‘rish",
      code: cleanCode || null,
      discount_percent: percent,
      first_order_only: withCode && firstOnly,
      starts_at: starts ? `${starts}T00:00:00+05:00` : null,
      ends_at: ends ? `${ends}T23:59:59+05:00` : null,
      active,
    };
    if (promo) {
      await run(db().from("promos").update(values).eq("id", promo.id).select("id"));
    } else {
      await run(db().from("promos").insert({ ...values, sort_order: count }).select("id"));
    }
    await onSaved(promo ? "Aksiya saqlandi" : "Aksiya qo‘shildi");
  }

  return (
    <Dialog title={promo ? "Aksiyani tahrirlash" : "Yangi aksiya"} onClose={onClose}>
      <EditorForm
        onSave={save}
        onClose={onClose}
        onDelete={
          promo
            ? async () => {
                await run(db().from("promos").delete().eq("id", promo.id).select("id"));
                await onSaved("Aksiya o‘chirildi");
              }
            : undefined
        }
      >
        <div className="full">
          <div className={`promo-preview ${style}`}>
            <b>{title || "Aksiya nomi"}</b>
            <span>{subtitle || "Qisqa izoh"}</span>
            <i>{button || "Tugma"}</i>
          </div>
        </div>
        <Field label="Nomi" full>
          <input value={title} onChange={(event) => setTitle(event.target.value)} maxLength={60} placeholder="Birinchi buyurtmaga −15%" required />
        </Field>
        <Field label="Izoh" full>
          <input value={subtitle} onChange={(event) => setSubtitle(event.target.value)} maxLength={90} placeholder="Promokod: TORT15" />
        </Field>
        <Field label="Tugma nima qilsin">
          <select
            value={action}
            onChange={(event) => {
              const next = actions.find((item) => item.id === event.target.value)!;
              if (actions.some((item) => item.button === button) || !button) setButton(next.button);
              setAction(next.id);
            }}
          >
            {actions.map((item) => <option key={item.id} value={item.id}>{item.label}</option>)}
          </select>
        </Field>
        <Field label="Tugma yozuvi">
          <input value={button} onChange={(event) => setButton(event.target.value)} maxLength={24} />
        </Field>
        {withCode && (
          <>
            <Field label="Promokod">
              <input value={code} onChange={(event) => setCode(event.target.value.toUpperCase())} maxLength={20} placeholder="TORT15" />
            </Field>
            <Field label="Chegirma, %">
              <input type="number" min={1} max={90} value={discount} onChange={(event) => setDiscount(event.target.value)} placeholder="15" />
            </Field>
            <SwitchRow label="Faqat birinchi buyurtmaga" hint="Telefon raqami bo‘yicha tekshiriladi." checked={firstOnly} onChange={setFirstOnly} />
          </>
        )}
        <fieldset className="full swatches">
          <legend>Rangi</legend>
          {styles.map((item) => (
            <label key={item.id}>
              <input type="radio" name="style" checked={style === item.id} onChange={() => setStyle(item.id)} />
              <span className={`swatch ${item.id}`} aria-hidden="true" />
              {item.label}
            </label>
          ))}
        </fieldset>
        <Field label="Boshlanish sanasi" hint="Bo‘sh bo‘lsa, hozirdan.">
          <input type="date" value={starts} onChange={(event) => setStarts(event.target.value)} />
        </Field>
        <Field label="Tugash sanasi" hint="Bo‘sh bo‘lsa, muddatsiz.">
          <input type="date" value={ends} min={starts || undefined} onChange={(event) => setEnds(event.target.value)} />
        </Field>
        <SwitchRow label="Ilovada ko‘rinsin" checked={active} onChange={setActive} />
      </EditorForm>
    </Dialog>
  );
}
