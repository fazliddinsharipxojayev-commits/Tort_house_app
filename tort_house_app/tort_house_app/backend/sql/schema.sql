create table if not exists branches (
  id text primary key,
  name text not null,
  address text not null default '',
  phone text not null default '',
  map_url text not null default '',
  latitude double precision,
  longitude double precision,
  opens_at time not null default '08:00',
  closes_at time not null default '00:00',
  delivery_enabled boolean not null default true,
  delivery_zones jsonb not null default '[]'::jsonb,
  active boolean not null default true,
  sort_order integer not null default 0
);

create table if not exists categories (
  id text primary key,
  name text not null,
  image_key text not null default '',
  lead_days integer not null default 0 check (lead_days between 0 and 30),
  active boolean not null default true,
  sort_order integer not null default 0
);

create table if not exists products (
  id text primary key,
  category_id text not null references categories(id),
  name text not null,
  price integer not null check (price >= 0),
  image_url text not null default '',
  description text not null default '',
  tag text,
  ingredients text not null default '',
  allergens text not null default '',
  active boolean not null default true,
  sort_order integer not null default 0,
  clopos_id integer,
  clopos_price boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists product_branch_availability (
  product_id text not null references products(id) on delete cascade,
  branch_id text not null references branches(id) on delete cascade,
  price_override integer check (price_override is null or price_override >= 0),
  in_stock boolean not null default true,
  quantity integer check (quantity is null or quantity >= 0),
  primary key (product_id, branch_id)
);

create table if not exists banners (
  id uuid primary key default gen_random_uuid(),
  image_url text not null,
  title text not null,
  focus_y double precision not null default 0 check (focus_y between -1 and 1),
  sort_order integer not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists promos (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  subtitle text not null default '',
  code text,
  style text not null check (style in ('burgundy', 'gold', 'sand')),
  cta_label text not null default '',
  cta_action text not null default '',
  discount_percent integer not null default 0 check (discount_percent between 0 and 100),
  first_order_only boolean not null default false,
  sort_order integer not null default 0,
  active boolean not null default true,
  starts_at timestamptz,
  ends_at timestamptz,
  image_url text
);

create table if not exists settings (
  key text primary key,
  value jsonb not null
);

create table if not exists admin_accounts (
  id uuid primary key default gen_random_uuid(),
  login text not null unique,
  password_salt text not null,
  password_hash text not null,
  token_version integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists orders (
  id uuid primary key default gen_random_uuid(),
  number text not null unique,
  method text not null check (method in ('delivery', 'pickup')),
  branch_id text not null references branches(id),
  customer_name text not null default '',
  customer_phone text,
  address text,
  delivery_zone text not null default '',
  latitude double precision,
  longitude double precision,
  courier_note text not null default '',
  comment text not null default '',
  payment text not null,
  wanted_date date,
  wanted_time time,
  items_total integer not null default 0 check (items_total >= 0),
  delivery_fee integer not null default 0 check (delivery_fee >= 0),
  discount integer not null default 0 check (discount >= 0),
  promo_code text,
  total integer not null check (total >= 0),
  status text not null default 'new' check (status in (
    'new', 'accepted', 'preparing', 'ready', 'courier_on_the_way', 'delivered', 'cancelled'
  )),
  was_ready boolean not null default false,
  access_token uuid not null unique,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create sequence if not exists order_number_seq start 1001;

create table if not exists order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references orders(id) on delete cascade,
  product_id text references products(id) on delete set null,
  product_name text not null,
  quantity integer not null check (quantity > 0),
  unit_price integer not null check (unit_price >= 0)
);

create table if not exists custom_cake_requests (
  id uuid primary key default gen_random_uuid(),
  phone text not null,
  request_text text not null,
  status text not null default 'new',
  created_at timestamptz not null default now()
);

create table if not exists clopos_branches (
  branch_id text primary key references branches(id) on delete cascade,
  brand text not null,
  client_id text not null,
  venue_id integer not null check (venue_id > 0),
  integrator_id text not null default '',
  open_api_client_id text not null default '',
  open_api_installation_id text not null default '',
  enabled boolean not null default true,
  stock_at timestamptz,
  menu_at timestamptz,
  last_error text not null default '',
  error_at timestamptz,
  stock_count integer
);

alter table clopos_branches
  add column if not exists open_api_client_id text not null default '',
  add column if not exists open_api_installation_id text not null default '';

create table if not exists clopos_secrets (
  branch_id text primary key references clopos_branches(branch_id) on delete cascade,
  encrypted_secret bytea not null,
  iv bytea not null,
  auth_tag bytea not null,
  open_api_encrypted_secret bytea,
  open_api_iv bytea,
  open_api_auth_tag bytea
);

alter table clopos_secrets
  add column if not exists open_api_encrypted_secret bytea,
  add column if not exists open_api_iv bytea,
  add column if not exists open_api_auth_tag bytea;

create table if not exists clopos_tokens (
  branch_id text primary key references clopos_branches(branch_id) on delete cascade,
  token text not null,
  expires_at timestamptz not null,
  open_api_token text,
  open_api_expires_at timestamptz
);

alter table clopos_tokens
  add column if not exists open_api_token text,
  add column if not exists open_api_expires_at timestamptz;

create table if not exists clopos_categories (
  id integer primary key,
  name text not null,
  app_category_id text references categories(id) on delete set null,
  counted boolean not null default true,
  auto_import boolean not null default true
);

alter table clopos_categories
  add column if not exists auto_import boolean not null default true;

create table if not exists clopos_items (
  id integer primary key,
  name text not null,
  category_id integer references clopos_categories(id) on delete set null,
  price integer not null default 0,
  image_url text not null default '',
  active boolean not null default true,
  ignored boolean not null default false
);

create table if not exists clopos_stock (
  branch_id text not null references clopos_branches(branch_id) on delete cascade,
  item_id integer not null references clopos_items(id) on delete cascade,
  price integer not null default 0,
  active boolean not null default true,
  quantity integer,
  primary key (branch_id, item_id)
);

create table if not exists clopos_seed_links (
  product_id text not null references products(id) on delete cascade,
  clopos_name text not null,
  primary key (product_id, clopos_name)
);

create table if not exists stored_images (
  bucket text not null check (bucket in ('products', 'banners', 'promos')),
  path text not null,
  content_type text not null,
  data bytea not null,
  created_at timestamptz not null default now(),
  primary key (bucket, path)
);

create table if not exists login_attempts (
  login text primary key,
  attempts integer not null default 0,
  blocked_until timestamptz
);

create index if not exists orders_created_at_idx on orders(created_at desc);
create index if not exists orders_phone_created_idx on orders(customer_phone, created_at desc);
create index if not exists orders_branch_id_idx on orders(branch_id);
create index if not exists order_items_order_id_idx on order_items(order_id);
create index if not exists products_category_id_idx on products(category_id);
create index if not exists availability_branch_id_idx on product_branch_availability(branch_id);

create or replace function keep_order_was_ready()
returns trigger
language plpgsql
as $$
begin
  new.was_ready := old.was_ready or new.status in ('ready', 'courier_on_the_way', 'delivered');
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists orders_keep_was_ready on orders;
create trigger orders_keep_was_ready
before update on orders
for each row execute function keep_order_was_ready();

-- Local menu choices are independent of the inventory rebuilt by Clopos.
create table if not exists branch_hidden_categories (
  branch_id text not null references branches(id) on delete cascade,
  category_id text not null references categories(id) on delete cascade,
  primary key (branch_id, category_id)
);

create table if not exists branch_product_visibility (
  branch_id text not null references branches(id) on delete cascade,
  product_id text not null references products(id) on delete cascade,
  visible boolean not null,
  primary key (branch_id, product_id)
);

create or replace view branch_menu_products as
select b.id as branch_id, p.id as product_id, p.category_id,
       hidden.category_id is null as category_enabled,
       coalesce(choice.visible, case
         when p.clopos_id is not null then coalesce(s.active, false)
         else coalesce(a.in_stock, not exists (
           select 1 from product_branch_availability any_branch where any_branch.product_id = p.id
         ))
       end) as product_enabled,
       a.price_override,
       case
         when p.clopos_id is not null and not coalesce(s.active, false) then 0
         when p.clopos_id is null and a.in_stock is false then 0
         else coalesce(a.quantity, s.quantity)
       end as quantity
from branches b cross join products p
left join branch_hidden_categories hidden on hidden.branch_id = b.id and hidden.category_id = p.category_id
left join branch_product_visibility choice on choice.branch_id = b.id and choice.product_id = p.id
left join product_branch_availability a on a.branch_id = b.id and a.product_id = p.id
left join clopos_stock s on s.branch_id = b.id and s.item_id = p.clopos_id;

create or replace function get_catalog()
returns jsonb
language sql
stable
as $$
  select jsonb_build_object(
    'branches', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', b.id, 'name', b.name, 'address', b.address, 'phone', b.phone,
        'map_url', b.map_url, 'latitude', b.latitude, 'longitude', b.longitude,
        'opens_at', to_char(b.opens_at, 'HH24:MI'),
        'closes_at', to_char(b.closes_at, 'HH24:MI'),
        'delivery_enabled', b.delivery_enabled,
        'delivery_zones', b.delivery_zones
      ) order by b.sort_order, b.name)
      from branches b where b.active
    ), '[]'::jsonb),
    'categories', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', c.id, 'name', c.name, 'image_key', c.image_key, 'lead_days', c.lead_days
      ) order by c.sort_order, c.name)
      from categories c
      where c.active and c.id not like 'clopos-category-%'
    ), '[]'::jsonb),
    'products', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', p.id, 'category_id', p.category_id, 'name', p.name, 'price', p.price,
        'image_url', p.image_url, 'description', p.description, 'tag', p.tag,
        'ingredients', p.ingredients, 'allergens', p.allergens,
        'branches', case
          when p.clopos_id is null
            and not exists (select 1 from product_branch_availability a where a.product_id = p.id)
            and not exists (select 1 from branch_hidden_categories h where h.category_id = p.category_id)
            and not exists (select 1 from branch_product_visibility v where v.product_id = p.id and not v.visible)
          then null
          else coalesce((
            select jsonb_agg(jsonb_build_object(
              'id', availability.branch_id,
              'price', availability.price_override,
              'quantity', availability.quantity
            ) order by availability.branch_id)
            from branch_menu_products availability
            where availability.product_id = p.id and availability.category_enabled and availability.product_enabled
          ), '[]'::jsonb)
        end
      ) order by p.sort_order, p.name)
      from products p
      join categories c
        on c.id = p.category_id and c.active and c.id not like 'clopos-category-%'
      where p.active
    ), '[]'::jsonb),
    'banners', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', b.id, 'image_url', b.image_url, 'title', b.title, 'focus_y', b.focus_y
      ) order by b.sort_order, b.created_at)
      from banners b where b.active
    ), '[]'::jsonb),
    'promos', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', p.id, 'title', p.title, 'subtitle', p.subtitle, 'code', p.code,
        'style', p.style, 'cta_label', p.cta_label, 'cta_action', p.cta_action,
        'discount_percent', p.discount_percent, 'first_order_only', p.first_order_only
      ) order by p.sort_order, p.title)
      from promos p
      where p.active
        and (p.starts_at is null or p.starts_at <= now())
        and (p.ends_at is null or p.ends_at >= now())
    ), '[]'::jsonb),
    'settings', coalesce((
      select jsonb_object_agg(s.key, s.value) from settings s
    ), '{}'::jsonb)
  );
