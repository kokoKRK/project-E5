-- Suppression du rang "Rookie" : palier le plus bas = Argent (0 à 249 Elo).
-- Cohérent avec le profil à l'inscription (elo 100, rank Argent).
create or replace function public.compute_rank(p_elo integer)
returns text
language sql
immutable
as $$
  select case
    when p_elo >= 750 then 'Elite'
    when p_elo >= 500 then 'Diamant'
    when p_elo >= 250 then 'Or'
    else 'Argent'
  end;
$$;

-- Recalcul des rangs existants sous 100 Elo (anciennement "Rookie").
update public.profiles
set rank = public.compute_rank(elo)
where rank = 'Rookie' or elo < 250;
