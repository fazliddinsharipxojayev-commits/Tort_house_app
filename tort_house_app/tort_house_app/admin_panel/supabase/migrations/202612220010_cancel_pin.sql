-- Tayyor bo‘lgan (yoki topshirilgan) buyurtma faqat parol bilan bekor qilinadi.
-- Parolni panel emas, baza tekshiradi. U `settings`da turmaydi: u jadvalni ilova ham o‘qiydi.

alter table public.orders add column if not exists was_ready boolean not null default false;

update public.orders set was_ready = true
where status in ('ready', 'courier_on_the_way', 'delivered') and not was_ready;

create table if not exists private.panel_pins (
  name text primary key,
  pin text not null check (pin ~ '^\d{4,8}$')
);
alter table private.panel_pins enable row level security;
revoke all on private.panel_pins from public, anon, authenticated;
insert into private.panel_pins (name, pin) values ('cancel', '1111') on conflict (name) do nothing;

-- `was_ready` bir marta yoqilgach o‘chmaydi: holatni orqaga qaytarib, parolsiz bekor qilib bo‘lmaydi.
create or replace function private.orders_cancel_guard()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.was_ready := old.was_ready or new.status in ('ready', 'courier_on_the_way', 'delivered');
  -- Panel to‘g‘ridan-to‘g‘ri yozganda rol `authenticated` bo‘ladi, `admin_cancel_order` ichida esa yo‘q.
  if new.status = 'cancelled' and old.status <> 'cancelled' and old.was_ready
     and current_user in ('anon', 'authenticated') then
    raise exception 'CANCEL_PIN';
  end if;
  return new;
end;
$$;
revoke execute on function private.orders_cancel_guard() from public, anon, authenticated;

create or replace trigger orders_cancel_guard
  before update on public.orders
  for each row execute function private.orders_cancel_guard();

create or replace function public.admin_cancel_order(target uuid, pin text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not (select public.is_admin()) then raise exception 'FORBIDDEN'; end if;
  if not exists (
    select 1 from private.panel_pins p where p.name = 'cancel' and p.pin = admin_cancel_order.pin
  ) then
    raise exception 'BAD_PIN';
  end if;
  update public.orders set status = 'cancelled' where id = target;
  if not found then raise exception 'NOT_FOUND'; end if;
end;
$$;
revoke execute on function public.admin_cancel_order(uuid, text) from public, anon;
grant execute on function public.admin_cancel_order(uuid, text) to authenticated;
