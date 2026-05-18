alter table public.courts
add column if not exists address text default '',
add column if not exists description text default '';

