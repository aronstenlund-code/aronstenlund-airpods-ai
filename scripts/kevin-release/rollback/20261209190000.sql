-- Rollback of 20261209190000_k137_earmind_products.sql (Kevin moln, 2026-12-12). Removes the four se.earmind.* product
-- rows. Refuses if a purchase or subscription already uses one of them (would lose what was bought).
do $$
begin
  if exists (select 1 from public.credit_ledger where product_id like 'se.earmind.%')
     or exists (select 1 from public.store_subscriptions where product_id like 'se.earmind.%') then
    raise exception 'a purchase uses se.earmind.*: not rolled back';
  end if;
end $$;
delete from public.store_products
 where product_id in ('se.earmind.credits.100', 'se.earmind.credits.500', 'se.earmind.credits.2000', 'se.earmind.sub.week');
delete from supabase_migrations.schema_migrations where version = '20261209190000';
