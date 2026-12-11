create table if not exists public.quiet_leaf_items (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  kind text not null check (kind in ('entry', 'calendar', 'survey')),
  item_id text not null,
  created_at timestamptz not null default now(),
  payload jsonb not null,
  analysis jsonb,
  follow_up text,
  primary key (user_id, kind, item_id)
);

alter table public.quiet_leaf_items enable row level security;
revoke all on public.quiet_leaf_items from public, anon, authenticated;
grant select, insert, update, delete on public.quiet_leaf_items to authenticated;

drop policy if exists "Own diary only" on public.quiet_leaf_items;
create policy "Own diary only" on public.quiet_leaf_items
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Ограничения для записей, отметок календаря и результатов опросников.
begin;
set local lock_timeout = '5s';
alter table public.quiet_leaf_items drop constraint if exists quiet_leaf_items_limits;
alter table public.quiet_leaf_items add constraint quiet_leaf_items_limits check (
  char_length(item_id) between 1 and 64
  and octet_length(payload::text) <= 65536
  and (analysis is null or octet_length(analysis::text) <= 8192)
  and (follow_up is null or char_length(follow_up) <= 500)
  and (kind <> 'calendar' or item_id ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$')
  and (kind <> 'entry' or coalesce(
    jsonb_typeof(payload->'text') = 'string' and char_length(payload->>'text') between 1 and 10000,
    false
  ))
) not valid;
commit;

alter table public.quiet_leaf_items validate constraint quiet_leaf_items_limits;
