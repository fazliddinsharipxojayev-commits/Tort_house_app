"use client";

import { useEffect, useState } from "react";
import {
  type Branch,
  type Category,
  type CloposBranch,
  type CloposCategory,
  type CloposItem,
  type Product,
  agoText,
  errorText,
  money,
  run,
  syncClopos,
} from "@/lib/admin";
import { db } from "@/lib/db";
import {
  Dialog,
  EditorForm,
  Empty,
  Field,
  Heading,
  Icon,
  Ready,
  SwitchRow,
  Thumb,
  useLoaded,
  useToast,
} from "@/components/ui";

type LinkedProduct = Pick<Product, "id" | "name" | "image_url" | "price" | "category_id" | "clopos_id" | "clopos_price">;

type Data = {
  branches: Branch[];
  categories: Category[];
  products: LinkedProduct[];
  connections: CloposBranch[];
  cloposCategories: CloposCategory[];
  items: CloposItem[];
};

/** Bitta so‘rov 1000 qatordan ortig‘ini bermaydi, shuning uchun bo‘lib o‘qiymiz. */
async function loadItems(): Promise<CloposItem[]> {
  const all: CloposItem[] = [];
  for (let from = 0; ; from += 1000) {
    const page = (await run(
      db()
        .from("clopos_items")
        .select("id, name, category_id, price, image_url, active, clopos_stock(branch_id, price, active, quantity)")
        .order("name")
        .order("id")
        .range(from, from + 999),
    )) as unknown as CloposItem[];
    all.push(...page);
    if (page.length < 1000) return all;
  }
}

const load = async (): Promise<Data> => {
  const [branches, categories, products, connections, cloposCategories, items] = await Promise.all([
    run(db().from("branches").select("*").order("sort_order")),
    run(db().from("categories").select("*").order("sort_order")),
    run(db().from("products").select("id, name, image_url, price, category_id, clopos_id, clopos_price").order("sort_order").order("name")),
    run(db().from("clopos_branches").select("*")),
    run(db().from("clopos_categories").select("*").order("name")),
    loadItems(),
  ]);
  return {
    branches: branches as unknown as Branch[],
    categories: categories as unknown as Category[],
    products: products as unknown as LinkedProduct[],
    connections: connections as unknown as CloposBranch[],
    cloposCategories: cloposCategories as unknown as CloposCategory[],
    items,
  };
};

const views = [
  { id: "linked", name: "Ilovadagi mahsulotlar" },
  { id: "missing", name: "Ilovada yo‘q" },
  { id: "categories", name: "Bo‘limlar" },
] as const;

type View = (typeof views)[number]["id"];

/** «Chortoq 7, Uychi 1»: qoldiq kiritilgan filiallar. */
function stockText(item: CloposItem, branches: Branch[]) {
  const parts = branches.flatMap((branch) => {
    const row = item.clopos_stock.find((stock) => stock.branch_id === branch.id);
    return row?.active && row.quantity !== null ? [`${branch.name} ${row.quantity}`] : [];
  });
  return parts.length ? `Qoldiq: ${parts.join(", ")}` : "Qoldiq kiritilmagan";
}

