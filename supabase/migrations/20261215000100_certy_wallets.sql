-- Use a dedicated Certy project. Each Auth identity owns at most one wallet.
begin;

create table public.certy_wallets (
  user_id uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null check (
    jsonb_typeof(data) = 'object' and octet_length(data::text) <= 1048576
  ),
  revision uuid not null default gen_random_uuid(),
  updated_at timestamptz not null default now()
);

alter table public.certy_wallets enable row level security;
revoke all on public.certy_wallets from public, anon, authenticated;
grant select, insert (user_id, data), update (data) on public.certy_wallets
  to authenticated;

create policy certy_read_own on public.certy_wallets
  for select to authenticated using ((select auth.uid()) = user_id);
create policy certy_create_own on public.certy_wallets
  for insert to authenticated with check ((select auth.uid()) = user_id);
create policy certy_edit_own on public.certy_wallets
  for update to authenticated using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- An UPDATE filtered by the previous revision atomically checks for edits
-- from another device. The client cannot set or reuse a revision.
create function public.certy_rotate_revision() returns trigger
language plpgsql security invoker set search_path = ''
as $$
begin
  new.revision := gen_random_uuid();
  new.updated_at := now();
  return new;
end;
$$;
revoke all on function public.certy_rotate_revision() from public, anon, authenticated;
create trigger certy_before_edit before update on public.certy_wallets
  for each row execute function public.certy_rotate_revision();

-- Only the current, still-active session may delete its own account.
-- expected_user binds the request to the account shown in the confirmation UI.
create function public.certy_delete_account(expected_user uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  caller uuid := auth.uid();
begin
  if caller is null or caller is distinct from expected_user or not exists (
    select 1 from auth.sessions
    where user_id = caller and id = (auth.jwt() ->> 'session_id')::uuid
  ) then
    raise exception 'Sign in again to delete this account' using errcode = '42501';
  end if;
  delete from auth.users where id = caller;
end;
$$;
revoke all on function public.certy_delete_account(uuid) from public, anon, authenticated;
grant execute on function public.certy_delete_account(uuid) to authenticated;

commit;
