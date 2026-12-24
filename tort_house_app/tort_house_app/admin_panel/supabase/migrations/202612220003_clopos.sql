-- Clopos bilan doimiy ulanish.
-- Clopos asosiy manba: narx va qoldiq u yerdan keladi, ilova bazasi faqat nusxasi.
-- clopos-sync funksiyasi qoldiqni har 2 daqiqada, narx va menyuni har 30 daqiqada yangilaydi.

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

-- ------------------------------------------------------------------ jadvallar

create table public.clopos_branches (
  branch_id text primary key references public.branches (id) on delete cascade,
  brand text not null,
  client_id text not null,
  venue_id integer not null check (venue_id > 0),
  integrator_id text not null default '',
  enabled boolean not null default true,
  stock_at timestamptz,
  menu_at timestamptz,
  last_error text not null default '',
  error_at timestamptz
);

-- Vaqtinchalik kirish belgisi: panelga ham ko‘rinmaydi.
create table private.clopos_tokens (
  branch_id text primary key references public.clopos_branches (branch_id) on delete cascade,
  token text not null,
  expires_at timestamptz not null
);

create table public.clopos_categories (
  id integer primary key,
  name text not null,
  -- Tanlansa, shu bo‘limdagi mahsulotlar ilovaga o‘zi qo‘shilib boradi.
  app_category_id text references public.categories (id) on delete set null,
  -- true: donalab sanaladi (pirojnik, suv), qoldiq kiritilmagan bo‘lsa yo‘q deb hisoblanadi.
  -- false: joyida tayyorlanadi (kofe, choy), faqat qoldig‘i 0 bo‘lsa yo‘q.
  counted boolean not null default true
);

create table public.clopos_items (
  id integer primary key,
  name text not null,
  category_id integer references public.clopos_categories (id) on delete set null,
  price integer not null default 0,
  image_url text not null default '',
  active boolean not null default true,
  -- Egasi ilovadan o‘chirgan mahsulot qaytadan o‘zi qo‘shilib qolmasin.
  ignored boolean not null default false
);

create table public.clopos_stock (
  branch_id text not null references public.clopos_branches (branch_id) on delete cascade,
  item_id integer not null references public.clopos_items (id) on delete cascade,
  price integer not null default 0,
  active boolean not null default true,
  -- null: Clopos’da qoldiq kiritilmagan.
  quantity integer,
  primary key (branch_id, item_id)
);
create index clopos_stock_item_idx on public.clopos_stock (item_id);

alter table public.products
  add column clopos_id integer references public.clopos_items (id) on delete set null,
  add column clopos_price boolean not null default true;
create index products_clopos_idx on public.products (clopos_id) where clopos_id is not null;

alter table public.product_branch_availability add column quantity integer;

-- Birinchi yuklanishda nomi bo‘yicha bog‘lanadigan mahsulotlar.
-- sure = false: nomi aniq bir xil emas, narxi ham teng bo‘lsagina bog‘lanadi.
create table private.clopos_seeds (
  product_id text not null references public.products (id) on delete cascade,
  clopos_name text not null,
  sure boolean not null default true,
  primary key (product_id, clopos_name)
);

