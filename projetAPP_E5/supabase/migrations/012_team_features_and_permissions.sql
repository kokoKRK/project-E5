alter table public.teams
add column if not exists wins integer not null default 0,
add column if not exists matches_played integer not null default 0,
add column if not exists win_streak integer not null default 0,
add column if not exists best_streak integer not null default 0;

drop policy if exists "teams_delete_captain" on public.teams;
create policy "teams_delete_captain" on public.teams
for delete to authenticated
using (captain_id = auth.uid());

create or replace function public.reset_team_stats_on_composition_change()
returns trigger
language plpgsql
as $$
begin
  update public.teams
  set wins = 0,
      matches_played = 0,
      win_streak = 0,
      best_streak = 0
  where id = coalesce(new.team_id, old.team_id);
  return coalesce(new, old);
end;
$$;

create or replace function public.apply_elo_and_stats(p_match_id uuid)
returns void
language plpgsql
security definer
as $$
declare
  v_winner uuid;
  v_match record;
  v_loser uuid;
begin
  select winner_team_id, team_a_id, team_b_id
  into v_match
  from public.matches
  where id = p_match_id
    and status = 'validated';

  v_winner := v_match.winner_team_id;
  if v_winner is null then
    return;
  end if;

  v_loser := case
    when v_match.team_a_id = v_winner then v_match.team_b_id
    else v_match.team_a_id
  end;

  insert into public.player_match_stats(match_id, player_id, delta_elo, is_win)
  select p_match_id, tm.player_id,
         case when tm.team_id = v_winner then 5 else -5 end,
         tm.team_id = v_winner
  from public.team_members tm
  where tm.team_id in (v_match.team_a_id, v_match.team_b_id)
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

  update public.teams
  set matches_played = matches_played + 1,
      wins = wins + 1,
      win_streak = win_streak + 1,
      best_streak = greatest(best_streak, win_streak + 1)
  where id = v_winner;

  update public.teams
  set matches_played = matches_played + 1,
      win_streak = 0
  where id = v_loser;
end;
$$;
