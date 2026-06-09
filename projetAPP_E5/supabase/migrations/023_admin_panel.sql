-- Panneau admin : role + statistiques globales (RPC securisee)

alter table public.profiles
  add column if not exists is_admin boolean not null default false;

create or replace function public.prevent_profile_admin_escalation()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if tg_op = 'UPDATE'
     and new.is_admin is distinct from old.is_admin
     and auth.uid() = new.id then
    new.is_admin := old.is_admin;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_prevent_profile_admin_escalation on public.profiles;
create trigger trg_prevent_profile_admin_escalation
before update on public.profiles
for each row
execute function public.prevent_profile_admin_escalation();

create or replace function public.is_current_user_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select is_admin from public.profiles where id = auth.uid()),
    false
  );
$$;

grant execute on function public.is_current_user_admin() to authenticated;

create or replace function public.get_admin_dashboard_stats()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Non authentifie';
  end if;

  if not public.is_current_user_admin() then
    raise exception 'Acces admin refuse';
  end if;

  return jsonb_build_object(
    'players_count',
      (select count(*)::int from public.profiles),
    'teams_active_count',
      (select count(*)::int from public.teams where is_active = true),
    'courts_active_count',
      (select count(*)::int from public.courts where is_active = true),
    'queues_waiting_count',
      (select count(*)::int from public.court_queues where status = 'waiting'),
    'matches_total',
      (select count(*)::int from public.matches),
    'matches_validated',
      (select count(*)::int from public.matches where status = 'validated'),
    'matches_in_progress',
      (select count(*)::int from public.matches where status = 'in_progress'),
    'matches_this_week',
      (select count(*)::int from public.matches
       where created_at >= date_trunc('week', now())),
    'avg_elo',
      coalesce((select round(avg(elo))::int from public.profiles), 0),
    'rank_distribution',
      coalesce(
        (
          select jsonb_agg(
            jsonb_build_object('rank', rank, 'count', cnt)
            order by cnt desc
          )
          from (
            select rank, count(*)::int as cnt
            from public.profiles
            group by rank
          ) r
        ),
        '[]'::jsonb
      ),
    'top_courts',
      coalesce(
        (
          select jsonb_agg(
            jsonb_build_object(
              'court_name', court_name,
              'matches_count', matches_count
            )
            order by matches_count desc
          )
          from (
            select c.name as court_name, count(m.id)::int as matches_count
            from public.courts c
            left join public.matches m
              on m.court_id = c.id and m.status = 'validated'
            group by c.id, c.name
            order by matches_count desc
            limit 5
          ) t
        ),
        '[]'::jsonb
      )
  );
end;
$$;

grant execute on function public.get_admin_dashboard_stats() to authenticated;

-- Promouvoir un admin (SQL Editor) :
-- update public.profiles set is_admin = true where pseudo = 'TON_PSEUDO';
