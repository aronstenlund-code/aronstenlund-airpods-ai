-- Rollback of 20261212150000_k140_review_accounts.sql (Kevin moln, 2026-12-12). Refuses if the table has rows (D322:
-- it should be empty and unused). The functions from before K140 never read it, so they work with or without it.
do $$
begin
  if to_regclass('public.review_accounts') is not null and exists (select 1 from public.review_accounts) then
    raise exception 'review_accounts has rows: not rolled back (would lose data)';
  end if;
end $$;
drop function if exists public.review_credits(uuid);
drop table if exists public.review_accounts;
delete from supabase_migrations.schema_migrations where version = '20261212150000';