insert into private.clopos_seeds (product_id, clopos_name, sure)
select v.product_id, v.clopos_name, v.sure from (values
  ('tayyor-31', 'Archa', true),
  ('tayyor-33', 'O''rmon yangi yil', true),
  ('tayyor-34', 'Qizil bayram', true),
  ('tayyor-10', 'Berry velvet', true),
  ('tayyor-21', 'Ezabella malinali', true),
  ('tayyor-20', 'Ezabella bananli', true),
  ('tayyor-12', 'Rafaello tort', true),
  ('tayyor-25', 'skazka', true),
  ('tayyor-17', 'Karol', true),
  ('tayyor-13', 'yagidni tort', true),
  ('tayyor-11', 'golden snikers tort', true),
  ('tayyor-18', 'snikers safia tort', true),
  ('tayyor-8', 'gumbaz mini', true),
  ('tayyor-24', 'flower yagidni', true),
  ('tayyor-23', 'flower malina', true),
  ('tayyor-15', 'Flower berry velvet', true),
  ('tayyor-9', 'flower gumbaz', true),
  ('tayyor-16', 'flower rafaello', true),
  ('tayyor-26', 'flower skazka', true),
  ('tayyor-19', 'flower snikers safia', true),
  ('tayyor-22', 'flower bananli', true),
  ('tayyor-2', 'kukla tort', true),
  ('tayyor-6', 'Spider man', true),
  ('klassik-71', 'Bento oq', true),
  ('klassik-77', 'Mini 2q', true),
  ('klassik-78', 'Mini oq', true),
  ('klassik-79', 'mini baland oq', true),
  ('klassik-81', 'orta oq', true),
  ('klassik-84', 'kvadrat 2q oq', true),
  ('klassik-86', 'kvadrat 3q oq', true),
  ('klassik-88', 'katta tortburchak 2q oq', true),
  ('klassik-89', 'katta tortburchak 3q oq', true),
  ('klassik-bento-kontainer', 'Bento konteyner', true),
  ('klassik-bento-bezak', 'bento bezakli', true),
  ('klassik-mini-bezak-2', 'mini 2q bezakli', true),
  ('klassik-mini-bezak-3', 'mini bezakli', true),
  ('klassik-orta-bezak-3', 'orta bezakli', true),
  ('klassik-mini-setka-2', 'mini 2q setka', true),
  ('klassik-mini-setka-3', 'mini setkalik', true),
  ('klassik-mini-baland-setka-4', 'mini baland setka', true),
  ('klassik-orta-setka-3', 'orta setka', true),
  ('klassik-orta-baland-setka-4', 'orta baland setka', true),
  ('klassik-kvadrat-setka-3', 'kvadrat 3q setka', true),
  ('klassik-katta-setka-3', 'katta tortburchak setka', true),
  ('p5', 'Cappuccino', true),
  ('p6', 'medovik pirojnik', true),
  ('p10', 'Latte', true),
  ('p11', 'Americano Coffee', true),
  ('p12', 'Flat white Cofee', true),
  ('tayyor-30', 'Qor bola', false),
  ('tayyor-32', 'bayram uyi', false),
  ('tayyor-14', 'flover kinder', false),
  ('tayyor-14', 'kontiner kinder', false),
  ('klassik-103', 'matilda tort', false),
  ('klassik-bento-miti', 'mitti', false),
  ('klassik-qoqon', 'qoqon tort oq', false)
) as v(product_id, clopos_name, sure)
join public.products p on p.id = v.product_id;

-- ------------------------------------------------------------------- yordamchi

create function private.plain_name(value text) returns text
language sql immutable set search_path = '' as $$
  select btrim(regexp_replace(regexp_replace(lower(value), '[‘’ʻʼ`''"“”«»]', '', 'g'), '\s+', ' ', 'g'));
$$;

-- Kassadagi sinov yozuvlari va mijoz ismi, telefoni yozilgan nomlar mahsulot emas.
create function private.is_real_item(value text) returns boolean
language sql immutable set search_path = '' as $$
  select regexp_replace(value, '\D', '', 'g') !~ '\d{5,}'
     and value !~* '(sinov|snov uchun|probniy|\(copy\)|^zakas)';
$$;

-- ------------------------------------------------ Clopos → ilova mahsulotlari

create function private.clopos_apply() returns void
language plpgsql set search_path = '' as $$
begin
  -- Umumiy narx: filiallarda eng ko‘p uchragani. Boshqacha filialniki alohida yoziladi.
  update public.clopos_items i set price = m.price
  from (
    select item_id, mode() within group (order by price) as price
    from public.clopos_stock where price > 0 and active group by item_id
  ) m
  where m.item_id = i.id and i.price <> m.price;

  update public.products p set price = i.price
  from public.clopos_items i
  where i.id = p.clopos_id and p.clopos_price and i.price > 0 and p.price <> i.price;

  insert into public.product_branch_availability as a
    (product_id, branch_id, in_stock, price_override, quantity)
  select p.id, b.branch_id,
    case
      -- Oldindan buyurtma qilinadigan tortlar tugab qolmaydi: qaysi filialda
      -- sotilishini egasi belgilaydi, qoldiq esa faqat ko‘rsatiladi.
      when c.lead_days > 0 then coalesce(old.in_stock, false)
      when s.item_id is null or not s.active or not i.active then false
      when coalesce(k.counted, true) then coalesce(s.quantity, 0) > 0
      else coalesce(s.quantity, 1) > 0
    end,
    case
      when not p.clopos_price then old.price_override
      when s.price > 0 and s.price <> p.price then s.price
    end,
    case when s.active then s.quantity end
  from public.products p
  join public.categories c on c.id = p.category_id
  join public.clopos_items i on i.id = p.clopos_id
  left join public.clopos_categories k on k.id = i.category_id
  join public.clopos_branches b on b.enabled and b.stock_at is not null and b.menu_at is not null
  left join public.clopos_stock s on s.branch_id = b.branch_id and s.item_id = i.id
  left join public.product_branch_availability old
    on old.product_id = p.id and old.branch_id = b.branch_id
  on conflict (product_id, branch_id) do update
  set in_stock = excluded.in_stock,
      price_override = excluded.price_override,
      quantity = excluded.quantity
  where (a.in_stock, a.price_override, a.quantity)
     is distinct from (excluded.in_stock, excluded.price_override, excluded.quantity);
