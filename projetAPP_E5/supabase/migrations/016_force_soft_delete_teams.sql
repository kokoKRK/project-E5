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

  -- Force soft delete to preserve FK history on matches.
  update public.teams
  set is_active = false
  where id = old.id;

  -- Cancel physical delete.
  return null;
end;
$$;

drop trigger if exists trg_prevent_team_delete_if_active on public.teams;
create trigger trg_prevent_team_delete_if_active
before delete on public.teams
for each row
execute function public.prevent_team_delete_if_active();
