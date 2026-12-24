update public.categories
set lead_days = 0
where lead_days > 0;

update public.settings
set value = to_jsonb('Zakaz tortlar 24 soatdan keyin tayyor bo‘ladi'::text)
where key = 'custom_cake_note'
  and value = to_jsonb(
    'Oddiy tort kamida 2 kun, qavatli va to‘y tortlari 1 hafta oldin buyurtma qilinadi'::text
  );

alter function public.create_order(jsonb)
  rename to create_order_before_two_hour_window;

create function public.create_order(payload jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  local_now timestamp := now() at time zone 'Asia/Tashkent';
  v_token uuid;
  v_date date;
  v_time time;
  v_order public.orders;
begin
  if payload is null or jsonb_typeof(payload) <> 'object' then
    raise exception 'BAD_REQUEST';
  end if;

  begin
    v_token := (payload ->> 'token')::uuid;
    v_date := coalesce((payload ->> 'wanted_date')::date, local_now::date);
    v_time := (payload ->> 'wanted_time')::time;
  exception when others then
    raise exception 'BAD_REQUEST';
  end;

  if v_token is null then raise exception 'BAD_REQUEST'; end if;

  select * into v_order
  from public.orders
  where access_token = v_token;
  if found then return public.order_json(v_order); end if;

  if v_time is null or v_date + v_time < local_now + interval '2 hours' then
    raise exception 'TOO_EARLY';
  end if;

  return public.create_order_before_two_hour_window(payload);
end;
$$;

revoke execute on function public.create_order_before_two_hour_window(jsonb)
  from public, anon, authenticated;
revoke execute on function public.create_order(jsonb)
  from public, anon, authenticated;
grant execute on function public.create_order(jsonb) to anon, authenticated;
