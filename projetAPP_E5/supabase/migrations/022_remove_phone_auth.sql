-- Auth email uniquement : retrait telephone profil + RPC SMS

drop function if exists public.attach_verified_phone(text);
drop function if exists public.is_phone_available(text);

drop index if exists public.profiles_phone_unique_idx;
drop index if exists public.profiles_phone_idx;

alter table public.profiles drop column if exists phone_verified;
alter table public.profiles drop column if exists phone;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, pseudo, elo, rank, wins, win_streak, best_streak)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'pseudo', split_part(coalesce(new.email, ''), '@', 1), 'Joueur'),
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
