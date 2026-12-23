-- Riffly starter schema. Run in a new Supabase project's SQL editor.
create extension if not exists pgcrypto;
create table if not exists public.profiles (id uuid primary key references auth.users(id) on delete cascade, username text unique, display_name text, avatar_url text, created_at timestamptz not null default now());
create table if not exists public.artists (id uuid primary key default gen_random_uuid(), name text not null, bio text, image_url text, created_at timestamptz not null default now());
create table if not exists public.albums (id uuid primary key default gen_random_uuid(), artist_id uuid references public.artists(id) on delete set null, title text not null, cover_url text, release_date date, created_at timestamptz not null default now());
create table if not exists public.tracks (id uuid primary key default gen_random_uuid(), album_id uuid references public.albums(id) on delete set null, artist_id uuid references public.artists(id) on delete set null, title text not null, audio_path text not null, cover_url text, duration_seconds integer, rights_confirmed boolean not null default false, published boolean not null default false, created_at timestamptz not null default now());
create table if not exists public.playlists (id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade, name text not null, is_public boolean not null default false, created_at timestamptz not null default now());
create table if not exists public.playlist_tracks (playlist_id uuid not null references public.playlists(id) on delete cascade, track_id uuid not null references public.tracks(id) on delete cascade, position integer not null default 0, added_at timestamptz not null default now(), primary key(playlist_id,track_id));
create table if not exists public.saved_tracks (user_id uuid not null references auth.users(id) on delete cascade, track_id uuid not null references public.tracks(id) on delete cascade, created_at timestamptz not null default now(), primary key(user_id,track_id));
alter table public.profiles enable row level security;
alter table public.artists enable row level security;
alter table public.albums enable row level security;
alter table public.tracks enable row level security;
alter table public.playlists enable row level security;
alter table public.playlist_tracks enable row level security;
alter table public.saved_tracks enable row level security;
create policy "Profiles are publicly readable" on public.profiles for select using (true);
create policy "Users manage own profile" on public.profiles for all using (auth.uid() = id) with check (auth.uid() = id);
create policy "Published artists readable" on public.artists for select using (true);
create policy "Published albums readable" on public.albums for select using (true);
create policy "Published tracks readable" on public.tracks for select using (published = true and rights_confirmed = true);
create policy "Users manage own playlists" on public.playlists for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
create policy "Playlist tracks visible for owned or public playlists" on public.playlist_tracks for select using (exists(select 1 from public.playlists p where p.id=playlist_id and (p.is_public or p.user_id=auth.uid())));
create policy "Users manage tracks in own playlists" on public.playlist_tracks for all using (exists(select 1 from public.playlists p where p.id=playlist_id and p.user_id=auth.uid())) with check (exists(select 1 from public.playlists p where p.id=playlist_id and p.user_id=auth.uid()));
create policy "Users manage own saved tracks" on public.saved_tracks for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Signed-in users may submit private, unreviewed uploads only.
drop policy if exists tracks_submit_own_pending on public.tracks;
create policy tracks_submit_own_pending on public.tracks for insert to authenticated
with check(uploaded_by=auth.uid() and rights_confirmed=false and published=false and (storage.foldername(audio_path))[1]=auth.uid()::text);

-- Add profile fields, ownership metadata and cloud-upload policies for the current app.
alter table public.profiles add column if not exists is_admin boolean not null default false;
alter table public.tracks add column if not exists uploaded_by uuid references auth.users(id) on delete set null;
alter table public.tracks add column if not exists rights_confirmed boolean not null default false;
alter table public.tracks add column if not exists published boolean not null default false;
alter table public.tracks add column if not exists cover_url text;
create index if not exists tracks_public_idx on public.tracks(published,rights_confirmed,created_at desc);

-- Create profile rows for new accounts.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
 insert into public.profiles(id,display_name) values(new.id,coalesce(new.raw_user_meta_data->>'display_name',split_part(new.email,'@',1))) on conflict(id) do nothing;
 return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.artists enable row level security;
alter table public.albums enable row level security;
alter table public.tracks enable row level security;
alter table public.playlists enable row level security;
alter table public.playlist_tracks enable row level security;
alter table public.saved_tracks enable row level security;

drop policy if exists tracks_catalog_read on public.tracks;
create policy tracks_catalog_read on public.tracks for select using(published=true and rights_confirmed=true);
drop policy if exists tracks_owner_read on public.tracks;
create policy tracks_owner_read on public.tracks for select using(uploaded_by=auth.uid());
drop policy if exists tracks_submit_own_pending on public.tracks;
create policy tracks_submit_own_pending on public.tracks for insert to authenticated
with check(uploaded_by=auth.uid() and rights_confirmed=false and published=false and (storage.foldername(audio_path))[1]=auth.uid()::text);

-- Private storage: each account can upload/read/delete only within its own folder.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('music','music',false,52428800,array['audio/mpeg','audio/mp4','audio/aac','audio/ogg','audio/wav','audio/flac','audio/x-flac'])
on conflict(id) do update set public=false,file_size_limit=52428800,allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists riffly_music_insert_own on storage.objects;
create policy riffly_music_insert_own on storage.objects for insert to authenticated with check(bucket_id='music' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists riffly_music_read_own_or_public on storage.objects;
create policy riffly_music_read_own_or_public on storage.objects for select to authenticated using(bucket_id='music' and ((storage.foldername(name))[1]=auth.uid()::text or exists(select 1 from public.tracks t where t.audio_path=name and t.published=true and t.rights_confirmed=true)));
drop policy if exists riffly_music_delete_own on storage.objects;
create policy riffly_music_delete_own on storage.objects for delete to authenticated using(bucket_id='music' and (storage.foldername(name))[1]=auth.uid()::text);

-- Do not grant clients the ability to mark tracks as rights-cleared or publish them.
-- Admin approval must happen through a trusted private operator workflow after documentary review.

-- Protect the privileged is_admin flag: users may edit their own public profile fields only.
drop policy if exists "Users manage own profile" on public.profiles;
drop policy if exists profile_update_self on public.profiles;
create policy profile_update_self on public.profiles
for update to authenticated
using(auth.uid()=id)
with check(auth.uid()=id and is_admin=false);
