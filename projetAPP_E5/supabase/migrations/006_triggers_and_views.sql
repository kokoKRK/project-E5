create or replace function public.on_match_validated_apply_stats()
returns trigger
language plpgsql
as $$
begin
  if new.status = 'validated' and old.status is distinct from new.status then
    perform public.apply_elo_and_stats(new.id);
  end if;
  return new;
end;
$$;

drop trigger if exists trg_apply_stats_after_match on public.matches;
create trigger trg_apply_stats_after_match
after update on public.matches
for each row
execute function public.on_match_validated_apply_stats();

create or replace function public.reset_team_stats_on_composition_change()
returns trigger
language plpgsql
as $$
begin
  update public.teams set is_active = true where id = coalesce(new.team_id, old.team_id);
  return coalesce(new, old);
end;
$$;

drop trigger if exists trg_reset_team_on_member_change on public.team_members;
create trigger trg_reset_team_on_member_change
after insert or delete on public.team_members
for each row
execute function public.reset_team_stats_on_composition_change();

create or replace view public.leaderboard_court_view as
select
  c.id as court_id,
  c.name as court_name,
  p.id as player_id,
  p.pseudo,
  p.elo,
  count(case when s.is_win then 1 end) as wins_on_court
from public.courts c
join public.matches m on m.court_id = c.id and m.status = 'validated'
join public.player_match_stats s on s.match_id = m.id
join public.profiles p on p.id = s.player_id
group by c.id, c.name, p.id, p.pseudo, p.elo;