end;
$$;

create function private.clopos_link_seeds() returns void
language plpgsql set search_path = '' as $$
begin
  with found as (
    select distinct on (s.product_id) s.product_id, i.id as item_id
    from private.clopos_seeds s
    join public.products p on p.id = s.product_id and p.clopos_id is null
    join public.clopos_items i on i.active and not i.ignored
      and private.plain_name(i.name) = private.plain_name(s.clopos_name)
      and (s.sure or i.price = p.price)
    where not exists (select 1 from public.products q where q.clopos_id = i.id)
    order by s.product_id, s.sure desc,
      (select count(*) from public.clopos_stock t where t.item_id = i.id and t.quantity is not null) desc, i.id
  ), linked as (
    update public.products p set clopos_id = f.item_id
    from found f where p.id = f.product_id returning p.id
  )
  delete from private.clopos_seeds s using linked l where s.product_id = l.id;
end;
$$;

create function private.clopos_import() returns integer
language plpgsql set search_path = '' as $$
declare
  added integer;
begin
  insert into public.products
    (id, category_id, name, price, image_url, description, ingredients, allergens, active, sort_order, clopos_id)
  select 'clopos-' || i.id, k.app_category_id,
         upper(left(btrim(i.name), 1)) || substr(btrim(i.name), 2),
         i.price, i.image_url, '', '', '',
         -- Rasmsiz mahsulot panelda turadi, ilovada rasm qo‘yilgach ko‘rinadi.
         i.image_url <> '',
         (select coalesce(max(sort_order), 0) from public.products) + row_number() over (order by i.name),
         i.id
  from public.clopos_items i
  join public.clopos_categories k on k.id = i.category_id and k.app_category_id is not null
  where i.active and not i.ignored and i.price > 0 and private.is_real_item(i.name)
    and not exists (select 1 from public.products p where p.clopos_id = i.id)
  on conflict (id) do nothing;
  get diagnostics added = row_count;
  return added;
end;
$$;

-- ----------------------------------------------- clopos-sync funksiyasi uchun

create function private.clopos_connection(target text) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'branch', b.branch_id, 'brand', b.brand, 'client_id', b.client_id,
    'venue_id', b.venue_id, 'integrator_id', b.integrator_id,
    'client_secret', (select v.decrypted_secret from vault.decrypted_secrets v
                      where v.name = 'clopos_secret_' || b.branch_id),
    'token', (select t.token from private.clopos_tokens t
              where t.branch_id = b.branch_id and t.expires_at > now() + interval '2 minutes')
  )
  from public.clopos_branches b where b.branch_id = target;
$$;

create function private.clopos_store_menu(target text, categories jsonb, items jsonb) returns integer
language plpgsql set search_path = '' as $$
declare
  before integer := (select count(*) from public.clopos_stock where branch_id = target);
  now_count integer := jsonb_array_length(items);
