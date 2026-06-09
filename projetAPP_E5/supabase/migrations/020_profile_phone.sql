-- Téléphone joueur (inscription + SMS OTP)
alter table public.profiles
  add column if not exists phone text;

create index if not exists profiles_phone_idx on public.profiles (phone)
  where phone is not null;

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
    elo,
    rank,
    wins,
    win_streak,
    best_streak
  )
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'pseudo', split_part(coalesce(new.email, ''), '@', 1), 'Joueur'),
    coalesce(new.raw_user_meta_data ->> 'phone', new.phone::text),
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
