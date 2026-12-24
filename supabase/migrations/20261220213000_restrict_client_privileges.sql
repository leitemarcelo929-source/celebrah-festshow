-- Restrict browser-facing roles to row-level CRUD only.
-- TRUNCATE bypasses RLS; trigger/reference privileges are not needed by app clients.
do $$
declare r record;
begin
  for r in
    select schemaname, tablename
    from pg_tables
    where schemaname = 'public'
  loop
    execute format('revoke truncate, trigger, references on table %I.%I from anon, authenticated', r.schemaname, r.tablename);
  end loop;
end $$;

-- Memberships are provisioned only by trusted project administration.
-- Signed-in users may read their own membership (RLS policy), but cannot
-- mutate their own role or add/remove other members through the public API.
revoke insert, update, delete, truncate, trigger, references
on table public.memberships from anon, authenticated;
