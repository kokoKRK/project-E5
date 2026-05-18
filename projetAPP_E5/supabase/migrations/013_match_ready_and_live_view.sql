create table if not exists public.match_ready_confirmations (
  match_id uuid not null references public.matches(id) on delete cascade,
  team_id uuid not null references public.teams(id) on delete cascade,
  captain_id uuid not null references public.profiles(id) on delete cascade,
  confirmed_at timestamptz not null default now(),
  primary key (match_id, team_id)
);

alter table public.match_ready_confirmations enable row level security;

drop policy if exists "match_ready_read_all" on public.match_ready_confirmations;
create policy "match_ready_read_all" on public.match_ready_confirmations
for select to authenticated using (true);

create or replace function public.set_team_ready(p_match_id uuid)
returns void
language plpgsql
security definer
as $$
declare
  v_match record;
  v_team_id uuid;
  v_count integer;
begin
  select * into v_match from public.matches where id = p_match_id;
  if not found then
    raise exception 'Match introuvable';
  end if;

  select t.id into v_team_id
  from public.teams t
  where t.captain_id = auth.uid()
    and t.id in (v_match.team_a_id, v_match.team_b_id)
  limit 1;

  if v_team_id is null then
    raise exception 'Seul un capitaine participant peut confirmer';
  end if;

  insert into public.match_ready_confirmations(match_id, team_id, captain_id)
  values (p_match_id, v_team_id, auth.uid())
  on conflict (match_id, team_id) do update
    set captain_id = excluded.captain_id,
        confirmed_at = now();

  select count(*) into v_count
  from public.match_ready_confirmations
  where match_id = p_match_id;

  if v_count >= 2 and v_match.status = 'ready' then
    update public.matches
    set status = 'in_progress',
        started_at = now(),
        min_end_at = now() + interval '5 minutes'
    where id = p_match_id;

    update public.court_queues
    set status = 'in_match',
        last_activity_at = now()
    where court_id = v_match.court_id
      and team_id in (v_match.team_a_id, v_match.team_b_id);
  end if;
end;
$$;

create or replace view public.court_live_view as
select
  c.id as court_id,
  c.name as court_name,
  (
    select json_build_object(
      'match_id', m.id,
      'status', m.status,
      'team_a_id', m.team_a_id,
      'team_b_id', m.team_b_id,
      'team_a', ta.name,
      'team_b', tb.name,
      'min_end_at', m.min_end_at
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
          'status', q.status,
          'wait_minutes', floor(extract(epoch from (now() - q.joined_at)) / 60)::int
        ) order by q.joined_at asc
      ),
      '[]'::json
    )
    from public.court_queues q
    join public.teams t on t.id = q.team_id
    where q.court_id = c.id and q.status in ('waiting', 'ready', 'in_match')
  ) as queue
from public.courts c;
