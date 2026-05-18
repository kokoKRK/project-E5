create or replace function public.compute_rank(p_elo integer)
returns text
language sql
immutable
as $$
  select case
    when p_elo >= 750 then 'Elite'
    when p_elo >= 500 then 'Diamant'
    when p_elo >= 250 then 'Or'
    when p_elo >= 100 then 'Argent'
    else 'Rookie'
  end;
$$;

create or replace function public.apply_elo_and_stats(p_match_id uuid)
returns void
language plpgsql
security definer
as $$
declare
  v_winner uuid;
begin
  select winner_team_id into v_winner from public.matches where id = p_match_id and status = 'validated';
  if v_winner is null then
    return;
  end if;

  insert into public.player_match_stats(match_id, player_id, delta_elo, is_win)
  select p_match_id, tm.player_id,
         case when tm.team_id = v_winner then 5 else -5 end,
         tm.team_id = v_winner
  from public.team_members tm
  join public.matches m on m.id = p_match_id
  where tm.team_id in (m.team_a_id, m.team_b_id)
  on conflict (match_id, player_id) do nothing;

  update public.profiles p
  set elo = greatest(0, p.elo + s.delta_elo),
      wins = p.wins + case when s.is_win then 1 else 0 end,
      win_streak = case when s.is_win then p.win_streak + 1 else 0 end,
      best_streak = greatest(
        p.best_streak,
        case when s.is_win then p.win_streak + 1 else p.best_streak end
      )
  from public.player_match_stats s
  where s.match_id = p_match_id
    and s.player_id = p.id;

  update public.profiles
  set rank = public.compute_rank(elo)
  where id in (select player_id from public.player_match_stats where match_id = p_match_id);
end;
$$;

create or replace view public.team_elo_view as
select
  t.id as team_id,
  t.name,
  t.mode,
  avg(p.elo)::numeric(10,2) as team_elo_avg
from public.teams t
join public.team_members tm on tm.team_id = t.id
join public.profiles p on p.id = tm.player_id
group by t.id, t.name, t.mode;

create or replace view public.leaderboard_city_view as
select
  p.id,
  p.pseudo,
  p.city,
  p.elo,
  p.rank,
  p.wins,
  p.win_streak,
  p.best_streak
from public.profiles p
order by p.elo desc, p.wins desc;

create or replace view public.court_live_view as
select
  c.id as court_id,
  c.name as court_name,
  (
    select json_build_object(
      'match_id', m.id,
      'status', m.status,
      'team_a', ta.name,
      'team_b', tb.name
    )
    from public.matches m
    join public.teams ta on ta.id = m.team_a_id
    join public.teams tb on tb.id = m.team_b_id
    where m.court_id = c.id and m.status in ('ready', 'in_progress', 'validation_pending')
    order by m.created_at desc
    limit 1
  ) as current_match,
  (
    select coalesce(
      json_agg(
        json_build_object(
          'team_id', t.id,
          'team_name', t.name,
          'mode', t.mode,
          'wait_minutes', floor(extract(epoch from (now() - q.joined_at)) / 60)::int
        ) order by q.joined_at asc
      ),
      '[]'::json
    )
    from public.court_queues q
    join public.teams t on t.id = q.team_id
    where q.court_id = c.id and q.status = 'waiting'
  ) as queue
from public.courts c;
