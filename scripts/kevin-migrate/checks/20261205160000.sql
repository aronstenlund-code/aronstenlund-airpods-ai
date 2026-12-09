-- K136: the feedback columns, the type/source checks and the admin view's columns (read only).
select json_build_object(
  'user_id_nullable', (select is_nullable from information_schema.columns where table_schema = 'public' and table_name = 'feedback' and column_name = 'user_id'),
  'feedback_columns', (select json_agg(column_name order by ordinal_position) from information_schema.columns where table_schema = 'public' and table_name = 'feedback' and column_name in ('source', 'contact_email')),
  'checks', (select json_object_agg(conname, pg_get_constraintdef(oid)) from pg_constraint where conrelid = 'public.feedback'::regclass and conname in ('feedback_type_check', 'feedback_source_check', 'feedback_contact_email_check')),
  'view_columns', (select json_agg(column_name order by ordinal_position) from information_schema.columns where table_schema = 'public' and table_name = 'feedback_admin'),
  'view_grants', (select json_agg(grantee || ':' || privilege_type) from information_schema.role_table_grants where table_schema = 'public' and table_name = 'feedback_admin'),
  'contact_rows', (select count(*) from public.feedback where type = 'contact')
) as k136;
