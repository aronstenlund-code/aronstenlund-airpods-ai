-- K140: the table, its RLS and who may call review_credits (read only; no user ids printed).
select json_build_object(
  'table', to_regclass('public.review_accounts') is not null,
  'rls', (select relrowsecurity from pg_class where oid = 'public.review_accounts'::regclass),
  'rows', (select count(*) from public.review_accounts),
  'function_grants', (select json_agg(grantee) from information_schema.routine_privileges where routine_schema = 'public' and routine_name = 'review_credits')
) as k140;