$$;

create or replace function apply_clopos()
returns void
language plpgsql
as $$
begin
  update clopos_items i set price = m.price
  from (
    select item_id, mode() within group (order by price) as price
    from clopos_stock where price > 0 and active group by item_id
  ) m
  where m.item_id = i.id and i.price <> m.price;

  update products p set price = i.price
  from clopos_items i
  where i.id = p.clopos_id and p.clopos_price and i.price > 0 and p.price <> i.price;

  insert into product_branch_availability as a
    (product_id, branch_id, in_stock, price_override, quantity)
  select p.id, b.branch_id,
    case
      when s.item_id is null or not s.active or not i.active then false
      when coalesce(k.counted, true) then coalesce(s.quantity, 0) > 0
      else coalesce(s.quantity, 1) > 0
    end,
    case
      when not p.clopos_price then old.price_override
      when s.price > 0 and s.price <> p.price then s.price
    end,
    case when s.active then s.quantity end
  from products p
  join categories c on c.id = p.category_id
  join clopos_items i on i.id = p.clopos_id
  left join clopos_categories k on k.id = i.category_id
  join clopos_branches b on b.enabled and b.stock_at is not null and b.menu_at is not null
  left join clopos_stock s on s.branch_id = b.branch_id and s.item_id = i.id
  left join product_branch_availability old
    on old.product_id = p.id and old.branch_id = b.branch_id
  on conflict (product_id, branch_id) do update
  set in_stock = excluded.in_stock,
      price_override = excluded.price_override,
      quantity = excluded.quantity
  where (a.in_stock, a.price_override, a.quantity)
     is distinct from (excluded.in_stock, excluded.price_override, excluded.quantity);
