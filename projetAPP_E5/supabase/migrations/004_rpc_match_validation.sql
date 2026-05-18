create or replace function public.set_team_ready(p_match_id uuid)
returns void
language plpgsql
security definer
as $$
declare
  v_match record;
begin
  select * into v_match from public.matches where id = p_match_id;
  if not found then
    raise exception 'Match introuvable';
  end if;

  if v_match.status = 'ready' then
    update public.matches
    set status = 'in_progress',
        started_at = now(),
        min_end_at = now() + interval '5 minutes'
    where id = p_match_id;
  end if;
end;
$$;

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
begin
  select t.id into v_team_id
  from public.teams t
  join public.matches m on m.id = p_match_id
  where (t.id = m.team_a_id or t.id = m.team_b_id)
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

create or replace function public.finalize_match_if_consistent(p_match_id uuid)
returns void
language plpgsql
security definer
as $$
declare
  v_count integer;
  v_win_count integer;
  v_loss_count integer;
  v_top_team uuid;
begin
  select count(*) into v_count from public.match_validations where match_id = p_match_id;
  if v_count < 2 then
    return;
  end if;

  select count(*) into v_win_count from public.match_validations where match_id = p_match_id and result = 'win';
  select count(*) into v_loss_count from public.match_validations where match_id = p_match_id and result = 'loss';

  if v_win_count = 1 and v_loss_count = 1 then
    select team_id into v_top_team from public.match_validations where match_id = p_match_id and result = 'win';
    update public.matches
    set status = 'validated',
        winner_team_id = v_top_team,
        ended_at = now()
    where id = p_match_id;
  else
    update public.matches
    set status = 'disputed'
    where id = p_match_id;
  end if;
end;
$$;
