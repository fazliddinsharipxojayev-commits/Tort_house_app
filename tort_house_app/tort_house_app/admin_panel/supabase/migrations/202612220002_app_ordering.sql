-- Mobil ilova uchun: filial manzillari, filialga qarab mahsulotlar,
-- kartadan tanlangan manzil, buyurtma yuborish va holatini kuzatish.

-- 1. Filiallar -------------------------------------------------------------
alter table public.branches
  add column if not exists address text not null default '',
  add column if not exists phone text not null default '',
  add column if not exists map_url text not null default '',
  add column if not exists latitude double precision
    check (latitude is null or latitude between -90 and 90),
  add column if not exists longitude double precision
    check (longitude is null or longitude between -180 and 180),
  add column if not exists opens_at time not null default '08:00',
  add column if not exists closes_at time not null default '00:00',
  add column if not exists delivery_enabled boolean not null default true;

-- 2. Kategoriya: necha kun oldin buyurtma qilinadi ---------------------------
alter table public.categories
  add column if not exists lead_days integer not null default 0
    check (lead_days between 0 and 30);

-- 3. Bannerning rasm markazi -------------------------------------------------
alter table public.banners
  add column if not exists focus_y double precision not null default 0
    check (focus_y between -1 and 1);

-- 4. Promokod qoidalari ------------------------------------------------------
alter table public.promos
  add column if not exists discount_percent integer not null default 0
    check (discount_percent between 0 and 100),
  add column if not exists first_order_only boolean not null default false;

-- 5. Buyurtmalar -------------------------------------------------------------
create sequence if not exists public.order_number_seq start 1001;

alter table public.orders
  alter column status set default 'new',
  add column if not exists customer_name text not null default '',
  add column if not exists latitude double precision,
  add column if not exists longitude double precision,
  add column if not exists courier_note text not null default '',
  add column if not exists comment text not null default '',
  add column if not exists wanted_date date,
  add column if not exists wanted_time time,
  add column if not exists items_total integer not null default 0 check (items_total >= 0),
  add column if not exists delivery_fee integer not null default 0 check (delivery_fee >= 0),
  add column if not exists discount integer not null default 0 check (discount >= 0),
  add column if not exists promo_code text,
  add column if not exists access_token uuid not null default gen_random_uuid(),
  add column if not exists updated_at timestamptz not null default now();

create unique index if not exists orders_access_token_key on public.orders (access_token);
create index if not exists orders_created_at_idx on public.orders (created_at desc);
create index if not exists orders_phone_created_idx on public.orders (customer_phone, created_at desc);
create index if not exists orders_branch_id_idx on public.orders (branch_id);
create index if not exists order_items_order_id_idx on public.order_items (order_id);
create index if not exists order_items_product_id_idx on public.order_items (product_id);
create index if not exists products_category_id_idx on public.products (category_id);
create index if not exists availability_branch_id_idx on public.product_branch_availability (branch_id);

create or replace function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists orders_touch_updated_at on public.orders;
create trigger orders_touch_updated_at
before update on public.orders
for each row execute function public.touch_updated_at();

-- 6. Katalog: ilova hammasini bitta so‘rovda oladi (RLS amal qiladi) ----------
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
          select jsonb_agg(jsonb_build_object('id', a.branch_id, 'price', a.price_override))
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

-- 7. Buyurtma yuborish --------------------------------------------------------
-- Narx, mavjudlik, yetkazish haqi va chegirma faqat shu yerda hisoblanadi:
-- ilovadan kelgan summaga ishonilmaydi.
create or replace function public.order_json(target public.orders)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'token', target.access_token,
    'number', target.number,
    'method', target.method,
    'status', target.status,
    'branch_id', target.branch_id,
    'address', target.address,
    'latitude', target.latitude,
    'longitude', target.longitude,
    'courier_note', target.courier_note,
    'comment', target.comment,
    'payment', target.payment,
    'wanted_date', target.wanted_date,
    'wanted_time', to_char(target.wanted_time, 'HH24:MI'),
    'items_total', target.items_total,
    'delivery_fee', target.delivery_fee,
    'discount', target.discount,
    'promo_code', target.promo_code,
    'total', target.total,
    'created_at', target.created_at,
    'items', coalesce((
      select jsonb_agg(jsonb_build_object(
        'product_id', i.product_id, 'name', i.product_name,
        'quantity', i.quantity, 'price', i.unit_price
      ) order by i.product_name)
      from public.order_items i where i.order_id = target.id
    ), '[]'::jsonb)
  );
