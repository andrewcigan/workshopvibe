-- Supabase schema for MK1405 vibe-coding masterclass
-- Run this ONCE in your Supabase project's SQL Editor.
-- After running: 20 participants can build apps that read/write isolated data.

-- ============================================================
-- TABLE: entries
-- One row = one piece of data (task, client, payment, note, ...)
-- Each participant filters by their unique app_slug.
-- ============================================================

create table if not exists public.entries (
  id uuid primary key default gen_random_uuid(),
  app_slug text not null,
  entity_type text not null,
  data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Index for fast filtering by participant's app
create index if not exists idx_entries_slug_type
  on public.entries (app_slug, entity_type, created_at desc);

-- ============================================================
-- ROW LEVEL SECURITY
-- We do NOT enable RLS — we want the publishable key to work
-- in browsers without auth context. Isolation is by app_slug filter.
-- ============================================================

alter table public.entries disable row level security;

-- Grant access to anon (which is what publishable key resolves to)
grant select, insert, update, delete on public.entries to anon;
grant usage on schema public to anon;

-- ============================================================
-- REALTIME
-- Enable realtime broadcasts for the entries table.
-- ============================================================

-- Add table to supabase_realtime publication (Supabase enables this by default for new projects,
-- but explicit is safer)
alter publication supabase_realtime add table public.entries;

-- ============================================================
-- TRIGGER: auto-update updated_at on every UPDATE
-- ============================================================

create or replace function public.set_updated_at()
returns trigger as $$
begin
  new.updated_at := now();
  return new;
end;
$$ language plpgsql;

drop trigger if exists trg_entries_updated_at on public.entries;
create trigger trg_entries_updated_at
  before update on public.entries
  for each row execute function public.set_updated_at();

-- ============================================================
-- SANITY CHECK: insert a test row and read it back
-- (uncomment to verify after first run)
-- ============================================================

-- insert into public.entries (app_slug, entity_type, data)
--   values ('test-mk-setup', 'sanity', '{"hello":"world"}'::jsonb);
--
-- select * from public.entries where app_slug = 'test-mk-setup';
--
-- delete from public.entries where app_slug = 'test-mk-setup';

-- ============================================================
-- DONE
-- 20 participants can now write to entries with their own app_slug,
-- and read back via filter. Real-time subscriptions work out of the box.
-- ============================================================
