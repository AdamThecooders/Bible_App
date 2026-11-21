-- Phase 2 Schema & RLS Migration (Modules 5, 6, 7 & Cloud Notes Sync)

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null default 'Reader',
  bio text not null default '',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.notes (
  id uuid primary key,
  owner_id uuid not null references auth.users (id) on delete cascade,
  title text not null,
  body text not null default '',
  category text not null default 'General',
  anchors jsonb not null default '[]'::jsonb,
  updated_at timestamptz not null default now(),
  is_deleted boolean not null default false
);

create index if not exists idx_notes_owner_updated
  on public.notes (owner_id, updated_at desc);

create table if not exists public.shared_note_packs (
  code text primary key,
  owner_id uuid not null references auth.users (id) on delete cascade,
  title text not null,
  is_public boolean not null default false,
  payload jsonb not null,
  note_count integer not null default 0,
  created_at timestamptz not null default now()
);

create index if not exists idx_shared_packs_owner
  on public.shared_note_packs (owner_id, created_at desc);

create index if not exists idx_shared_packs_public_owner
  on public.shared_note_packs (owner_id, created_at desc)
  where is_public = true;

-- Enable Row-Level Security on all exposed tables
alter table public.profiles enable row level security;
alter table public.notes enable row level security;
alter table public.shared_note_packs enable row level security;

-- Profiles RLS
create policy profiles_select_authenticated
  on public.profiles for select
  to authenticated
  using (true);

create policy profiles_insert_own
  on public.profiles for insert
  to authenticated
  with check ((select auth.uid()) = id);

create policy profiles_update_own
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Notes RLS (strictly owner-scoped)
create policy notes_select_own
  on public.notes for select
  to authenticated
  using ((select auth.uid()) = owner_id);

create policy notes_insert_own
  on public.notes for insert
  to authenticated
  with check ((select auth.uid()) = owner_id);

create policy notes_update_own
  on public.notes for update
  to authenticated
  using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);

create policy notes_delete_own
  on public.notes for delete
  to authenticated
  using ((select auth.uid()) = owner_id);

-- Shared Note Packs RLS (Rule 5: Private packs are never listable by other users)
create policy shared_packs_select_owner_or_public
  on public.shared_note_packs for select
  to authenticated
  using (
    (select auth.uid()) = owner_id
    or is_public = true
  );

create policy shared_packs_insert_own
  on public.shared_note_packs for insert
  to authenticated
  with check ((select auth.uid()) = owner_id);

create policy shared_packs_update_own
  on public.shared_note_packs for update
  to authenticated
  using ((select auth.uid()) = owner_id)
  with check ((select auth.uid()) = owner_id);

create policy shared_packs_delete_own
  on public.shared_note_packs for delete
  to authenticated
  using ((select auth.uid()) = owner_id);

-- Exact-code lookup RPC allowing authenticated users to import a known Private or Public code
create or replace function public.import_pack(p_code text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_row public.shared_note_packs%rowtype;
begin
  if (select auth.uid()) is null then
    raise exception 'Authentication required';
  end if;

  select *
  into v_row
  from public.shared_note_packs
  where code = upper(trim(p_code));

  if not found then
    return null;
  end if;

  return jsonb_build_object(
    'code', v_row.code,
    'title', v_row.title,
    'is_public', v_row.is_public,
    'notes', coalesce(v_row.payload -> 'notes', '[]'::jsonb)
  );
end;
$$;

revoke all on function public.import_pack(text) from public;
grant execute on function public.import_pack(text) to authenticated;

-- Auto-create profile row when a new user registers
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), 'Reader')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
