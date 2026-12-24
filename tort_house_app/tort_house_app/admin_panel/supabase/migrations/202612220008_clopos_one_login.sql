-- Clopos bitta brend uchun faqat oxirgi ikkita ulanishni (tokenni) ushlab turadi:
-- to‘rt filial alohida kirsa, birinchi ikkitasi darrov uzilib qoladi (401).
-- Shuning uchun hamma filial eng yangi bitta tokendan foydalanadi, filial x-venue bilan ajraladi.
create or replace function private.clopos_connection(target text) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object(
    'branch', b.branch_id, 'brand', b.brand, 'client_id', b.client_id,
    'venue_id', b.venue_id, 'integrator_id', b.integrator_id,
    'client_secret', (select v.decrypted_secret from vault.decrypted_secrets v
                      where v.name = 'clopos_secret_' || b.branch_id),
    'token', (
      select t.token
      from private.clopos_tokens t
      join public.clopos_branches o on o.branch_id = t.branch_id
      where o.brand = b.brand and o.integrator_id = b.integrator_id
        and t.expires_at > now() + interval '2 minutes'
        -- Filialning o‘z kaliti hali tekshirilmagan bo‘lsa, avval shu kalit bilan kiriladi.
        and exists (select 1 from private.clopos_tokens own where own.branch_id = b.branch_id)
      order by t.expires_at desc
      limit 1
    )
  )
  from public.clopos_branches b where b.branch_id = target;
$$;

-- Qoldiq har 30 soniyada. Hamma filial bitta chaqiruvda yangilanadi.
create or replace function private.clopos_tick(mode text) returns void
language plpgsql set search_path = '' as $$
begin
  if exists (select 1 from public.clopos_branches b where b.enabled) then
    perform net.http_post(
      url := 'https://mzvufrjrtpmcwekixmjc.supabase.co/functions/v1/clopos-sync',
      headers := jsonb_build_object(
        'content-type', 'application/json',
        'x-sync-key', (select v.decrypted_secret from vault.decrypted_secrets v where v.name = 'clopos_sync_key')
      ),
      body := jsonb_build_object('mode', mode),
      timeout_milliseconds := 120000
    );
  end if;

  -- Clopos yarim soatdan beri javob bermasa, eskirgan sonni mijozga ko‘rsatmaymiz.
  update public.product_branch_availability a set quantity = null
  from public.clopos_branches b
  where b.branch_id = a.branch_id and a.quantity is not null
    and (b.stock_at is null or b.stock_at < now() - interval '30 minutes');
end;
$$;

select cron.schedule('clopos-stock', '30 seconds', $$select private.clopos_tick('stock')$$);
