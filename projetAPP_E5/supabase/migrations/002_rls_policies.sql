alter table public.profiles enable row level security;
alter table public.courts enable row level security;
alter table public.teams enable row level security;
alter table public.team_members enable row level security;
alter table public.court_queues enable row level security;
alter table public.matches enable row level security;
alter table public.match_validations enable row level security;
alter table public.player_match_stats enable row level security;

create policy "public_read_courts" on public.courts
for select to authenticated using (true);

create policy "profile_read_all" on public.profiles
for select to authenticated using (true);

create policy "profile_update_self" on public.profiles
for update to authenticated using (auth.uid() = id);

create policy "teams_read_all" on public.teams
for select to authenticated using (true);

create policy "teams_insert_captain" on public.teams
for insert to authenticated with check (captain_id = auth.uid());

create policy "team_members_read_all" on public.team_members
for select to authenticated using (true);

create policy "team_members_insert_captain" on public.team_members
for insert to authenticated with check (
  exists (
    select 1 from public.teams t
    where t.id = team_members.team_id
      and t.captain_id = auth.uid()
  )
);

create policy "queue_read_all" on public.court_queues
for select to authenticated using (true);

create policy "queue_write_captain" on public.court_queues
for all to authenticated using (
  exists (
    select 1 from public.teams t
    where t.id = court_queues.team_id
      and t.captain_id = auth.uid()
  )
);

create policy "matches_read_all" on public.matches
for select to authenticated using (true);

create policy "validations_read_all" on public.match_validations
for select to authenticated using (true);

create policy "stats_read_all" on public.player_match_stats
for select to authenticated using (true);
