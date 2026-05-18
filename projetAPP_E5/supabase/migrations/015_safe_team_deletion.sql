create or replace function public.delete_team_safe(p_team_id uuid)
returns void
language plpgsql
security definer
as $$
declare
  v_team record;
begin
  select *
  into v_team
  from public.teams
  where id = p_team_id;

  if not found then
    raise exception 'Equipe introuvable';
  end if;

  if v_team.captain_id <> auth.uid() then
    raise exception 'Seul le capitaine peut supprimer cette equipe';
  end if;

  if exists (
    select 1
    from public.court_queues q
    where q.team_id = p_team_id
      and q.status in ('waiting', 'ready', 'in_match')
  ) then
    raise exception 'Impossible de supprimer une equipe presente dans une file';
  end if;

  if exists (
    select 1
    from public.matches m
    where (m.team_a_id = p_team_id or m.team_b_id = p_team_id)
      and m.status in ('ready', 'in_progress', 'validation_pending')
  ) then
    raise exception 'Impossible de supprimer une equipe engagee dans un match actif';
  end if;

  -- Soft delete to preserve historical FK references in matches.
  update public.teams
  set is_active = false
  where id = p_team_id;
end;
$$;