begin
  -- Yarim kelgan javob butun menyuni o‘chirib yubormasin.
  if now_count = 0 or now_count < before / 2 then raise exception 'SHORT_MENU'; end if;

  insert into public.clopos_categories (id, name)
  select distinct on (r.id) r.id, r.name from jsonb_to_recordset(categories) as r(id integer, name text)
  on conflict (id) do update set name = excluded.name
  where clopos_categories.name <> excluded.name;

  insert into public.clopos_items (id, name, category_id, price, image_url, active)
  select distinct on (r.id) r.id, r.name, k.id, r.price, r.image, r.active
  from jsonb_to_recordset(items) as r(id integer, name text, category integer, price integer, image text, active boolean)
  left join public.clopos_categories k on k.id = r.category
  on conflict (id) do update
  set name = excluded.name, category_id = excluded.category_id, active = excluded.active,
      image_url = case when excluded.image_url <> '' then excluded.image_url else clopos_items.image_url end
  where (clopos_items.name, clopos_items.category_id, clopos_items.active, clopos_items.image_url)
     is distinct from (excluded.name, excluded.category_id, excluded.active, excluded.image_url);

  delete from public.clopos_stock s
  where s.branch_id = target
    and not exists (select 1 from jsonb_to_recordset(items) as r(id integer) where r.id = s.item_id);

  insert into public.clopos_stock (branch_id, item_id, price, active)
  select distinct on (r.id) target, r.id, r.price, r.active
  from jsonb_to_recordset(items) as r(id integer, price integer, active boolean)
  on conflict (branch_id, item_id) do update set price = excluded.price, active = excluded.active
  where (clopos_stock.price, clopos_stock.active) is distinct from (excluded.price, excluded.active);

  -- Hech bir filialda qolmagan yozuv: bog‘lanmagan bo‘lsa kerak emas.
  delete from public.clopos_items i
  where not i.ignored
    and not exists (select 1 from public.clopos_stock s where s.item_id = i.id)
    and not exists (select 1 from public.products p where p.clopos_id = i.id);

  update public.clopos_branches set menu_at = now() where branch_id = target;
  return now_count;
end;
$$;

create function private.clopos_store_stock(target text, items jsonb) returns integer
language plpgsql set search_path = '' as $$
declare
  before integer := (select count(*) from public.clopos_stock where branch_id = target and quantity is not null);
  touched integer;
begin
  if jsonb_array_length(items) = 0 and before > 0 then raise exception 'EMPTY_STOCK'; end if;

  update public.clopos_stock s set quantity = n.quantity
  from (
    select s2.item_id, case when max(r.quantity) is not null then greatest(max(r.quantity), 0) end as quantity
    from public.clopos_stock s2
    left join jsonb_to_recordset(items) as r(id integer, quantity integer) on r.id = s2.item_id
    where s2.branch_id = target group by s2.item_id
  ) n
  where s.branch_id = target and s.item_id = n.item_id and s.quantity is distinct from n.quantity;
  get diagnostics touched = row_count;

  update public.clopos_branches
  set stock_at = now(), last_error = '', error_at = null where branch_id = target;
  return touched;
end;
$$;

-- Hamma narsa bitta amalda: bog‘lash, yangi mahsulot, narx va qoldiq.
create function private.clopos_finish(with_menu boolean) returns void
language plpgsql set search_path = '' as $$
begin
  -- Filiallar bir vaqtda yangilansa, navbat bilan yozadi.
  perform pg_advisory_xact_lock(7201);
  if with_menu then
    -- Umumiy narx taxminiy bog‘lashdan oldin kerak.
    perform private.clopos_apply();
    perform private.clopos_link_seeds();
    perform private.clopos_import();
  end if;
  perform private.clopos_apply();
end;
$$;

create function private.is_sync_key(value text) returns boolean
language sql stable set search_path = '' as $$
  select coalesce(length(value) >= 32 and value = (
    select v.decrypted_secret from vault.decrypted_secrets v where v.name = 'clopos_sync_key'
  ), false);
$$;

-- --------------------------------------------------------------- admin paneli

create function public.clopos_save_branch(
  target_branch text, brand text, client_id text, client_secret text,
  venue_id integer, integrator_id text default ''
) returns void
language plpgsql security definer set search_path = '' as $$
#variable_conflict use_column
declare
  v_secret text := btrim(coalesce(client_secret, ''));
  v_name text := 'clopos_secret_' || target_branch;
  v_old uuid := (select s.id from vault.secrets s where s.name = v_name);
