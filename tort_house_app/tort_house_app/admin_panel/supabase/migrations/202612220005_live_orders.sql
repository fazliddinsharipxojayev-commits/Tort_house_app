-- Yangi buyurtma admin panelga shu zahoti yetib borishi uchun.
-- Realtime har bir ulanishda orders jadvalining RLS qoidasini tekshiradi:
-- buyurtmani faqat admin_users ro‘yxatidagi hisob ko‘radi.
do $$
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'orders'
  ) then
    alter publication supabase_realtime add table public.orders;
  end if;
end
$$;
