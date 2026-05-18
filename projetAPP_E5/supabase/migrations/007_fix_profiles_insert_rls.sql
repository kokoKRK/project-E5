-- Allow authenticated users to create their own profile row.
-- This fixes signup flow when app inserts into public.profiles after auth signup.
drop policy if exists "profile_insert_self" on public.profiles;
create policy "profile_insert_self" on public.profiles
for insert to authenticated
with check (auth.uid() = id);