begin
  if not (select public.is_admin()) then raise exception 'FORBIDDEN'; end if;
  if btrim(coalesce(clopos_save_branch.brand, '')) = ''
     or btrim(coalesce(clopos_save_branch.client_id, '')) = ''
     or coalesce(clopos_save_branch.venue_id, 0) < 1 then
    raise exception 'CLOPOS_FIELDS';
  end if;
  if v_secret = '' and v_old is null then raise exception 'CLOPOS_SECRET'; end if;

  insert into public.clopos_branches as b (branch_id, brand, client_id, venue_id, integrator_id)
  values (target_branch, btrim(clopos_save_branch.brand), btrim(clopos_save_branch.client_id),
          clopos_save_branch.venue_id, btrim(coalesce(clopos_save_branch.integrator_id, '')))
  on conflict (branch_id) do update
  set brand = excluded.brand, client_id = excluded.client_id, venue_id = excluded.venue_id,
      integrator_id = excluded.integrator_id, enabled = true, last_error = '', error_at = null;

  if v_secret <> '' then
    if v_old is null then
      perform vault.create_secret(v_secret, v_name);
    else
      perform vault.update_secret(v_old, v_secret);
    end if;
  end if;
  delete from private.clopos_tokens t where t.branch_id = target_branch;
end;
$$;

