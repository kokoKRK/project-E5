create or replace function public.current_queue_mode(p_court_id uuid)
returns game_mode
language sql
as $$
  select t.mode
  from public.court_queues q
  join public.teams t on t.id = q.team_id
  where q.court_id = p_court_id
    and q.status = 'waiting'
  order by q.joined_at asc
  limit 1;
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
    where q.status = 'waiting'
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
        last_activity_at = now();
end;
$$;

create or replace function public.leave_court_queue(
  p_court_id uuid,
  p_team_id uuid
)
returns void
language sql
security definer
as $$
  update public.court_queues
  set status = 'removed',
      last_activity_at = now()
  where court_id = p_court_id
    and team_id = p_team_id
    and status = 'waiting';
$$;

create or replace function public.cleanup_inactive_queue()
returns void
language sql
as $$
  update public.court_queues
  set status = 'removed'
  where status = 'waiting'
    and last_activity_at < now() - interval '5 hours';
$$;
