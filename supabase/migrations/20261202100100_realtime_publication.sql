-- Realtime publication membership for the portal live-refresh hook.
--
-- frontend/src/hooks/useRealtimeRefresh.js subscribes to postgres_changes on
-- the tables below. Supabase only streams a table that belongs to the
-- supabase_realtime publication, so without this migration every portal
-- silently degrades to its interval poll.
--
-- Realtime still applies RLS per subscriber, so adding a table here does not
-- widen what a signed-in user can read. Idempotent: re-running is a no-op,
-- and it is safe on a project where some tables were added by hand.

do $$
declare
  target_table text;
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;

  foreach target_table in array array[
    'orders',
    'order_status_events',
    'assignments',
    'assignment_events',
    'riders',
    'rider_locations'
  ]
  loop
    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = target_table
    ) then
      execute format('alter publication supabase_realtime add table public.%I', target_table);
    end if;
  end loop;
end
$$;
