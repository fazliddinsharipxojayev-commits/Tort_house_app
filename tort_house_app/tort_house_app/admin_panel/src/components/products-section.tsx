"use client";

import { useMemo, useState } from "react";
import {
  type Availability,
  type Branch,
  type Category,
  type Product,
  errorText,
  makeId,
  money,
  run,
  saveOrder,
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

type Data = {
  products: Product[];
  categories: Category[];
  branches: Branch[];
  /** Clopos’dan qoldig‘i kelib turgan filiallar. */
  synced: Set<string>;
};

const tags = ["Yangi", "Ommabop", "Bestseller"];

const load = async (): Promise<Data> => {
  const [products, categories, branches, clopos] = await Promise.all([
    run(db().from("products").select("*, product_branch_availability(*)").order("sort_order").order("name")),
    run(db().from("categories").select("*").order("sort_order")),
    run(db().from("branches").select("*").order("sort_order")),
    run(db().from("clopos_branches").select("branch_id, menu_at, stock_at").eq("enabled", true)),
  ]);
  return {
    products: products as unknown as Product[],
    categories: categories as unknown as Category[],
    branches: branches as unknown as Branch[],
    synced: new Set(
      (clopos as { branch_id: string; menu_at: string | null; stock_at: string | null }[]).flatMap((row) =>
        row.menu_at && row.stock_at ? [row.branch_id] : [],
      ),
    ),
  };
};

function rowFor(product: Product, branchId: string): Availability | undefined {
  return product.product_branch_availability.find((row) => row.branch_id === branchId);
}

/**
 * Oldindan buyurtma qilinmaydigan mahsulot filialda bor-yo‘qligini Clopos hal qiladi.
 * Tortlar esa buyurtmaga tayyorlanadi, ularning filialini egasi tanlaydi.
 */
function fromClopos(data: Data, product: Pick<Product, "clopos_id" | "category_id"> | null, branchId: string) {
  return (
    product != null &&
    product.clopos_id !== null &&
    data.synced.has(branchId) &&
    data.categories.find((item) => item.id === product.category_id)?.lead_days === 0
  );
}

export function ProductsSection() {
  const toast = useToast();
  const state = useLoaded<Data>(load);
  const { setData, reload } = state;
  const [category, setCategory] = useState("");
  const [search, setSearch] = useState("");
  const [editing, setEditing] = useState<Product | "new" | null>(null);

  function patch(id: string, change: (product: Product) => Product) {
    setData((data) => ({
      ...data,
      products: data.products.map((item) => (item.id === id ? change(item) : item)),
    }));
  }

  async function toggleBranch(product: Product, branch: Branch) {
    const before = rowFor(product, branch.id);
    const next: Availability = {
      product_id: product.id,
      branch_id: branch.id,
      price_override: before?.price_override ?? null,
      in_stock: !before?.in_stock,
      quantity: before?.quantity ?? null,
    };
    const apply = (row: Availability | undefined) =>
      patch(product.id, (item) => ({
        ...item,
        product_branch_availability: [
          ...item.product_branch_availability.filter((old) => old.branch_id !== branch.id),
          ...(row ? [row] : []),
        ],
      }));
    apply(next);
    try {
      await run(
        db()
          .from("product_branch_availability")
          .upsert(
            { product_id: next.product_id, branch_id: next.branch_id, in_stock: next.in_stock },
            { onConflict: "product_id,branch_id" },
          )
          .select("product_id"),
      );
      toast(`${product.name}: ${branch.name} filialida ${next.in_stock ? "ko‘rinadi" : "ko‘rinmaydi"}`);
    } catch (error) {
      apply(before);
      toast(errorText(error), true);
    }
  }

  async function toggleActive(product: Product) {
    patch(product.id, (item) => ({ ...item, active: !product.active }));
    try {
      await run(db().from("products").update({ active: !product.active }).eq("id", product.id).select("id"));
      toast(`${product.name}: ${product.active ? "ilovadan yashirildi" : "ilovada ko‘rinadi"}`);
    } catch (error) {
      patch(product.id, (item) => ({ ...item, active: product.active }));
      toast(errorText(error), true);
    }
  }

  async function move(visible: Product[], from: number, to: number) {
    if (!state.data) return;
    // Filtr yoqilgan bo‘lsa ham umumiy tartib saqlanadi: faqat shu ikkisi o‘rin almashadi.
    const all = state.data.products;
    const a = all.findIndex((item) => item.id === visible[from].id);
    const b = all.findIndex((item) => item.id === visible[to].id);
    const reordered = all.map((item, index) => (index === a ? all[b] : index === b ? all[a] : item));
    setData((data) => ({ ...data, products: reordered.map((item, index) => ({ ...item, sort_order: index })) }));
    try {
      await saveOrder("products", reordered);
    } catch (error) {
      toast(errorText(error), true);
      await reload();
    }
  }

  return (
    <>
      <Heading title="Mahsulotlar" hint="Filial nomini bosing: yoqilgan filialda mahsulot ilovada ko‘rinadi, o‘chirilganida ko‘rinmaydi. Clopos bilan bog‘langan tayyor mahsulotlar qoldig‘iga qarab o‘zi yonadi va o‘chadi.">
        <button type="button" className="button primary" onClick={() => setEditing("new")} disabled={!state.data}>
          <Icon name="plus" size={18} /> Mahsulot qo‘shish
        </button>
      </Heading>
      <Ready state={state}>
        {(data) => {
          const words = search.trim().toLowerCase();
          const visible = data.products.filter(
            (item) =>
              (!category || item.category_id === category) &&
              (!words || item.name.toLowerCase().includes(words)),
          );
          return (
            <>
              <div className="toolbar">
                <div className="tabs" role="group" aria-label="Kategoriya">
                  {[{ id: "", name: "Hammasi" }, ...data.categories].map((item) => (
                    <button
                      key={item.id}
                      type="button"
                      aria-pressed={category === item.id}
                      className={category === item.id ? "tab active" : "tab"}
                      onClick={() => setCategory(item.id)}
                    >
                      {item.name}
                    </button>
                  ))}
                </div>
                <input
                  type="search"
                  className="search"
                  placeholder="Mahsulot nomi"
                  aria-label="Mahsulot qidirish"
                  value={search}
                  onChange={(event) => setSearch(event.target.value)}
                />
              </div>
              {visible.length === 0 ? (
                <Empty title="Mahsulot topilmadi" hint="Boshqa kategoriyani tanlang yoki yangi mahsulot qo‘shing." />
              ) : (
                <ul className="list">
                  {visible.map((product, index) => (
                    <li key={product.id} className={product.active ? "item" : "item off"}>
                      <Thumb src={product.image_url} />
                      <div className="item-text">
                        <button type="button" className="item-title" onClick={() => setEditing(product)}>
                          {product.name}
                        </button>
                        <span className="muted">
                          {money(product.price)}
                          {product.tag ? `, ${product.tag}` : ""}
                          {product.active ? "" : ", yashirilgan"}
                        </span>
                        <span className="chips" role="group" aria-label={`${product.name}: filiallar`}>
                          {data.branches.map((branch) => {
                            const row = rowFor(product, branch.id);
                            const quantity = row?.quantity ?? null;
                            if (fromClopos(data, product, branch.id)) {
                              return (
                                <span key={branch.id} className={row?.in_stock ? "chip on" : "chip"} title="Clopos’dagi qoldiq bo‘yicha">
                                  {branch.name}
                                  {quantity !== null && <small>{quantity} ta</small>}
                                  {row?.in_stock && row.price_override !== null && <small>{money(row.price_override)}</small>}
                                </span>
                              );
                            }
                            return (
                              <button
                                key={branch.id}
                                type="button"
                                className="chip"
                                aria-pressed={!!row?.in_stock}
                                onClick={() => void toggleBranch(product, branch)}
                              >
                                {branch.name}
                                {quantity !== null && quantity > 0 && <small>{quantity} ta bor</small>}
                                {row?.in_stock && row.price_override !== null && (
                                  <small>{money(row.price_override)}</small>
                                )}
                              </button>
                            );
                          })}
                        </span>
                      </div>
                      <div className="item-actions">
                        <Switch checked={product.active} onChange={() => void toggleActive(product)} label={`${product.name} ilovada ko‘rinsin`} />
                        {!words && <MoveButtons index={index} count={visible.length} onMove={(to) => void move(visible, index, to)} />}
                        <button type="button" className="icon-button" aria-label={`${product.name}: tahrirlash`} title="Tahrirlash" onClick={() => setEditing(product)}>
                          <Icon name="edit" size={18} />
                        </button>
                      </div>
                    </li>
                  ))}
                </ul>
              )}
              {editing && (
                <ProductEditor
                  product={editing === "new" ? null : editing}
                  data={data}
                  category={category}
                  onClose={() => setEditing(null)}
                  onSaved={async (text) => {
                    toast(text);
                    await reload();
                  }}
                />
              )}
            </>
          );
        }}
      </Ready>
    </>
  );
}

function ProductEditor({
  product,
  data,
  category,
  onClose,
  onSaved,
}: {
  product: Product | null;
  data: Data;
  category: string;
  onClose: () => void;
  onSaved: (text: string) => Promise<void>;
}) {
  // Rasm yuklanib, saqlash yiqilsa, qayta bosganda yangi ID va yangi rasm yaratilmaydi.
  const [id] = useState(() => product?.id ?? "");
  const [name, setName] = useState(product?.name ?? "");
  const [categoryId, setCategoryId] = useState(product?.category_id ?? (category || data.categories[0]?.id || ""));
  const [price, setPrice] = useState(product ? String(product.price) : "");
  const [description, setDescription] = useState(product?.description ?? "");
  const [ingredients, setIngredients] = useState(product?.ingredients ?? "");
  const [allergens, setAllergens] = useState(product?.allergens ?? "");
  const [tag, setTag] = useState(product?.tag ?? "");
  const [active, setActive] = useState(product?.active ?? true);
  const [image, setImage] = useState(product?.image_url ?? "");
  const [file, setFile] = useState<File | null>(null);
  const [rows, setRows] = useState(() =>
    data.branches.map((branch) => {
      const row = product ? rowFor(product, branch.id) : undefined;
      return {
        branch,
        in_stock: product ? !!row?.in_stock : true,
        price: row?.price_override == null ? "" : String(row.price_override),
      };
    }),
  );
  const cloposPrice = !!product && product.clopos_id !== null && product.clopos_price && data.synced.size > 0;
  const tagOptions = useMemo(
    () => (product?.tag && !tags.includes(product.tag) ? [product.tag, ...tags] : tags),
    [product],
  );

  function setRow(branchId: string, change: Partial<{ in_stock: boolean; price: string }>) {
    setRows((all) => all.map((row) => (row.branch.id === branchId ? { ...row, ...change } : row)));
  }

  async function save() {
    const cost = toAmount(price);
    if (!name.trim()) return "Mahsulot nomini yozing.";
    if (!categoryId) return "Avval «Kategoriyalar» bo‘limida kategoriya qo‘shing.";
    if (!cost) return "Narxni so‘mda yozing, masalan 34000.";
    if (rows.some((row) => row.price && !toAmount(row.price))) return "Filial narxi noto‘g‘ri yozilgan.";
    if (!image && !file) return "Mahsulot rasmini tanlang.";

    let imageUrl = image;
    if (file) {
      imageUrl = await uploadImage("products", file, { maxWidth: 1200 });
      setImage(imageUrl);
      setFile(null);
    }
    const values = {
      name: name.trim(),
      category_id: categoryId,
      price: cost,
      description: description.trim(),
      ingredients: ingredients.trim(),
      allergens: allergens.trim(),
      tag: tag || null,
      active,
      image_url: imageUrl,
    };
    const productId = id || makeId(name);
    if (id) {
      await run(db().from("products").update(values).eq("id", id).select("id"));
    } else {
      await run(
        db()
          .from("products")
          .insert({ ...values, id: productId, sort_order: data.products.length })
          .select("id"),
      );
    }
    try {
      const { error } = await db().rpc("set_product_branches", {
        target_product: productId,
        rows: rows.map((row) => ({
          branch_id: row.branch.id,
          in_stock: row.in_stock,
          price_override: toAmount(row.price) || null,
        })),
      });
      if (error) throw error;
    } catch (error) {
      // Yangi mahsulot filialsiz yarim holatda qolmasin.
      if (!id) await db().from("products").delete().eq("id", productId);
      throw error;
    }
    await onSaved(id ? "Mahsulot saqlandi" : "Mahsulot qo‘shildi");
  }

  return (
    <Dialog title={product ? "Mahsulotni tahrirlash" : "Yangi mahsulot"} onClose={onClose}>
      <EditorForm
        onSave={save}
        onClose={onClose}
        onDelete={
          product
            ? async () => {
                await run(db().from("products").delete().eq("id", product.id).select("id"));
                await onSaved("Mahsulot o‘chirildi");
              }
            : undefined
        }
        deleteQuestion="Butunlay o‘chirilsinmi?"
      >
        <ImageField label="Rasm" hint="JPG yoki PNG. Yorug‘ joyda, yaqindan olingan rasm yaxshi chiqadi." value={image} file={file} onFile={setFile} />
        <Field label="Nomi" full>
          <input value={name} onChange={(event) => setName(event.target.value)} maxLength={80} required />
        </Field>
        <Field label="Kategoriya">
          <select value={categoryId} onChange={(event) => setCategoryId(event.target.value)}>
            {data.categories.map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}
          </select>
        </Field>
        <Field label="Narxi, so‘m" hint={cloposPrice ? "Clopos’dan keladi, kassada o‘zgartiring." : undefined}>
          <input inputMode="numeric" value={price} onChange={(event) => setPrice(event.target.value)} placeholder="34000" required disabled={cloposPrice} />
        </Field>
        <Field label="Tavsif" full>
          <textarea rows={2} value={description} onChange={(event) => setDescription(event.target.value)} maxLength={400} />
        </Field>
        <Field label="Tarkibi">
          <input value={ingredients} onChange={(event) => setIngredients(event.target.value)} placeholder="un, tuxum, qaymoq" maxLength={300} />
        </Field>
        <Field label="Allergenlar">
          <input value={allergens} onChange={(event) => setAllergens(event.target.value)} placeholder="gluten, sut" maxLength={200} />
        </Field>
        <Field label="Belgisi" hint="Rasm ustida kichik yozuv bo‘lib turadi.">
          <select value={tag} onChange={(event) => setTag(event.target.value)}>
            <option value="">Belgisiz</option>
            {tagOptions.map((item) => <option key={item} value={item}>{item}</option>)}
          </select>
        </Field>
        <fieldset className="full branch-rows">
          <legend>Qaysi filialda bor</legend>
          <p className="muted">
            {cloposPrice ? "Filial narxi ham Clopos’dan keladi." : "Narx yozilmasa, umumiy narx amal qiladi."}
          </p>
          {rows.map((row) => (
            <div key={row.branch.id}>
              <Switch checked={row.in_stock} disabled={fromClopos(data, product, row.branch.id)} onChange={(value) => setRow(row.branch.id, { in_stock: value })} label={`${row.branch.name} filialida bor`} />
              <span>{row.branch.name}</span>
              <input
                inputMode="numeric"
                aria-label={`${row.branch.name}: shu filial narxi`}
                placeholder={toAmount(price) ? String(toAmount(price)) : "Umumiy narx"}
                value={row.price}
                disabled={!row.in_stock || cloposPrice}
                onChange={(event) => setRow(row.branch.id, { price: event.target.value })}
              />
            </div>
          ))}
        </fieldset>
        <SwitchRow label="Ilovada ko‘rinsin" checked={active} onChange={setActive} />
      </EditorForm>
    </Dialog>
  );
}

/** «34 000» → 34000. Noto‘g‘ri yozilgan bo‘lsa 0. */
function toAmount(value: string) {
  const digits = value.replace(/[\s.,]/g, "");
  return /^\d{1,9}$/.test(digits) ? Number(digits) : 0;
}
