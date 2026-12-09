-- K136 (D305): the web contact form (earmind.vercel.app/support) writes to the same table as the app's Feedback och förslag.
-- A web message has no user (user_id null), type 'contact', source 'web' and an optional reply address.
-- Only the contact edge function (service role) inserts these rows; the app's insert-own policy (user_id = auth.uid())
-- still refuses a null user_id from a client, because null = uid is never true.
alter table public.feedback alter column user_id drop not null;
alter table public.feedback drop constraint if exists feedback_type_check;
alter table public.feedback add constraint feedback_type_check check (type in ('report', 'app', 'suggestion', 'contact'));
alter table public.feedback add column if not exists source text not null default 'app';
alter table public.feedback drop constraint if exists feedback_source_check;
alter table public.feedback add constraint feedback_source_check check (source in ('app', 'web'));
alter table public.feedback add column if not exists contact_email text;
alter table public.feedback drop constraint if exists feedback_contact_email_check;
alter table public.feedback add constraint feedback_contact_email_check check (contact_email is null or char_length(contact_email) <= 254);

-- New columns go last, so create or replace keeps the existing ones in place.
create or replace view public.feedback_admin with (security_invoker = true) as
select id, created_at, type, install_id, mode, persona, app_version, fragment, answer, comment, timings, status,
       source, contact_email
from public.feedback
order by created_at desc;
revoke all on public.feedback_admin from public, anon, authenticated;
grant select on public.feedback_admin to service_role;