end;
$$;

create or replace function import_clopos_items()
returns integer
language plpgsql
as $$
declare
  added integer;
begin
  insert into products
    (id, category_id, name, price, image_url, active, sort_order, clopos_id)
  select 'clopos-' || i.id, k.app_category_id,
         upper(left(btrim(i.name), 1)) || substr(btrim(i.name), 2),
         i.price, i.image_url, i.image_url <> '',
         (select coalesce(max(sort_order), 0) from products) + row_number() over (order by i.name),
         i.id
  from clopos_items i
  join clopos_categories k on k.id = i.category_id and k.app_category_id is not null
  where i.active and not i.ignored and i.price > 0
    and regexp_replace(i.name, '\D', '', 'g') !~ '\d{5,}'
    and i.name !~* '(sinov|snov uchun|probniy|\(copy\)|^zakas)'
    and not exists (select 1 from products p where p.clopos_id = i.id)
  on conflict (id) do nothing;
  get diagnostics added = row_count;

  update products product
  set category_id = category.app_category_id
  from clopos_items item
  join clopos_categories category on category.id = item.category_id
  where product.clopos_id = item.id
    and category.app_category_id is not null
    and product.category_id is distinct from category.app_category_id;

  update products product
  set image_url = item.image_url
  from clopos_items item
  where product.clopos_id = item.id
    and item.image_url <> ''
    and product.image_url is distinct from item.image_url;

  delete from categories category
  where category.id like 'clopos-category-%'
    and not exists (
      select 1 from products product where product.category_id = category.id
    );

  return added;
