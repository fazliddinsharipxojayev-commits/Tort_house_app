-- Bo‘sh stop-list xato emas: ulanish ishlayapti, faqat sanalgan mahsulot yo‘q.
-- Panel buni xato deb qizil yozmasdan, nechta mahsulot sanalganini ko‘rsatadi.
alter table public.clopos_branches add column stock_count integer not null default 0;

create or replace function private.clopos_apply() returns void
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
      when not coalesce(k.counted, true) then coalesce(s.quantity, 1) > 0
      when h.known then coalesce(s.quantity, 0) > 0
      -- Filialdan bitta ham qoldiq kelmagan: oxirgi ma’lum holat qoladi. Yangi mahsulot
      -- ko‘rinadi, chunki Clopos’da bo‘sh stop-list «cheklov yo‘q» degani.
      else coalesce(old.in_stock, true)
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
  cross join lateral (
    select exists (
      select 1 from public.clopos_stock t where t.branch_id = b.branch_id and t.quantity is not null
    ) as known
  ) h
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

create or replace function private.clopos_store_stock(target text, items jsonb) returns integer
language plpgsql set search_path = '' as $$
declare
  touched integer;
begin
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
  set stock_at = now(), last_error = '', error_at = null,
      stock_count = (select count(*) from public.clopos_stock s where s.branch_id = target and s.quantity is not null)
  where branch_id = target;
  return touched;
end;
$$;
