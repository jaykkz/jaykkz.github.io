-- ============================================================
-- Carnet de Rouille : base de données du mode crew
-- À coller dans Supabase > SQL Editor > New query, puis « Run ».
-- On peut le relancer sans risque : il ne casse rien de ce qui existe.
-- ============================================================

-- 1. Tables -------------------------------------------------------

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  pseudo text unique not null check (pseudo ~ '^[a-z0-9_.-]{3,20}$'),
  created_at timestamptz not null default now()
);

create table if not exists public.crews (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 40),
  owner uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.crew_members (
  crew_id uuid not null references public.crews(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'member' check (role in ('owner','member')),
  status text not null default 'invited' check (status in ('invited','active')),
  invited_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (crew_id, user_id)
);

create table if not exists public.shared_items (
  crew_id uuid not null references public.crews(id) on delete cascade,
  id text not null check (char_length(id) <= 80),
  kind text not null check (kind in ('spot','note','shape')),
  data jsonb not null check (pg_column_size(data) < 200000),
  author uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  updated_at timestamptz not null default now(),
  primary key (crew_id, id)
);

-- 2. Fonctions d'aide (security definer : évitent les boucles de règles)

create or replace function public.is_crew_member(c uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.crew_members m
                 where m.crew_id = c and m.user_id = auth.uid() and m.status = 'active');
$$;

create or replace function public.is_crew_invited(c uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.crew_members m
                 where m.crew_id = c and m.user_id = auth.uid() and m.status = 'invited');
$$;

create or replace function public.is_crew_owner(c uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.crews where id = c and owner = auth.uid());
$$;

-- 3. Automatismes -------------------------------------------------

-- Crée le profil (pseudo) à l'inscription
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, pseudo) values (new.id, lower(new.raw_user_meta_data->>'pseudo'));
  return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Le créateur d'un crew en devient automatiquement le fondateur
create or replace function public.handle_new_crew() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.crew_members (crew_id, user_id, role, status) values (new.id, new.owner, 'owner', 'active');
  return new;
end; $$;
drop trigger if exists on_crew_created on public.crews;
create trigger on_crew_created after insert on public.crews
  for each row execute function public.handle_new_crew();

-- 4. Droits de base pour les membres connectés (les règles ci-dessous filtrent ensuite ligne par ligne)
grant usage on schema public to authenticated;
grant select on public.profiles to authenticated;
grant select, insert, update, delete on public.crews, public.crew_members, public.shared_items to authenticated;
grant execute on function public.is_crew_member(uuid), public.is_crew_invited(uuid), public.is_crew_owner(uuid) to authenticated;

-- 5. Règles d'accès (Row Level Security) ---------------------------

alter table public.profiles     enable row level security;
alter table public.crews        enable row level security;
alter table public.crew_members enable row level security;
alter table public.shared_items enable row level security;

-- Profils : un membre connecté peut lire les pseudos (pour inviter). Personne ne les modifie.
drop policy if exists "profils lisibles" on public.profiles;
create policy "profils lisibles" on public.profiles for select to authenticated using (true);

-- Crews
drop policy if exists "crews visibles" on public.crews;
create policy "crews visibles" on public.crews for select to authenticated
  using (public.is_crew_member(id) or public.is_crew_invited(id) or owner = auth.uid());
drop policy if exists "crews creation" on public.crews;
create policy "crews creation" on public.crews for insert to authenticated
  with check (owner = auth.uid());
drop policy if exists "crews renommage" on public.crews;
create policy "crews renommage" on public.crews for update to authenticated
  using (owner = auth.uid()) with check (owner = auth.uid());
drop policy if exists "crews suppression" on public.crews;
create policy "crews suppression" on public.crews for delete to authenticated
  using (owner = auth.uid());

-- Membres : on voit les membres de ses crews et ses propres invitations
drop policy if exists "membres visibles" on public.crew_members;
create policy "membres visibles" on public.crew_members for select to authenticated
  using (user_id = auth.uid() or public.is_crew_member(crew_id));
-- Un membre actif peut inviter quelqu'un (seulement comme invité simple)
drop policy if exists "inviter" on public.crew_members;
create policy "inviter" on public.crew_members for insert to authenticated
  with check (public.is_crew_member(crew_id) and status = 'invited' and role = 'member' and invited_by = auth.uid());
-- L'invité accepte sa propre invitation
drop policy if exists "accepter" on public.crew_members;
create policy "accepter" on public.crew_members for update to authenticated
  using (user_id = auth.uid() and status = 'invited')
  with check (user_id = auth.uid() and status = 'active' and role = 'member');
-- On quitte soi-même, ou le fondateur retire quelqu'un
drop policy if exists "quitter ou retirer" on public.crew_members;
create policy "quitter ou retirer" on public.crew_members for delete to authenticated
  using (user_id = auth.uid() or public.is_crew_owner(crew_id));

-- Éléments partagés : visibles par les membres actifs, modifiables par leur auteur
drop policy if exists "partages visibles" on public.shared_items;
create policy "partages visibles" on public.shared_items for select to authenticated
  using (public.is_crew_member(crew_id));
drop policy if exists "partager" on public.shared_items;
create policy "partager" on public.shared_items for insert to authenticated
  with check (public.is_crew_member(crew_id) and author = auth.uid());
drop policy if exists "modifier son partage" on public.shared_items;
create policy "modifier son partage" on public.shared_items for update to authenticated
  using (public.is_crew_member(crew_id) and author = auth.uid())
  with check (public.is_crew_member(crew_id) and author = auth.uid());
drop policy if exists "retirer un partage" on public.shared_items;
create policy "retirer un partage" on public.shared_items for delete to authenticated
  using (author = auth.uid() or public.is_crew_owner(crew_id));

-- 6. Temps réel (la carte se met à jour toute seule) ---------------

do $$
begin
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'shared_items') then
    alter publication supabase_realtime add table public.shared_items;
  end if;
end $$;

-- 7. Photos du crew (stockage privé) --------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('crew-photos', 'crew-photos', false, 5242880, array['image/jpeg','image/png','image/webp'])
on conflict (id) do nothing;

drop policy if exists "photos crew lecture" on storage.objects;
create policy "photos crew lecture" on storage.objects for select to authenticated
  using (bucket_id = 'crew-photos' and public.is_crew_member(((storage.foldername(name))[1])::uuid));
drop policy if exists "photos crew envoi" on storage.objects;
create policy "photos crew envoi" on storage.objects for insert to authenticated
  with check (bucket_id = 'crew-photos' and public.is_crew_member(((storage.foldername(name))[1])::uuid));
drop policy if exists "photos crew remplacement" on storage.objects;
create policy "photos crew remplacement" on storage.objects for update to authenticated
  using (bucket_id = 'crew-photos' and public.is_crew_member(((storage.foldername(name))[1])::uuid));
drop policy if exists "photos crew suppression" on storage.objects;
create policy "photos crew suppression" on storage.objects for delete to authenticated
  using (bucket_id = 'crew-photos' and public.is_crew_member(((storage.foldername(name))[1])::uuid));
