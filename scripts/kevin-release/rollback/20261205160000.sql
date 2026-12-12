-- Rollback of 20261205160000_k136_web_contact.sql (Kevin moln, 2026-12-12). Puts the view and the table back as they
-- were before K136. Refuses if a web message (type contact or source web) exists: those rows have no user and would be
-- lost (D: never delete data without Aron). The functions from before K136 do not use the new columns.
do $$
begin
  if exists (select 1 from public.feedback where type = 'contact' or source = 'web' or user_id is null) then
    raise exception 'feedback has web messages: not rolled back (would lose data)';
  end if;
end $$;
drop view if exists public.feedback_admin;
create view public.feedback_admin with (security_invoker = true) as
select id, created_at, type, install_id, mode, persona, app_version, fragment, answer, comment, timings, status
from public.feedback
order by created_at desc;
revoke all on public.feedback_admin from public, anon, authenticated;
grant select on public.feedback_admin to service_role;
alter table public.feedback drop constraint if exists feedback_contact_email_check;
alter table public.feedback drop column if exists contact_email;
alter table public.feedback drop constraint if exists feedback_source_check;
alter table public.feedback drop column if exists source;
alter table public.feedback drop constraint if exists feedback_type_check;
alter table public.feedback add constraint feedback_type_check check (type in ('report', 'app', 'suggestion'));
alter table public.feedback alter column user_id set not null;
delete from supabase_migrations.schema_migrations where version = '20261205160000';
