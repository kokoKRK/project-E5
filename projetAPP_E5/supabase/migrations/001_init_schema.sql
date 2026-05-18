create extension if not exists "uuid-ossp";

create type game_mode as enum ('1v1', '2v2', '3v3', '4v4', '5v5');
create type queue_status as enum ('waiting', 'ready', 'in_match', 'removed');
create type match_status as enum ('ready', 'in_progress', 'validation_pending', 'validated', 'disputed', 'cancelled');
create type match_result as enum ('win', 'loss');

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  pseudo text not null unique,
  avatar_url text,
  city text default 'Montpellier',
  elo integer not null default 100 check (elo >= 0),
  rank text not null default 'Argent',
  wins integer not null default 0 check (wins >= 0),
  win_streak integer not null default 0 check (win_streak >= 0),
  best_streak integer not null default 0 check (best_streak >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.courts (
  id uuid primary key default uuid_generate_v4(),
  name text not null,
  city text not null,
  latitude double precision not null,
  longitude double precision not null,
  image_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.teams (
  id uuid primary key default uuid_generate_v4(),
  name text not null,
  mode game_mode not null,
  captain_id uuid not null references public.profiles(id) on delete restrict,
  composition_hash text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (mode, composition_hash)
);

create table if not exists public.team_members (
  team_id uuid not null references public.teams(id) on delete cascade,
  player_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (team_id, player_id)
);

create table if not exists public.court_queues (
  id uuid primary key default uuid_generate_v4(),
  court_id uuid not null references public.courts(id) on delete cascade,
  team_id uuid not null references public.teams(id) on delete cascade,
  joined_at timestamptz not null default now(),
  last_activity_at timestamptz not null default now(),
  status queue_status not null default 'waiting',
  unique (court_id, team_id)
);

create table if not exists public.matches (
  id uuid primary key default uuid_generate_v4(),
  court_id uuid not null references public.courts(id) on delete restrict,
  team_a_id uuid not null references public.teams(id) on delete restrict,
  team_b_id uuid not null references public.teams(id) on delete restrict,
  mode game_mode not null,
  status match_status not null default 'ready',
  started_at timestamptz,
  ended_at timestamptz,
  min_end_at timestamptz,
  winner_team_id uuid references public.teams(id) on delete restrict,
  created_at timestamptz not null default now()
);

create table if not exists public.match_validations (
  match_id uuid not null references public.matches(id) on delete cascade,
  captain_id uuid not null references public.profiles(id) on delete restrict,
  team_id uuid not null references public.teams(id) on delete restrict,
  score integer not null check (score >= 0),
  result match_result not null,
  submitted_at timestamptz not null default now(),
  primary key (match_id, team_id)
);

create table if not exists public.player_match_stats (
  match_id uuid not null references public.matches(id) on delete cascade,
  player_id uuid not null references public.profiles(id) on delete restrict,
  delta_elo integer not null,
  is_win boolean not null,
  created_at timestamptz not null default now(),
  primary key (match_id, player_id)
);

create index if not exists idx_queue_fifo on public.court_queues(court_id, joined_at) where status = 'waiting';
create index if not exists idx_match_status on public.matches(court_id, status);
