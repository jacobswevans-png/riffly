-- Riffly production-oriented starter schema. Run once in Supabase SQL Editor.
create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 username text unique check (username is null or length(username) between 3 and 24),
 display_name text, avatar_url text, is_admin boolean not null default false,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.artists (
 id uuid primary key default gen_random_uuid(), name text not null,
 bio text, image_url text, created_at timestamptz not null default now()
);
create table if not exists public.albums (
 id uuid primary key default gen_random_uuid(), artist_id uuid references public.artists(id) on delete set null,
 title text not null, cover_url text, release_date date, created_at timestamptz not null default now()
);
create table if not exists public.tracks (
 id uuid primary key default gen_random_uuid(), album_id uuid references public.albums(id) on delete set null,
 artist_id uuid references public.artists(id) on delete set null, uploaded_by uuid references auth.users(id) on delete set null,
 title text not null check(length(title) between 1 and 160), audio_path text not null unique,
 cover_url text, duration_seconds integer check(duration_seconds is null or duration_seconds between 1 and 3600),
 rights_confirmed boolean not null default false, published boolean not null default false,
 created_at timestamptz not null default now()
);
create table if not exists public.playlists (
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 name text not null check(length(name) between 1 and 80), description text, cover_url text,
 is_public boolean not null default false, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.playlist_tracks (
 playlist_id uuid not null references public.playlists(id) on delete cascade,
 track_id uuid not null references public.tracks(id) on delete cascade,
 position integer not null default 0, added_at timestamptz not null default now(), primary key(playlist_id,track_id)
);
create table if not exists public.saved_tracks (
 user_id uuid not null references auth.users(id) on delete cascade,
 track_id uuid not null references public.tracks(id) on delete cascade,
 created_at timestamptz not null default now(), primary key(user_id,track_id)
);
create table if not exists public.follows (
 follower_id uuid not null references auth.users(id) on delete cascade,
 artist_id uuid not null references public.artists(id) on delete cascade,
 created_at timestamptz not null default now(), primary key(follower_id,artist_id)
);
create index if not exists tracks_public_idx on public.tracks(published,rights_confirmed,created_at desc);
create index if not exists playlists_user_idx on public.playlists(user_id,created_at desc);
create index if not exists playlist_tracks_order_idx on public.playlist_tracks(playlist_id,position);

-- Profile row is created automatically on signup.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin insert into public.profiles(id,display_name) values(new.id,coalesce(new.raw_user_meta_data->>'display_name',split_part(new.email,'@',1))) on conflict(id) do nothing; return new; end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.artists enable row level security;
alter table public.albums enable row level security;
alter table public.tracks enable row level security;
alter table public.playlists enable row level security;
alter table public.playlist_tracks enable row level security;
alter table public.saved_tracks enable row level security;
alter table public.follows enable row level security;

drop policy if exists profile_read on public.profiles;
create policy profile_read on public.profiles for select using (true);
drop policy if exists profile_update_self on public.profiles;
create policy profile_update_self on public.profiles for update using(auth.uid()=id) with check(auth.uid()=id and is_admin=false);
drop policy if exists artists_read on public.artists;
create policy artists_read on public.artists for select using(true);
drop policy if exists albums_read on public.albums;
create policy albums_read on public.albums for select using(true);
drop policy if exists tracks_catalog_read on public.tracks;
create policy tracks_catalog_read on public.tracks for select using(published=true and rights_confirmed=true);
drop policy if exists tracks_owner_read on public.tracks;
create policy tracks_owner_read on public.tracks for select using(uploaded_by=auth.uid());
drop policy if exists playlists_read on public.playlists;
create policy playlists_read on public.playlists for select using(is_public=true or user_id=auth.uid());
drop policy if exists playlists_owner_write on public.playlists;
create policy playlists_owner_write on public.playlists for all using(user_id=auth.uid()) with check(user_id=auth.uid());
drop policy if exists playlist_tracks_read on public.playlist_tracks;
create policy playlist_tracks_read on public.playlist_tracks for select using(exists(select 1 from public.playlists p where p.id=playlist_id and (p.is_public or p.user_id=auth.uid())));
drop policy if exists playlist_tracks_owner_write on public.playlist_tracks;
create policy playlist_tracks_owner_write on public.playlist_tracks for all using(exists(select 1 from public.playlists p where p.id=playlist_id and p.user_id=auth.uid())) with check(exists(select 1 from public.playlists p where p.id=playlist_id and p.user_id=auth.uid()));
drop policy if exists saved_tracks_owner on public.saved_tracks;
create policy saved_tracks_owner on public.saved_tracks for all using(user_id=auth.uid()) with check(user_id=auth.uid());
drop policy if exists follows_read on public.follows;
create policy follows_read on public.follows for select using(true);
drop policy if exists follows_owner on public.follows;
create policy follows_owner on public.follows for all using(follower_id=auth.uid()) with check(follower_id=auth.uid());

-- Private audio bucket: uploads are private until an authorised admin publishes a track.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values('music','music',false,52428800,array['audio/mpeg','audio/mp4','audio/aac','audio/ogg','audio/wav','audio/flac','audio/x-flac'])
on conflict(id) do update set public=false,file_size_limit=52428800,allowed_mime_types=excluded.allowed_mime_types;
drop policy if exists music_upload_own_folder on storage.objects;
create policy music_upload_own_folder on storage.objects for insert to authenticated with check(bucket_id='music' and (storage.foldername(name))[1]=auth.uid()::text);
drop policy if exists music_read_published_or_owner on storage.objects;
create policy music_read_published_or_owner on storage.objects for select to authenticated using(bucket_id='music' and ((storage.foldername(name))[1]=auth.uid()::text or exists(select 1 from public.tracks t where t.audio_path=name and t.published=true and t.rights_confirmed=true)));
drop policy if exists music_delete_own on storage.objects;
create policy music_delete_own on storage.objects for delete to authenticated using(bucket_id='music' and (storage.foldername(name))[1]=auth.uid()::text);

-- IMPORTANT: never set rights_confirmed or is_admin from a public client. Admin approval must be done
-- through a trusted, private operator workflow after verifying ownership/licensing documents.