-- Filialni Clopos’dan uzish: mahsulotlar oxirgi holatida qoladi, kalit o‘chadi.
create function public.clopos_remove_branch(target_branch text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not (select public.is_admin()) then raise exception 'FORBIDDEN'; end if;
  delete from vault.secrets s where s.name = 'clopos_secret_' || target_branch;
  delete from public.clopos_branches b where b.branch_id = target_branch;
  update public.product_branch_availability a set quantity = null
  where a.branch_id = target_branch and a.quantity is not null;
end;
$$;

create function public.clopos_link(target_product text, item integer, use_price boolean default true)
returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not (select public.is_admin()) then raise exception 'FORBIDDEN'; end if;
  -- Bog‘lanishi uzilgan mahsulot keyingi yangilanishda nusxa bo‘lib qo‘shilmasin.
  update public.clopos_items i set ignored = true
  from public.products p
  where p.id = target_product and p.clopos_id = i.id and p.clopos_id is distinct from item;
  update public.products set clopos_id = item, clopos_price = coalesce(use_price, true)
  where id = target_product;
  update public.clopos_items set ignored = false where id = item;
  if item is null then
    update public.product_branch_availability a set quantity = null where a.product_id = target_product;
  end if;
  delete from private.clopos_seeds s where s.product_id = target_product;
  perform private.clopos_apply();
end;
$$;

-- Clopos bo‘limini ilova kategoriyasiga ulash (null: ulanmasin).
create function public.clopos_map_category(target integer, app_category text, is_counted boolean)
returns integer
language plpgsql security definer set search_path = '' as $$
declare
  added integer := 0;
begin
  if not (select public.is_admin()) then raise exception 'FORBIDDEN'; end if;
  update public.clopos_categories
  set app_category_id = nullif(app_category, ''), counted = coalesce(is_counted, counted)
  where id = target;
  added := private.clopos_import();
  perform private.clopos_apply();
  return added;
end;
$$;

create function public.clopos_add_item(item integer, app_category text) returns text
language plpgsql security definer set search_path = '' as $$
declare
  v_id text := 'clopos-' || item;
begin
  if not (select public.is_admin()) then raise exception 'FORBIDDEN'; end if;
  insert into public.products
    (id, category_id, name, price, image_url, description, ingredients, allergens, active, sort_order, clopos_id)
  select v_id, app_category, upper(left(btrim(i.name), 1)) || substr(btrim(i.name), 2),
         i.price, i.image_url, '', '', '', i.image_url <> '' and i.price > 0,
         (select coalesce(max(sort_order), 0) + 1 from public.products), i.id
  from public.clopos_items i where i.id = item;
  update public.clopos_items set ignored = false where id = item;
  -- Oldindan buyurtma qilinadigan mahsulot Clopos’da bor filiallarda yoqiladi.
  insert into public.product_branch_availability (product_id, branch_id, in_stock)
  select v_id, s.branch_id, true from public.clopos_stock s where s.item_id = item and s.active;
  perform private.clopos_apply();
  return v_id;
end;
$$;

create function private.clopos_forget() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.clopos_items set ignored = true where id = old.clopos_id;
  return old;
end;
$$;
create trigger products_clopos_forget after delete on public.products
  for each row when (old.clopos_id is not null) execute function private.clopos_forget();

-- ------------------------------------------------------------------ ruxsatlar

alter table public.clopos_branches enable row level security;
alter table public.clopos_categories enable row level security;
alter table public.clopos_items enable row level security;
alter table public.clopos_stock enable row level security;
alter table private.clopos_tokens enable row level security;
alter table private.clopos_seeds enable row level security;

create policy "Admins can read Clopos branches" on public.clopos_branches
  for select to authenticated using ((select public.is_admin()));
create policy "Admins can read Clopos categories" on public.clopos_categories
  for select to authenticated using ((select public.is_admin()));
create policy "Admins can read Clopos items" on public.clopos_items
  for select to authenticated using ((select public.is_admin()));
create policy "Admins can read Clopos stock" on public.clopos_stock
  for select to authenticated using ((select public.is_admin()));

revoke all on public.clopos_branches, public.clopos_categories, public.clopos_items, public.clopos_stock
  from anon, authenticated;
grant select on public.clopos_branches, public.clopos_categories, public.clopos_items, public.clopos_stock
  to authenticated;

revoke execute on all functions in schema private from public, anon, authenticated;
revoke execute on function
  public.clopos_save_branch(text, text, text, text, integer, text),
  public.clopos_remove_branch(text),
  public.clopos_link(text, integer, boolean),
  public.clopos_map_category(integer, text, boolean),
  public.clopos_add_item(integer, text)
  from public, anon;
grant execute on function
  public.clopos_save_branch(text, text, text, text, integer, text),
  public.clopos_remove_branch(text),
  public.clopos_link(text, integer, boolean),
  public.clopos_map_category(integer, text, boolean),
  public.clopos_add_item(integer, text)
  to authenticated;

-- ---------------------------------------------------- ilovaga ko‘rinadigan qism

create or replace function public.get_catalog()
returns jsonb
language sql
stable
security invoker
set search_path = ''
as $$
  select jsonb_build_object(
    'branches', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', b.id, 'name', b.name, 'address', b.address, 'phone', b.phone,
        'map_url', b.map_url, 'latitude', b.latitude, 'longitude', b.longitude,
        'opens_at', to_char(b.opens_at, 'HH24:MI'),
        'closes_at', to_char(b.closes_at, 'HH24:MI'),
        'delivery_enabled', b.delivery_enabled
      ) order by b.sort_order, b.name)
      from public.branches b where b.active
    ), '[]'::jsonb),
    'categories', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', c.id, 'name', c.name, 'image_key', c.image_key, 'lead_days', c.lead_days
      ) order by c.sort_order, c.name)
      from public.categories c where c.active
    ), '[]'::jsonb),
    'products', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', p.id, 'category_id', p.category_id, 'name', p.name, 'price', p.price,
        'image_url', p.image_url, 'description', p.description, 'tag', p.tag,
        'ingredients', p.ingredients, 'allergens', p.allergens,
        'branches', coalesce((
          select jsonb_agg(jsonb_build_object(
            'id', a.branch_id, 'price', a.price_override, 'quantity', a.quantity
          ))
          from public.product_branch_availability a
          where a.product_id = p.id and a.in_stock
        ), '[]'::jsonb)
      ) order by p.sort_order, p.name)
      from public.products p
      join public.categories c on c.id = p.category_id and c.active
      where p.active
    ), '[]'::jsonb),
    'banners', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', b.id, 'image_url', b.image_url, 'title', b.title, 'focus_y', b.focus_y
      ) order by b.sort_order, b.created_at)
      from public.banners b where b.active
    ), '[]'::jsonb),
    'promos', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', p.id, 'title', p.title, 'subtitle', p.subtitle, 'code', p.code,
        'style', p.style, 'cta_label', p.cta_label, 'cta_action', p.cta_action,
        'discount_percent', p.discount_percent, 'first_order_only', p.first_order_only
      ) order by p.sort_order, p.title)
      from public.promos p
      where p.active
        and (p.starts_at is null or p.starts_at <= now())
        and (p.ends_at is null or p.ends_at >= now())
    ), '[]'::jsonb),
    'settings', coalesce((
      select jsonb_object_agg(s.key, s.value) from public.settings s
    ), '{}'::jsonb)
  );
$$;

