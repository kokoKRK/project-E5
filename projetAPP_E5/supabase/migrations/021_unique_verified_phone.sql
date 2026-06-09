-- Telephone unique + verification obligatoire a l'inscription
-- (inclut la colonne phone si la migration 020 n'a pas encore ete executee)

alter table public.profiles
  add column if not exists phone text;

alter table public.profiles
  add column if not exists phone_verified boolean not null default false;

-- Un seul compte par numero
create unique index if not exists profiles_phone_unique_idx
  on public.profiles (phone)
  where phone is not null;

create or replace function public.is_phone_available(p_phone text)
returns boolean
language plpgsql
security definer
set search_path = public, auth
as $$
begin
  if p_phone is null or length(trim(p_phone)) = 0 then
    return false;
  end if;

  if exists (
    select 1 from public.profiles
    where phone = p_phone
  ) then
    return false;
  end if;

  if exists (
    select 1 from auth.users
    where phone = p_phone
  ) then
    return false;
  end if;

  return true;
end;
$$;

grant execute on function public.is_phone_available(text) to anon, authenticated;

-- Apres validation SMS (OTP phone_change)
create or replace function public.attach_verified_phone(p_phone text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Utilisateur non authentifie';
  end if;

  if exists (
    select 1 from public.profiles
    where phone = p_phone and id <> v_uid
  ) then
    raise exception 'Ce numero de telephone est deja utilise par un autre compte';
  end if;

  if exists (
    select 1 from auth.users
    where phone = p_phone and id <> v_uid
  ) then
    raise exception 'Ce numero de telephone est deja utilise par un autre compte';
  end if;

  update public.profiles
  set phone = p_phone,
      phone_verified = true
  where id = v_uid;
end;
$$;

grant execute on function public.attach_verified_phone(text) to authenticated;

-- Profil cree sans telephone tant que le SMS n'est pas valide
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (
    id,
    pseudo,
    phone,
    phone_verified,
    elo,
    rank,
    wins,
    win_streak,
    best_streak
  )
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'pseudo', split_part(coalesce(new.email, ''), '@', 1), 'Joueur'),
    null,
    false,
    100,
    'Argent',
    0,
    0,
    0
  )
  on conflict (id) do nothing;
  return new;
end;
$$;
