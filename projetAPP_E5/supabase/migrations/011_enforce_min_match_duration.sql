create or replace function public.submit_match_validation(
  p_match_id uuid,
  p_score integer,
  p_result match_result
)
returns void
language plpgsql
security definer
as $$
declare
  v_team_id uuid;
  v_match record;
begin
  select * into v_match from public.matches where id = p_match_id;
  if not found then
    raise exception 'Match introuvable';
  end if;

  if v_match.min_end_at is not null and now() < v_match.min_end_at then
    raise exception 'Fin de match disponible apres la duree minimale';
  end if;

  select t.id into v_team_id
  from public.teams t
  where (t.id = v_match.team_a_id or t.id = v_match.team_b_id)
    and t.captain_id = auth.uid()
  limit 1;

  if v_team_id is null then
    raise exception 'Seul un capitaine participant peut valider';
  end if;

  insert into public.match_validations(match_id, captain_id, team_id, score, result)
  values (p_match_id, auth.uid(), v_team_id, p_score, p_result)
  on conflict (match_id, team_id) do update
    set score = excluded.score,
        result = excluded.result,
        submitted_at = now();

  update public.matches
  set status = 'validation_pending'
  where id = p_match_id
    and status in ('in_progress', 'validation_pending');

  perform public.finalize_match_if_consistent(p_match_id);
end;
$$;