export function CloposSection() {
  const toast = useToast();
  const state = useLoaded<Data>(load);
  const { reload } = state;
  const [view, setView] = useState<View>("linked");
  const [search, setSearch] = useState("");
  const [working, setWorking] = useState("");
  const [connecting, setConnecting] = useState<Branch | null>(null);
  const [linking, setLinking] = useState<LinkedProduct | null>(null);
  const [adding, setAdding] = useState<CloposItem | null>(null);

  // Qoldiq fonda yangilanadi: ochiq turgan sahifa eskirib qolmasin.
  useEffect(() => {
    const timer = setInterval(() => {
      if (document.visibilityState === "visible") void reload();
    }, 60_000);
    return () => clearInterval(timer);
  }, [reload]);

  async function refresh(data: Data) {
    const problems: string[] = [];
    for (const branch of data.branches) {
      if (!data.connections.some((row) => row.branch_id === branch.id && row.enabled)) continue;
      setWorking(branch.name);
      const problem = await syncClopos(branch.id);
      if (problem) problems.push(`${branch.name}: ${problem}`);
    }
    setWorking("");
    await reload();
    toast(problems.length ? problems.join(" ") : "Clopos’dan yangilandi", problems.length > 0);
  }

  return (
    <>
      <Heading
        title="Clopos"
        hint="Clopos qoldig‘i har 2 daqiqada, narx va yangi mahsulotlar har 30 daqiqada sinxronlanadi. Mobil ilova ochiq turganda katalogni taxminan har daqiqada yangilaydi. “Hozir yangilash” sinxronlashni darhol boshlaydi; kassadagi ma’lumot o‘zgartirilmaydi."
      >
        {state.data && state.data.connections.length > 0 && (
          <button
            type="button"
            className="button primary"
            disabled={working !== ""}
            onClick={() => state.data && void refresh(state.data)}
          >
            <Icon name="refresh" size={18} /> {working ? `${working} yangilanmoqda…` : "Hozir yangilash"}
          </button>
        )}
      </Heading>
      <Ready state={state}>
        {(data) => (
          <>
            <section className="panel">
              <h2>Filiallarni ulash</h2>
              <ul className="rows clopos">
                {data.branches.map((branch) => (
                  <Connection
                    key={branch.id}
                    branch={branch}
                    connection={data.connections.find((row) => row.branch_id === branch.id)}
                    onEdit={() => setConnecting(branch)}
                  />
                ))}
              </ul>
            </section>

            {data.items.length > 0 && (
              <>
                <div className="toolbar spaced">
                  <div className="tabs" role="group" aria-label="Ko‘rinish">
                    {views.map((item) => (
                      <button
                        key={item.id}
                        type="button"
                        aria-pressed={view === item.id}
                        className={view === item.id ? "tab active" : "tab"}
                        onClick={() => setView(item.id)}
                      >
                        {item.name}
                      </button>
                    ))}
                  </div>
                  {view !== "categories" && (
                    <input
                      type="search"
                      className="search"
                      placeholder="Mahsulot nomi"
                      aria-label="Mahsulot qidirish"
                      value={search}
                      onChange={(event) => setSearch(event.target.value)}
                    />
                  )}
                </div>
                {view === "linked" && <LinkedList data={data} search={search} onLink={setLinking} />}
                {view === "missing" && <MissingList data={data} search={search} onAdd={setAdding} />}
                {view === "categories" && <CategoryList data={data} onChanged={reload} />}
              </>
            )}

            {connecting && (
              <ConnectionEditor
                branch={connecting}
                connections={data.connections}
                onClose={() => setConnecting(null)}
                onSaved={async (text) => {
                  toast(text);
                  await reload();
                }}
                onFailed={reload}
              />
            )}
            {linking && (
              <LinkEditor
                product={linking}
                data={data}
                onClose={() => setLinking(null)}
                onSaved={async (text) => {
                  toast(text);
                  await reload();
                }}
              />
            )}
            {adding && (
              <AddEditor
                item={adding}
                data={data}
                onClose={() => setAdding(null)}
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

// ------------------------------------------------------------------ ulanish

function Connection({
  branch,
  connection,
  onEdit,
}: {
  branch: Branch;
  connection: CloposBranch | undefined;
  onEdit: () => void;
}) {
  const [badge, kind] = !connection
    ? ["Ulanmagan", ""]
    : connection.last_error
      ? ["Xato", "cancelled"]
      : connection.stock_at
        ? ["Ulangan", "delivered"]
        : ["Kutilmoqda", ""];
  return (
    <li>
      <b>{branch.name}</b>
      <span className={connection?.last_error ? "problem" : "muted"}>
        {!connection
          ? "Kalit kiritilmagan, narx va qoldiq qo‘lda yoziladi."
          : connection.last_error ||
            (!connection.stock_at
              ? "Birinchi yangilanish kutilmoqda."
              : connection.stock_count === 0
                ? `Narxlar keldi, ${agoText(connection.stock_at)} tekshirildi. Clopos’da bu filial uchun qoldiq soni hozir kiritilmagan, shuning uchun hamma mahsulot «bor» deb turibdi.`
                : `Qoldiq ${agoText(connection.stock_at)} yangilandi${connection.stock_count ? `, ${connection.stock_count} ta mahsulot sanalgan` : ""}.`)}
      </span>
      <span className={`badge ${kind}`}>{badge}</span>
      <button type="button" className={connection ? "button small" : "button small primary"} onClick={onEdit}>
        {connection ? "O‘zgartirish" : "Kalitni kiritish"}
      </button>
    </li>
  );
}

/** Clopos’ning o‘zidagi filial raqamlari (1 — «Main», ya’ni Uychi). */
const venues: Record<string, string> = { uychi: "1", chortoq: "2", yangiqorgon: "3", uchqorgon: "4" };

function ConnectionEditor({
  branch,
  connections,
  onClose,
  onSaved,
  onFailed,
}: {
  branch: Branch;
  connections: CloposBranch[];
  onClose: () => void;
  onSaved: (text: string) => Promise<void>;
  onFailed: () => Promise<void>;
}) {
  const current = connections.find((row) => row.branch_id === branch.id);
  // Brend to‘rtala filialda bitta: ikkinchi filialdan boshlab o‘zi yoziladi.
  const sample = current ?? connections[0];
  const [brand, setBrand] = useState(sample?.brand ?? "");
  const [clientId, setClientId] = useState(current?.client_id ?? "");
  const [secret, setSecret] = useState("");
  const [venue, setVenue] = useState(current ? String(current.venue_id) : (venues[branch.id] ?? ""));
  const [integrator, setIntegrator] = useState(sample?.integrator_id ?? "");
  const [openApiClientId, setOpenApiClientId] = useState(
    current?.open_api_client_id ?? connections.find((row) => row.open_api_client_id)?.open_api_client_id ?? "",
  );
  const [openApiSecret, setOpenApiSecret] = useState("");
  const [installationId, setInstallationId] = useState(current?.open_api_installation_id ?? "");

  async function save() {
    if (!brand.trim()) return "Clopos brendini yozing.";
    if (!clientId.trim()) return "Client ID’ni yozing.";
    if (!secret.trim() && !current) return "Client Secret’ni yozing.";
    if (!/^\d{1,6}$/.test(venue.trim()) || Number(venue) < 1) return "Venue ID raqam bo‘lsin, masalan 2.";
    const openApiConfigured = Boolean(openApiClientId.trim() || openApiSecret.trim() || installationId.trim());
    if (openApiConfigured) {
      if (!openApiClientId.trim()) return "Open API App Client ID’ni yozing.";
      if (!/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(installationId.trim())) {
        return "Open API Installation ID UUID formatida bo‘lsin.";
      }
      const hasAppSecret = connections.some(
        (row) => row.open_api_client_id === openApiClientId.trim() && row.open_api_installation_id,
      );
      if (!openApiSecret.trim() && !hasAppSecret) return "Open API App Client Secret’ni yozing.";
    }
    const { error } = await db().rpc("clopos_save_branch", {
      target_branch: branch.id,
      brand: brand.trim(),
      client_id: clientId.trim(),
      client_secret: secret.trim(),
      venue_id: Number(venue),
      integrator_id: integrator.trim(),
      open_api_client_id: openApiClientId.trim(),
      open_api_client_secret: openApiSecret.trim(),
      open_api_installation_id: installationId.trim(),
    });
    if (error) throw error;
    const problem = await syncClopos(branch.id);
    if (problem) {
      await onFailed();
      return problem;
    }
    await onSaved(`${branch.name} Clopos’ga ulandi`);
  }

  return (
    <Dialog title={`${branch.name}: Clopos kaliti`} onClose={onClose}>
      <EditorForm
        onSave={save}
        onClose={onClose}
        saveLabel="Saqlash va tekshirish"
        busyLabel="Clopos tekshirilmoqda…"
        onDelete={
          current
            ? async () => {
                const { error } = await db().rpc("clopos_remove_branch", { target_branch: branch.id });
                if (error) throw error;
                await onSaved(`${branch.name} Clopos’dan uzildi`);
              }
            : undefined
        }
        deleteLabel="Clopos’dan uzish"
        deleteQuestion="Filial uzilsinmi?"
      >
        <Field label="Brend" hint="Hamma filialda bir xil.">
          <input value={brand} onChange={(event) => setBrand(event.target.value)} autoCapitalize="none" autoComplete="off" spellCheck={false} />
        </Field>
        <Field label="Venue ID" hint="Filialning Clopos’dagi raqami.">
          <input inputMode="numeric" value={venue} onChange={(event) => setVenue(event.target.value)} autoComplete="off" />
        </Field>
        <Field label="Client ID" full>
          <input value={clientId} onChange={(event) => setClientId(event.target.value)} autoCapitalize="none" autoComplete="off" spellCheck={false} />
        </Field>
        <Field
          label="Client Secret"
          hint={current ? "Bo‘sh qoldirsangiz, avvalgisi saqlanadi." : "Saqlangach hech kimga, sizga ham ko‘rsatilmaydi."}
          full
        >
          <input type="password" value={secret} onChange={(event) => setSecret(event.target.value)} autoComplete="new-password" />
        </Field>
        <Field label="Integrator ID" hint="Clopos sizga bergan bo‘lsagina yozing, aks holda bo‘sh qoldiring." full>
          <input value={integrator} onChange={(event) => setIntegrator(event.target.value)} autoCapitalize="none" autoComplete="off" spellCheck={false} />
        </Field>
        <Field
          label="Open API App Client ID (qoldiq)"
          hint="Developer Portal’dagi ilova Client ID’si. Boshqa filialga kiritilgan ayni ID’dan foydalanishingiz mumkin."
          full
        >
          <input value={openApiClientId} onChange={(event) => setOpenApiClientId(event.target.value)} autoCapitalize="none" autoComplete="off" spellCheck={false} />
        </Field>
        <Field
          label="Open API App Client Secret"
          hint={current?.open_api_installation_id ? "Bo‘sh qoldirsangiz, saqlangan yoki shu App ID bilan oldin saqlangan kalit ishlatiladi." : "Developer Portal’dan olingan App Secret. Saqlangach ko‘rsatilmaydi."}
          full
        >
          <input type="password" value={openApiSecret} onChange={(event) => setOpenApiSecret(event.target.value)} autoComplete="new-password" />
        </Field>
        <Field
          label="Open API Installation ID"
          hint="Developer Portal → Installations’dan oling. Ilova shu filial/brandga o‘rnatilgan bo‘lishi va inventory.stock:read ruxsati berilishi kerak."
          full
        >
          <input value={installationId} onChange={(event) => setInstallationId(event.target.value)} autoCapitalize="none" autoComplete="off" spellCheck={false} />
        </Field>
      </EditorForm>
    </Dialog>
  );
}

// -------------------------------------------------------------- mahsulotlar

function matches(words: string, ...names: (string | undefined)[]) {
  return !words || names.some((name) => name?.toLowerCase().includes(words));
}

function LinkedList({
  data,
  search,
  onLink,
}: {
  data: Data;
  search: string;
  onLink: (product: LinkedProduct) => void;
}) {
  const words = search.trim().toLowerCase();
  const items = new Map(data.items.map((item) => [item.id, item]));
  const rows = data.products
    .map((product) => ({ product, item: product.clopos_id === null ? undefined : items.get(product.clopos_id) }))
    .filter(({ product, item }) => matches(words, product.name, item?.name));
  const free = rows.filter(({ item }) => !item).length;
  if (rows.length === 0) return <Empty title="Mahsulot topilmadi" />;
  return (
    <>
      <p className="muted note">
        {free === 0
          ? "Hamma mahsulot Clopos bilan bog‘langan."
          : `${free} ta mahsulot bog‘lanmagan: ularning narxi va qoldig‘i Clopos’dan kelmaydi.`}
      </p>
      <ul className="list">
        {[...rows].sort((a, b) => Number(!!a.item) - Number(!!b.item)).map(({ product, item }) => (
          <li key={product.id} className="item">
            <Thumb src={product.image_url} />
            <div className="item-text">
              <b className="item-name">{product.name}</b>
              {item ? (
                <>
                  <span className="muted">
                    Clopos’da «{item.name}», {money(item.price)}
                    {product.clopos_price ? "" : `. Ilovada o‘z narxi: ${money(product.price)}`}
                    {item.active ? "" : ". Clopos’da o‘chirilgan"}
                  </span>
                  <span className="muted">{stockText(item, data.branches)}</span>
                </>
              ) : (
                <span className="muted">Bog‘lanmagan, {money(product.price)}</span>
              )}
            </div>
            <div className="item-actions">
              <button type="button" className="button small" onClick={() => onLink(product)}>
                {item ? "O‘zgartirish" : "Bog‘lash"}
              </button>
            </div>
          </li>
        ))}
      </ul>
    </>
  );
}

function LinkEditor({
  product,
  data,
  onClose,
  onSaved,
}: {
  product: LinkedProduct;
  data: Data;
  onClose: () => void;
  onSaved: (text: string) => Promise<void>;
}) {
  const [search, setSearch] = useState("");
  const [chosen, setChosen] = useState<number | null>(product.clopos_id);
  const [usePrice, setUsePrice] = useState(product.clopos_price);
  const words = search.trim().toLowerCase();
  const taken = new Set(data.products.flatMap((row) => (row.clopos_id !== null && row.id !== product.id ? [row.clopos_id] : [])));
  const names = new Map(data.cloposCategories.map((row) => [row.id, row.name]));
  const found = data.items.filter(
    (item) => item.id === chosen || (words.length > 1 && !taken.has(item.id) && matches(words, item.name)),
  );

  async function link(item: number | null) {
    const { error } = await db().rpc("clopos_link", { target_product: product.id, item, use_price: usePrice });
    if (error) throw error;
  }

  return (
    <Dialog title={product.name} onClose={onClose}>
      <EditorForm
        onClose={onClose}
        onSave={async () => {
          if (chosen === null) return "Clopos’dagi mahsulotni tanlang.";
          await link(chosen);
          await onSaved(`${product.name}: Clopos bilan bog‘landi`);
        }}
        onDelete={
          product.clopos_id === null
            ? undefined
            : async () => {
                await link(null);
                await onSaved(`${product.name}: bog‘lanish uzildi`);
              }
        }
        deleteLabel="Bog‘lanishni uzish"
        deleteQuestion="Narx va qoldiqni qo‘lda yozasizmi?"
      >
        <Field label="Clopos’dagi nomini qidiring" full>
          <input type="search" value={search} onChange={(event) => setSearch(event.target.value)} placeholder="Kamida 2 ta harf" />
        </Field>
        <fieldset className="full choices">
          <legend className="sr-only">Clopos’dagi mahsulot</legend>
          {found.slice(0, 30).map((item) => (
            <label key={item.id}>
              <input type="radio" name="clopos-item" checked={chosen === item.id} onChange={() => setChosen(item.id)} />
              <span>
                <b>{item.name}</b>
                <small>
                  {[names.get(item.category_id ?? 0), money(item.price), stockText(item, data.branches)].filter(Boolean).join(", ")}
                </small>
              </span>
            </label>
          ))}
          {found.length === 0 && (
            <p className="muted">{words.length > 1 ? "Bunday nom topilmadi." : "Nomini yozing, mos mahsulotlar shu yerda chiqadi."}</p>
          )}
          {found.length > 30 && <p className="muted">Yana {found.length - 30} ta bor. Nomini to‘liqroq yozing.</p>}
        </fieldset>
        <SwitchRow
          label="Narx Clopos’dan olinsin"
          hint="O‘chirilsa, ilovadagi narxni o‘zingiz yozasiz, qoldiq esa baribir Clopos’dan keladi."
          checked={usePrice}
          onChange={setUsePrice}
        />
      </EditorForm>
    </Dialog>
  );
}

function MissingList({
  data,
  search,
  onAdd,
}: {
  data: Data;
  search: string;
  onAdd: (item: CloposItem) => void;
}) {
  const words = search.trim().toLowerCase();
  const linked = new Set(data.products.map((product) => product.clopos_id));
  const names = new Map(data.cloposCategories.map((row) => [row.id, row.name]));
  const rows = data.items.filter(
    (item) => item.active && !linked.has(item.id) && matches(words, item.name, names.get(item.category_id ?? 0)),
  );
  if (rows.length === 0) return <Empty title="Mahsulot topilmadi" hint="Clopos’dagi hamma mahsulot ilovada bor yoki nomi boshqacha yozilgan." />;
  return (
    <>
      <ul className="list">
        {rows.slice(0, 100).map((item) => (
          <li key={item.id} className="item">
            <Thumb src={item.image_url} />
            <div className="item-text">
              <b className="item-name">{item.name}</b>
              <span className="muted">{[names.get(item.category_id ?? 0), money(item.price)].filter(Boolean).join(", ")}</span>
              <span className="muted">{stockText(item, data.branches)}</span>
            </div>
            <div className="item-actions">
              <button type="button" className="button small" onClick={() => onAdd(item)}>
                <Icon name="plus" size={16} /> Ilovaga qo‘shish
              </button>
            </div>
          </li>
        ))}
      </ul>
      {rows.length > 100 && <p className="muted note">Yana {rows.length - 100} ta bor. Nomi yoki bo‘limi bo‘yicha qidiring.</p>}
    </>
  );
}

function AddEditor({
  item,
  data,
  onClose,
  onSaved,
}: {
  item: CloposItem;
  data: Data;
  onClose: () => void;
  onSaved: (text: string) => Promise<void>;
}) {
  const mapped = data.cloposCategories.find((row) => row.id === item.category_id)?.app_category_id;
  const [category, setCategory] = useState(mapped ?? data.categories[0]?.id ?? "");
  return (
    <Dialog title={item.name} onClose={onClose}>
      <EditorForm
        saveLabel="Ilovaga qo‘shish"
        onClose={onClose}
        onSave={async () => {
          const { error } = await db().rpc("clopos_add_item", { item: item.id, app_category: category });
          if (error) throw error;
          await onSaved(item.image_url ? `${item.name} ilovaga qo‘shildi` : `${item.name} qo‘shildi. Rasm qo‘ysangiz, ilovada ko‘rinadi`);
        }}
      >
        <Field
          label="Ilovadagi kategoriya"
          hint={
            item.image_url
              ? "Nomi, rasmi va tavsifini keyin «Mahsulotlar» bo‘limida o‘zgartirasiz."
              : "Clopos’da rasmi yo‘q. «Mahsulotlar» bo‘limida rasm qo‘yib, ko‘rinishini yoqing."
          }
          full
        >
          <select value={category} onChange={(event) => setCategory(event.target.value)}>
            {data.categories.map((row) => <option key={row.id} value={row.id}>{row.name}</option>)}
          </select>
        </Field>
      </EditorForm>
    </Dialog>
  );
}

// ------------------------------------------------------------------ bo‘limlar

function CategoryList({ data, onChanged }: { data: Data; onChanged: () => Promise<void> }) {
  const toast = useToast();
  const [busy, setBusy] = useState(0);
  const counts = new Map<number, number>();
  for (const item of data.items) {
    if (item.active && item.category_id !== null) counts.set(item.category_id, (counts.get(item.category_id) ?? 0) + 1);
  }

  async function change(row: CloposCategory, values: { app?: string; counted?: boolean }) {
    setBusy(row.id);
    try {
      const { data: added, error } = await db().rpc("clopos_map_category", {
        target: row.id,
        app_category: values.app ?? row.app_category_id ?? "",
        is_counted: values.counted ?? row.counted,
      });
      if (error) throw error;
      toast(Number(added) > 0 ? `${row.name}: ${added} ta mahsulot qo‘shildi` : `${row.name}: saqlandi`);
      await onChanged();
    } catch (failure) {
      toast(errorText(failure), true);
    } finally {
      setBusy(0);
    }
  }

  return (
    <>
      <p className="muted note">
        Clopos bo‘limlari ilova kategoriyalariga avtomatik qo‘shilmaydi. Ilovada shu nomdagi kategoriya yarating;
        «Hozir yangilash»da mos Clopos mahsulotlari unga qo‘shiladi. Boshqa bo‘limlar «Ilovada yo‘q» qoladi.
        Mahsulot filialda mavjud bo‘lsa ko‘rinadi; rasmi yo‘q mahsulot rasm qo‘ygach ko‘rsatiladi.
      </p>
      <ul className="list">
        {data.cloposCategories
          .filter((row) => counts.has(row.id) || row.app_category_id)
          .map((row) => (
            <li key={row.id} className="item mapping">
              <div className="item-text">
                <b className="item-name">{row.name}</b>
                <span className="muted">{counts.get(row.id) ?? 0} ta mahsulot</span>
              </div>
              <select
                aria-label={`${row.name}: ilovadagi kategoriya`}
                value={row.app_category_id ?? ""}
                disabled={busy !== 0}
                onChange={(event) => void change(row, { app: event.target.value })}
              >
                <option value="">O‘zi qo‘shilmasin</option>
                {data.categories.map((item) => <option key={item.id} value={item.id}>{item.name}</option>)}
              </select>
              <select
                aria-label={`${row.name}: qoldiq hisobi`}
                value={row.counted ? "yes" : "no"}
                disabled={busy !== 0}
                onChange={(event) => void change(row, { counted: event.target.value === "yes" })}
              >
                <option value="yes">Donalab sanaladi</option>
                <option value="no">Joyida tayyorlanadi</option>
              </select>
            </li>
          ))}
      </ul>
      <p className="muted note">
        «Donalab sanaladi»: qoldiq 0 bo‘lsa yoki kiritilmagan bo‘lsa, filialda ko‘rinmaydi. «Joyida tayyorlanadi»:
        kofe va choy kabi, faqat qoldig‘iga 0 qo‘yilsa ko‘rinmaydi.
      </p>
    </>
  );
}
