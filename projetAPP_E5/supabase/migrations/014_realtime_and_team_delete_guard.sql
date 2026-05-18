do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'court_queues'
  ) then
    execute 'alter publication supabase_realtime add table public.court_queues';
  end if;

  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'matches'
  ) then
    execute 'alter publication supabase_realtime add table public.matches';
  end if;

  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'match_validations'
  ) then
    execute 'alter publication supabase_realtime add table public.match_validations';
  end if;

  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'match_ready_confirmations'
  ) then
    execute 'alter publication supabase_realtime add table public.match_ready_confirmations';
  end if;
end $$;

create or replace function public.prevent_team_delete_if_active()
returns trigger
language plpgsql
as $$
begin
  if exists (
    select 1
    from public.court_queues q
    where q.team_id = old.id
      and q.status in ('waiting', 'ready', 'in_match')
  ) then
    raise exception 'Impossible de supprimer une equipe presente dans une file';
  end if;

  if exists (
    select 1
    from public.matches m
    where (m.team_a_id = old.id or m.team_b_id = old.id)
      and m.status in ('ready', 'in_progress', 'validation_pending')
  ) then
    raise exception 'Impossible de supprimer une equipe engagee dans un match actif';
  end if;

  return old;
end;
$$;

drop trigger if exists trg_prevent_team_delete_if_active on public.teams;
create trigger trg_prevent_team_delete_if_active
before delete on public.teams
for each row
execute function public.prevent_team_delete_if_active();
