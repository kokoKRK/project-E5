create or replace function public.try_prepare_match(p_court_id uuid)
returns void
language plpgsql
security definer
as $$
declare
  v_team_a uuid;
  v_team_b uuid;
  v_mode game_mode;
begin
  if exists (
    select 1
    from public.matches m
    where m.court_id = p_court_id
      and m.status in ('ready', 'in_progress', 'validation_pending')
  ) then
    return;
  end if;

  select q.team_id
  into v_team_a
  from public.court_queues q
  where q.court_id = p_court_id
    and q.status = 'waiting'
  order by q.joined_at asc
  limit 1;

  select q.team_id
  into v_team_b
  from public.court_queues q
  where q.court_id = p_court_id
    and q.status = 'waiting'
    and q.team_id <> v_team_a
  order by q.joined_at asc
  limit 1;

  if v_team_a is null or v_team_b is null then
    return;
  end if;

  select mode into v_mode from public.teams where id = v_team_a;

  insert into public.matches(court_id, team_a_id, team_b_id, mode, status)
  values (p_court_id, v_team_a, v_team_b, v_mode, 'ready');

  update public.court_queues
  set status = 'ready',
      last_activity_at = now()
  where court_id = p_court_id
    and team_id in (v_team_a, v_team_b)
    and status = 'waiting';
end;
$$;

create or replace function public.join_court_queue(
  p_court_id uuid,
  p_team_id uuid,
  p_user_lat double precision,
  p_user_lng double precision
)
returns void
language plpgsql
security definer
as $$
declare
  v_mode game_mode;
  v_team_mode game_mode;
begin
  select mode into v_team_mode from public.teams where id = p_team_id;

  select public.current_queue_mode(p_court_id) into v_mode;
  if v_mode is not null and v_mode <> v_team_mode then
    raise exception 'Mode incompatible avec la file du terrain';
  end if;

  if exists (
    select 1
    from public.court_queues q
    where q.status in ('waiting', 'ready', 'in_match')
      and exists (
        select 1
        from public.team_members tm
        where tm.team_id = p_team_id
          and tm.player_id in (
            select tm2.player_id from public.team_members tm2 where tm2.team_id = q.team_id
          )
      )
  ) then
    raise exception 'Un joueur de cette equipe est deja engage dans une autre file';
  end if;

  insert into public.court_queues(court_id, team_id, status)
  values (p_court_id, p_team_id, 'waiting')
  on conflict (court_id, team_id) do update
    set status = 'waiting',
        last_activity_at = now(),
        joined_at = now();

  perform public.try_prepare_match(p_court_id);
end;
$$;

create or replace function public.leave_court_queue(
  p_court_id uuid,
  p_team_id uuid
)
returns void
language plpgsql
security definer
as $$
begin
  update public.court_queues
  set status = 'removed',
      last_activity_at = now()
  where court_id = p_court_id
    and team_id = p_team_id
    and status in ('waiting', 'ready');

  perform public.try_prepare_match(p_court_id);
end;
$$;

create or replace function public.rotate_winner_stays(p_match_id uuid)
returns void
language plpgsql
security definer
as $$
declare
  v_match record;
  v_loser uuid;
  v_challenger uuid;
begin
  select * into v_match from public.matches where id = p_match_id;
  if not found or v_match.winner_team_id is null then
    return;
  end if;

  v_loser := case
    when v_match.team_a_id = v_match.winner_team_id then v_match.team_b_id
    else v_match.team_a_id
  end;

  update public.court_queues
  set status = 'removed',
      last_activity_at = now()
  where court_id = v_match.court_id
    and team_id in (v_match.winner_team_id, v_loser)
    and status in ('waiting', 'ready', 'in_match');

  select q.team_id
  into v_challenger
  from public.court_queues q
  where q.court_id = v_match.court_id
    and q.status = 'waiting'
  order by q.joined_at asc
  limit 1;

  if v_challenger is not null then
    insert into public.court_queues(court_id, team_id, status, joined_at, last_activity_at)
    values (v_match.court_id, v_match.winner_team_id, 'ready', now(), now())
    on conflict (court_id, team_id) do update
      set status = 'ready',
          last_activity_at = now();

    update public.court_queues
    set status = 'ready',
        last_activity_at = now()
    where court_id = v_match.court_id
      and team_id = v_challenger
      and status = 'waiting';

    insert into public.matches(court_id, team_a_id, team_b_id, mode, status)
    values (
      v_match.court_id,
      v_match.winner_team_id,
      v_challenger,
      v_match.mode,
      'ready'
    );
  else
    insert into public.court_queues(court_id, team_id, status, joined_at, last_activity_at)
    values (v_match.court_id, v_match.winner_team_id, 'waiting', now(), now())
    on conflict (court_id, team_id) do update
      set status = 'waiting',
          joined_at = now(),
          last_activity_at = now();
  end if;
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
  v_win_score integer;
  v_loss_score integer;
begin
  select count(*) into v_count from public.match_validations where match_id = p_match_id;
  if v_count < 2 then
    return;
  end if;

  select count(*) into v_win_count from public.match_validations where match_id = p_match_id and result = 'win';
  select count(*) into v_loss_count from public.match_validations where match_id = p_match_id and result = 'loss';

  select score into v_win_score
  from public.match_validations
  where match_id = p_match_id and result = 'win'
  limit 1;

  select score into v_loss_score
  from public.match_validations
  where match_id = p_match_id and result = 'loss'
  limit 1;

  if v_win_count = 1 and v_loss_count = 1 and v_win_score > v_loss_score then
    select team_id into v_top_team from public.match_validations where match_id = p_match_id and result = 'win';
    update public.matches
    set status = 'validated',
        winner_team_id = v_top_team,
        ended_at = now()
    where id = p_match_id;

    perform public.rotate_winner_stays(p_match_id);
  else
    update public.matches
    set status = 'disputed'
    where id = p_match_id;
  end if;
end;
$$;
