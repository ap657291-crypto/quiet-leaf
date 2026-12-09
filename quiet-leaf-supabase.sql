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
