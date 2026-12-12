-- K140 (D320, Oscar's H1): Apple's reviewer account gets credits on the server, no purchase needed. Like credit_admins
-- (K93): only service_role reaches the table (RLS on, no policies, no grants to anon/authenticated); rows are added by
-- an agent for the reviewer's account, never by the app. No login data here: the account itself lives in Auth.
create table if not exists public.review_accounts (
  user_id uuid primary key references auth.users (id) on delete cascade,
  credits integer not null default 20000 check (credits between 0 and 100000),
  note text check (char_length(note) <= 200),
  created_at timestamptz not null default now()
);
alter table public.review_accounts enable row level security;
revoke all on public.review_accounts from public, anon, authenticated;
grant all on public.review_accounts to service_role;

create or replace function public.review_credits(p_user uuid)
returns integer
language sql stable security invoker set search_path = public as $$
  select credits from public.review_accounts where user_id = p_user
$$;
revoke all on function public.review_credits(uuid) from public, anon, authenticated;
grant execute on function public.review_credits(uuid) to service_role;
