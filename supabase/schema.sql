-- =====================================================================
-- Charlie's Tracker — Supabase schema
-- Run this in the Supabase SQL Editor (SQL → New query → paste → Run).
-- Idempotent: safe to re-run.
-- =====================================================================

-- 1. The trackers table — one row per "tracker" (currently just Charlie).
--    `id` IS the secret token. Long random string. Anyone with it can access the row.
create table if not exists public.trackers (
  id          text primary key,
  state       jsonb not null default '{}'::jsonb,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- 2. Auto-update `updated_at` on every change.
create or replace function public.trackers_touch_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists trackers_touch on public.trackers;
create trigger trackers_touch
  before update on public.trackers
  for each row execute function public.trackers_touch_updated_at();

-- 3. Row-Level Security.
--    The frontend will send header `x-tracker-id: <secret>` on every request.
--    Only the row whose id matches that header is visible.
alter table public.trackers enable row level security;

drop policy if exists "tracker_access_by_header" on public.trackers;
create policy "tracker_access_by_header"
  on public.trackers
  for all
  to anon, authenticated
  using  (id = current_setting('request.headers', true)::json->>'x-tracker-id')
  with check (id = current_setting('request.headers', true)::json->>'x-tracker-id');

-- 4. Storage bucket for files (PDFs, images).
--    Private bucket; access governed by storage policies below.
insert into storage.buckets (id, name, public)
values ('tracker-files', 'tracker-files', false)
on conflict (id) do nothing;

-- 5. Storage RLS — files are namespaced under <tracker-id>/...
--    Only requests whose x-tracker-id header matches the first path segment can read/write.
drop policy if exists "tracker_files_access" on storage.objects;
create policy "tracker_files_access"
  on storage.objects
  for all
  to anon, authenticated
  using  (
    bucket_id = 'tracker-files'
    and (storage.foldername(name))[1] = current_setting('request.headers', true)::json->>'x-tracker-id'
  )
  with check (
    bucket_id = 'tracker-files'
    and (storage.foldername(name))[1] = current_setting('request.headers', true)::json->>'x-tracker-id'
  );
