-- Avtomatik yangilanish: qoldiq har 2 daqiqada, narx va menyu har 30 daqiqada.
create extension if not exists pg_net with schema extensions;
create extension if not exists pg_cron;

-- Jadval bilan clopos-sync funksiyasi o‘rtasidagi maxfiy kalit. Hech qayerda ko‘rsatilmaydi.
select vault.create_secret(encode(extensions.gen_random_bytes(32), 'hex'), 'clopos_sync_key')
where not exists (select 1 from vault.secrets where name = 'clopos_sync_key');

create function private.clopos_tick(mode text) returns void
language plpgsql set search_path = '' as $$
begin
  perform net.http_post(
    url := 'https://mzvufrjrtpmcwekixmjc.supabase.co/functions/v1/clopos-sync',
    headers := jsonb_build_object(
      'content-type', 'application/json',
      'x-sync-key', (select v.decrypted_secret from vault.decrypted_secrets v where v.name = 'clopos_sync_key')
    ),
    body := jsonb_build_object('mode', mode, 'branch', b.branch_id),
    timeout_milliseconds := 90000
  )
  from public.clopos_branches b where b.enabled;

  -- Clopos yarim soatdan beri javob bermasa, eskirgan sonni mijozga ko‘rsatmaymiz.
  update public.product_branch_availability a set quantity = null
  from public.clopos_branches b
  where b.branch_id = a.branch_id and a.quantity is not null
    and (b.stock_at is null or b.stock_at < now() - interval '30 minutes');
end;
$$;
revoke execute on function private.clopos_tick(text) from public, anon, authenticated;

select cron.schedule('clopos-stock', '*/2 * * * *', $$select private.clopos_tick('stock')$$);
select cron.schedule('clopos-menu', '5,35 * * * *', $$select private.clopos_tick('menu')$$);
-- Jadval tarixi bazani to‘ldirib yubormasin.
select cron.schedule('clopos-tozalash', '20 3 * * *',
  $$delete from cron.job_run_details where end_time < now() - interval '3 days'$$);
