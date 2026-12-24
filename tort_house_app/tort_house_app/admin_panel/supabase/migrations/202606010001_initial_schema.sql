create extension if not exists pgcrypto;

create type public.promo_style as enum ('burgundy', 'gold', 'sand');
create type public.order_method as enum ('delivery', 'pickup');
create type public.order_status as enum (
  'accepted',
  'preparing',
  'courier_on_the_way',
  'delivered'
);

create table public.branches (
  id text primary key,
  name text not null,
  active boolean not null default true,
  sort_order integer not null default 0
);

create table public.categories (
  id text primary key,
  name text not null,
  image_key text not null,
  active boolean not null default true,
  sort_order integer not null default 0
);

create table public.products (
  id text primary key,
  category_id text not null references public.categories(id),
  name text not null,
  price integer not null check (price >= 0),
  image_url text not null,
  description text not null default '',
  tag text,
  ingredients text not null default '',
  allergens text not null default '',
  active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table public.product_branch_availability (
  product_id text not null references public.products(id) on delete cascade,
  branch_id text not null references public.branches(id) on delete cascade,
  price_override integer check (price_override is null or price_override >= 0),
  in_stock boolean not null default true,
  primary key (product_id, branch_id)
);

create table public.banners (
  id uuid primary key default gen_random_uuid(),
  image_url text not null,
  title text not null,
  sort_order integer not null default 0,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.promos (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  subtitle text not null,
  code text,
  style public.promo_style not null,
  cta_label text not null,
  cta_action text not null,
  sort_order integer not null default 0,
  active boolean not null default true,
  starts_at timestamptz,
  ends_at timestamptz,
  image_url text
);

create table public.settings (
  key text primary key,
  value jsonb not null
);

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  number text not null unique,
  method public.order_method not null,
  branch_id text not null references public.branches(id),
  customer_phone text,
  address text,
  payment text not null,
  total integer not null check (total >= 0),
  status public.order_status not null default 'accepted',
  created_at timestamptz not null default now()
);

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id text references public.products(id) on delete set null,
  product_name text not null,
  quantity integer not null check (quantity > 0),
  unit_price integer not null check (unit_price >= 0)
);

create table public.custom_cake_requests (
  id uuid primary key default gen_random_uuid(),
  phone text not null,
  request_text text not null,
  status text not null default 'new',
  created_at timestamptz not null default now()
);

create table public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.admin_users
    where user_id = (select auth.uid())
  );
$$;

alter table public.branches enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.product_branch_availability enable row level security;
alter table public.banners enable row level security;
alter table public.promos enable row level security;
alter table public.settings enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.custom_cake_requests enable row level security;
alter table public.admin_users enable row level security;

create policy "Public can read active branches"
on public.branches for select to anon, authenticated
using (active or (select public.is_admin()));

create policy "Public can read active categories"
on public.categories for select to anon, authenticated
using (active or (select public.is_admin()));

create policy "Public can read active products"
on public.products for select to anon, authenticated
using (active or (select public.is_admin()));

create policy "Public can read product availability"
on public.product_branch_availability for select to anon, authenticated
using (in_stock or (select public.is_admin()));

create policy "Public can read active banners"
on public.banners for select to anon, authenticated
using (active or (select public.is_admin()));

create policy "Public can read active promos"
on public.promos for select to anon, authenticated
using (
  active
  and (starts_at is null or starts_at <= now())
  and (ends_at is null or ends_at >= now())
  or (select public.is_admin())
);

create policy "Public can read settings"
on public.settings for select to anon, authenticated
using (true);

create policy "Admins can manage branches"
on public.branches for all to authenticated
using ((select public.is_admin()))
with check ((select public.is_admin()));

create policy "Admins can manage categories"
on public.categories for all to authenticated
using ((select public.is_admin()))
with check ((select public.is_admin()));

create policy "Admins can manage products"
on public.products for all to authenticated
using ((select public.is_admin()))
with check ((select public.is_admin()));

create policy "Admins can manage product availability"
on public.product_branch_availability for all to authenticated
using ((select public.is_admin()))
with check ((select public.is_admin()));

create policy "Admins can manage banners"
on public.banners for all to authenticated
using ((select public.is_admin()))
with check ((select public.is_admin()));

create policy "Admins can manage promos"
on public.promos for all to authenticated
using ((select public.is_admin()))
with check ((select public.is_admin()));

create policy "Admins can manage settings"
on public.settings for all to authenticated
using ((select public.is_admin()))
with check ((select public.is_admin()));

create policy "Admins can manage orders"
on public.orders for all to authenticated
using ((select public.is_admin()))
with check ((select public.is_admin()));

create policy "Admins can manage order items"
on public.order_items for all to authenticated
using ((select public.is_admin()))
with check ((select public.is_admin()));

create policy "Admins can manage cake requests"
on public.custom_cake_requests for all to authenticated
using ((select public.is_admin()))
with check ((select public.is_admin()));

create policy "Admins can read admin users"
on public.admin_users for select to authenticated
using (user_id = (select auth.uid()) or (select public.is_admin()));

insert into storage.buckets (id, name, public)
values
  ('banners', 'banners', true),
  ('products', 'products', true),
  ('promos', 'promos', true)
on conflict (id) do nothing;

create policy "Public can view content images"
on storage.objects for select to anon, authenticated
using (bucket_id in ('banners', 'products', 'promos'));

create policy "Admins can upload content images"
on storage.objects for insert to authenticated
with check (
  bucket_id in ('banners', 'products', 'promos')
  and (select public.is_admin())
);

create policy "Admins can update content images"
on storage.objects for update to authenticated
using (
  bucket_id in ('banners', 'products', 'promos')
  and (select public.is_admin())
)
with check (
  bucket_id in ('banners', 'products', 'promos')
  and (select public.is_admin())
);

create policy "Admins can delete content images"
on storage.objects for delete to authenticated
using (
  bucket_id in ('banners', 'products', 'promos')
  and (select public.is_admin())
);