end;
$$;

create or replace function store_clopos_menu(target text, categories jsonb, items jsonb)
returns integer
language plpgsql
as $$
declare
  item_count integer := jsonb_array_length(items);
begin
  if item_count = 0 then
    raise exception 'SHORT_MENU';
  end if;

  update clopos_categories
  set app_category_id = null, auto_import = true
  where app_category_id like 'clopos-category-%';

  update categories
  set active = false
  where id like 'clopos-category-%' and active;

  insert into clopos_categories (id, name)
  select distinct on (row.id) row.id, row.name
  from jsonb_to_recordset(categories) as row(id integer, name text)
  on conflict (id) do update set name = excluded.name;

  update clopos_categories category
  set app_category_id = (
    select existing.id
    from categories existing
    where lower(btrim(existing.name)) = lower(btrim(category.name))
      and existing.active
    order by existing.sort_order, existing.id
    limit 1
  )
  where category.app_category_id is null
    and category.auto_import
    and exists (
      select 1 from categories existing
      where lower(btrim(existing.name)) = lower(btrim(category.name))
        and existing.active
    );

  insert into clopos_items (id, name, category_id, price, image_url, active)
  select distinct on (row.id) row.id, row.name, category.id, row.price, row.image, row.active
  from jsonb_to_recordset(items) as row(
    id integer, name text, category integer, price integer, image text, active boolean
  )
  left join clopos_categories category on category.id = row.category
  on conflict (id) do update
    set name = excluded.name,
        category_id = excluded.category_id,
        active = excluded.active,
        image_url = case when excluded.image_url <> '' then excluded.image_url else clopos_items.image_url end;

  delete from clopos_stock stock
  where stock.branch_id = target
    and not exists (
      select 1 from jsonb_to_recordset(items) as row(id integer) where row.id = stock.item_id
    );

  insert into clopos_stock (branch_id, item_id, price, active)
  select distinct on (row.id) target, row.id, row.price, row.active and coalesce(row.venue_active, true)
  from jsonb_to_recordset(items) as row(id integer, price integer, active boolean, venue_active boolean)
  on conflict (branch_id, item_id) do update
    set price = excluded.price, active = excluded.active;

  delete from clopos_items item
  where not item.ignored
    and not exists (select 1 from clopos_stock stock where stock.item_id = item.id)
    and not exists (select 1 from products product where product.clopos_id = item.id);

  update clopos_branches set menu_at = now() where branch_id = target;
  return item_count;
end;
$$;

create or replace function store_clopos_stock(target text, items jsonb)
returns integer
language plpgsql
as $$
declare
  before_count integer := (
    select count(*) from clopos_stock where branch_id = target and quantity is not null
  );
  touched integer;
begin
  if jsonb_array_length(items) = 0 and before_count > 0 then
    raise exception 'EMPTY_STOCK';
  end if;

  update clopos_stock stock
  set quantity = incoming.quantity
  from (
    select existing.item_id,
           case when max(row.quantity) is not null then greatest(max(row.quantity), 0) end as quantity
    from clopos_stock existing
    left join jsonb_to_recordset(items) as row(id integer, quantity integer)
      on row.id = existing.item_id
    where existing.branch_id = target
    group by existing.item_id
  ) incoming
  where stock.branch_id = target
    and stock.item_id = incoming.item_id
    and stock.quantity is distinct from incoming.quantity;
  get diagnostics touched = row_count;

  update clopos_branches
  set stock_at = now(), last_error = '', error_at = null
  where branch_id = target;
  return touched;
end;
$$;