create or replace function public.create_order(payload jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  local_now timestamp := now() at time zone 'Asia/Tashkent';
  v_token uuid;
  v_method public.order_method;
  v_branch public.branches;
  v_name text := btrim(coalesce(payload ->> 'customer_name', ''));
  v_phone text := regexp_replace(coalesce(payload ->> 'customer_phone', ''), '[^0-9+]', '', 'g');
  v_payment text := btrim(coalesce(payload ->> 'payment', ''));
  v_address text := btrim(coalesce(payload ->> 'address', ''));
  v_lat double precision;
  v_lon double precision;
  v_date date;
  v_time time;
  v_closes time;
  v_lead integer;
  v_items_total integer;
  v_items_count integer;
  v_valid_count integer;
  v_fee integer := 0;
  v_radius integer;
  v_code text := upper(btrim(coalesce(payload ->> 'promo_code', '')));
  v_promo public.promos;
  v_discount integer := 0;
  v_total integer;
  v_order public.orders;
begin
  if payload is null or jsonb_typeof(payload) <> 'object' or pg_column_size(payload) > 20000 then
    raise exception 'BAD_REQUEST';
  end if;

  if coalesce((select value #>> '{}' from public.settings where key = 'orders_enabled'), 'true') = 'false' then
    raise exception 'ORDERS_DISABLED';
  end if;

  begin
    v_token := (payload ->> 'token')::uuid;
    v_method := (payload ->> 'method')::public.order_method;
    v_lat := (payload ->> 'latitude')::double precision;
    v_lon := (payload ->> 'longitude')::double precision;
    v_date := coalesce((payload ->> 'wanted_date')::date, local_now::date);
    v_time := (payload ->> 'wanted_time')::time;
  exception when others then
    raise exception 'BAD_REQUEST';
  end;

  if v_token is null or v_method is null then
    raise exception 'BAD_REQUEST';
  end if;

  -- Internet uzilib, ilova qayta yuborsa ham buyurtma ikki marta tushmaydi.
  select * into v_order from public.orders where access_token = v_token;
  if found then
    return public.order_json(v_order);
  end if;

  if char_length(v_name) not between 2 and 60 then raise exception 'BAD_NAME'; end if;
  if v_phone !~ '^\+998\d{9}$' then raise exception 'BAD_PHONE'; end if;
  if v_payment not in ('Naqd', 'Karta', 'Payme', 'Click') then raise exception 'BAD_PAYMENT'; end if;

  select * into v_branch from public.branches
  where id = payload ->> 'branch_id' and active;
  if not found then raise exception 'BRANCH_UNAVAILABLE'; end if;

  if (
    select count(*) from public.orders
    where customer_phone = v_phone and created_at > now() - interval '1 hour'
  ) >= 5 then
    raise exception 'TOO_MANY_ORDERS';
  end if;

  -- Mahsulotlar: faqat shu filialda bor bo‘lganlari
  if jsonb_typeof(payload -> 'items') is distinct from 'array'
     or jsonb_array_length(payload -> 'items') not between 1 and 50 then
    raise exception 'EMPTY_CART';
  end if;

  if exists (
    select 1 from jsonb_array_elements(payload -> 'items') as item
    where coalesce(item ->> 'quantity', '') !~ '^\d{1,2}$'
       or (item ->> 'quantity')::integer < 1
       or coalesce(item ->> 'product_id', '') = ''
  ) then
    raise exception 'BAD_REQUEST';
  end if;

  with wanted as (
    select item ->> 'product_id' as product_id, sum((item ->> 'quantity')::integer)::integer as quantity
    from jsonb_array_elements(payload -> 'items') as item
    group by 1
  )
  select count(*), count(a.product_id),
         coalesce(sum(coalesce(a.price_override, p.price) * w.quantity), 0),
         coalesce(max(c.lead_days), 0)
  into v_items_count, v_valid_count, v_items_total, v_lead
  from wanted w
  left join public.products p on p.id = w.product_id and p.active
  left join public.categories c on c.id = p.category_id and c.active
  left join public.product_branch_availability a
    on a.product_id = p.id and c.id is not null and a.branch_id = v_branch.id and a.in_stock;

  if v_valid_count <> v_items_count then raise exception 'ITEM_UNAVAILABLE'; end if;

  -- Bugunga faqat filialda turgani sotiladi, keyingi kunlarga yangisi tayyorlanadi.
  if v_date = local_now::date and exists (
    select 1
    from (
      select item ->> 'product_id' as product_id, sum((item ->> 'quantity')::integer) as quantity
      from jsonb_array_elements(payload -> 'items') as item
      group by 1
    ) w
    join public.product_branch_availability a
      on a.product_id = w.product_id and a.branch_id = v_branch.id
    where w.quantity > a.quantity
  ) then
    raise exception 'NOT_ENOUGH';
  end if;

  -- Vaqt
  if v_date < local_now::date + v_lead then raise exception 'TOO_EARLY'; end if;
  if v_date > local_now::date + 60 then raise exception 'BAD_DATE'; end if;
  v_closes := v_branch.closes_at;
  if v_time is null then
    -- «Imkon qadar tez» faqat bugunga
    if v_date <> local_now::date then raise exception 'BAD_TIME'; end if;
    if local_now::time < v_branch.opens_at
       or (v_closes > v_branch.opens_at and local_now::time >= v_closes) then
      raise exception 'BRANCH_CLOSED';
    end if;
  else
    if v_time < v_branch.opens_at
       or (v_closes > v_branch.opens_at and v_time > v_closes) then
      raise exception 'BAD_TIME';
    end if;
    if v_date + v_time < local_now then raise exception 'BAD_TIME'; end if;
  end if;

  -- Yetkazib berish manzili kartadan tanlangan nuqta bo‘lishi shart
  if v_method = 'delivery' then
    if not v_branch.delivery_enabled then raise exception 'DELIVERY_DISABLED'; end if;
    if v_lat is null or v_lon is null
       or v_lat not between 37 and 46 or v_lon not between 55 and 74 then
      raise exception 'BAD_LOCATION';
    end if;
    v_radius := public.setting_int('delivery_radius_km', 0);
    if v_radius > 0 and v_branch.latitude is not null and v_branch.longitude is not null
       and public.distance_km(v_branch.latitude, v_branch.longitude, v_lat, v_lon) > v_radius then
      raise exception 'TOO_FAR';
    end if;
    v_fee := greatest(public.setting_int('delivery_fee', 15000), 0);
  else
    v_lat := null; v_lon := null; v_address := '';
  end if;

  -- Promokod
  if v_code <> '' then
    select * into v_promo from public.promos
    where upper(code) = v_code and active and discount_percent > 0
      and (starts_at is null or starts_at <= now())
      and (ends_at is null or ends_at >= now())
    order by sort_order limit 1;
    if not found then raise exception 'BAD_PROMO'; end if;
    if v_promo.first_order_only and exists (
      select 1 from public.orders where customer_phone = v_phone and status <> 'cancelled'
    ) then
      raise exception 'PROMO_FIRST_ONLY';
    end if;
    v_discount := v_items_total * v_promo.discount_percent / 100;
  end if;

  v_total := v_items_total - v_discount + v_fee;
  if payload ? 'expected_total' and (payload ->> 'expected_total') is distinct from v_total::text then
    raise exception 'PRICE_CHANGED';
  end if;

  insert into public.orders (
    number, method, branch_id, customer_name, customer_phone, address, latitude, longitude,
    courier_note, comment, payment, wanted_date, wanted_time,
    items_total, delivery_fee, discount, promo_code, total, status, access_token
  ) values (
    'TH-' || nextval('public.order_number_seq'), v_method, v_branch.id, v_name, v_phone,
    nullif(left(v_address, 300), ''), v_lat, v_lon,
    left(btrim(coalesce(payload ->> 'courier_note', '')), 300),
    left(btrim(coalesce(payload ->> 'comment', '')), 500),
    v_payment, v_date, v_time,
    v_items_total, v_fee, v_discount, nullif(v_code, ''), v_total, 'new', v_token
  )
  returning * into v_order;

  insert into public.order_items (order_id, product_id, product_name, quantity, unit_price)
  select v_order.id, p.id, p.name, w.quantity, coalesce(a.price_override, p.price)
  from (
    select item ->> 'product_id' as product_id, sum((item ->> 'quantity')::integer)::integer as quantity
    from jsonb_array_elements(payload -> 'items') as item
    group by 1
  ) w
  join public.products p on p.id = w.product_id
  join public.product_branch_availability a on a.product_id = p.id and a.branch_id = v_branch.id;

  return public.order_json(v_order);
end;
$$;
