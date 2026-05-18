alter table public.teams
alter column captain_id drop not null;

alter table public.teams
drop constraint if exists teams_captain_id_fkey;

alter table public.teams
add constraint teams_captain_id_fkey
foreign key (captain_id)
references public.profiles(id)
on delete set null;

create or replace function public.delete_my_account_and_data()
returns void
language plpgsql
security definer
as $$
declare
  v_uid uuid;
begin
  v_uid := auth.uid();
  if v_uid is null then
    raise exception 'Utilisateur non authentifie';
  end if;

  delete from public.match_ready_confirmations
  where captain_id = v_uid;

  delete from public.match_validations
  where captain_id = v_uid;

  delete from public.player_match_stats
  where player_id = v_uid;

  delete from public.team_members
  where player_id = v_uid;

  update public.teams
  set captain_id = null,
      is_active = false
  where captain_id = v_uid;

  delete from auth.users
  where id = v_uid;
end;
$$;