$$;

create or replace function public.setting_int(setting_key text, fallback integer)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select case
      when jsonb_typeof(value) = 'number' then floor((value #>> '{}')::numeric)::integer
      when value #>> '{}' ~ '^\d{1,9}$' then (value #>> '{}')::integer
    end
    from public.settings where key = setting_key
  ), fallback);
$$;

create or replace function public.distance_km(
  lat1 double precision, lon1 double precision,
  lat2 double precision, lon2 double precision
)
returns double precision
language sql
immutable
set search_path = ''
as $$
  select 6371 * 2 * asin(least(1, sqrt(
    sin(radians(lat2 - lat1) / 2) ^ 2
    + cos(radians(lat1)) * cos(radians(lat2)) * sin(radians(lon2 - lon1) / 2) ^ 2
  )));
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

-- 8. Mijoz o‘z buyurtmalarini maxfiy kalit bilan ko‘radi ------------------------
create or replace function public.get_orders(tokens uuid[])
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(public.order_json(o) order by o.created_at desc), '[]'::jsonb)
  from public.orders o
  where o.access_token = any (tokens[1:50]);
$$;

create or replace function public.cancel_order(token uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_order public.orders;
begin
  update public.orders set status = 'cancelled'
  where access_token = token and status = 'new'
  returning * into v_order;
  if not found then raise exception 'CANNOT_CANCEL'; end if;
  return public.order_json(v_order);
end;
$$;

-- 9. Admin: mahsulotni qaysi filiallarda borligini bitta amal bilan saqlash -------
create or replace function public.set_product_branches(target_product text, rows jsonb)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if not (select public.is_admin()) then raise exception 'FORBIDDEN'; end if;
  insert into public.product_branch_availability (product_id, branch_id, in_stock, price_override)
  select target_product, r.branch_id, coalesce(r.in_stock, false), r.price_override
  from jsonb_to_recordset(rows) as r(branch_id text, in_stock boolean, price_override integer)
  on conflict (product_id, branch_id) do update
  set in_stock = excluded.in_stock, price_override = excluded.price_override;
end;
$$;

-- 10. Ruxsatlar -----------------------------------------------------------------
grant usage on schema public to anon, authenticated;
grant select on public.branches, public.categories, public.products,
  public.product_branch_availability, public.banners, public.promos, public.settings
  to anon, authenticated;
grant insert, update, delete on public.branches, public.categories, public.products,
  public.product_branch_availability, public.banners, public.promos, public.settings
  to authenticated;
grant select, insert, update, delete on public.orders, public.order_items,
  public.custom_cake_requests to authenticated;
grant select on public.admin_users to authenticated;
revoke all on public.orders, public.order_items, public.custom_cake_requests,
  public.admin_users from anon;

revoke execute on function public.create_order(jsonb), public.get_orders(uuid[]),
  public.cancel_order(uuid), public.order_json(public.orders), public.setting_int(text, integer),
  public.set_product_branches(text, jsonb), public.get_catalog(),
  public.distance_km(double precision, double precision, double precision, double precision),
  public.touch_updated_at() from public, anon, authenticated;
grant execute on function public.get_catalog(), public.create_order(jsonb),
  public.get_orders(uuid[]), public.cancel_order(uuid) to anon, authenticated;
grant execute on function public.set_product_branches(text, jsonb) to authenticated;
grant execute on function public.is_admin() to anon, authenticated;

-- Rasmlar ochiq havola orqali baribir ko‘rinadi; papka ichidagi ro‘yxatni esa
-- faqat admin ko‘ra oladi.
drop policy if exists "Public can view content images" on storage.objects;
create policy "Admins can view content images"
on storage.objects for select to authenticated
using (
  bucket_id in ('banners', 'products', 'promos')
  and (select public.is_admin())
);

-- Supabase yangi jadvallarga keng huquq beradi. RLS himoya qilsa ham,
-- mijozlarga faqat o‘qish, adminga faqat kerakli amallar qoladi.
revoke insert, update, delete, truncate, references, trigger
  on all tables in schema public from anon;
revoke truncate, references, trigger on all tables in schema public from authenticated;
revoke insert, update, delete on public.admin_users from authenticated;
revoke all on sequence public.order_number_seq from anon, authenticated;
