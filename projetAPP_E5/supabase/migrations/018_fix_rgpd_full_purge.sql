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

  -- Remove user-linked records first to avoid FK restrictions.
  delete from public.match_ready_confirmations where captain_id = v_uid;
  delete from public.match_validations where captain_id = v_uid;
  delete from public.player_match_stats where player_id = v_uid;
  delete from public.team_members where player_id = v_uid;

  -- If user was captain, keep team history but detach captain and archive team.
  update public.teams
  set captain_id = null,
      is_active = false
  where captain_id = v_uid;

  -- Purge profile data (stats, pseudo, etc.).
  delete from public.profiles where id = v_uid;

  -- Best-effort cleanup in auth schema.
  delete from auth.sessions where user_id = v_uid;
  delete from auth.identities where user_id = v_uid;
  delete from auth.users where id = v_uid;
end;
$$;
