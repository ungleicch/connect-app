-- UC3: deliver new messages to the partner live.
-- Adds public.messages to the supabase_realtime publication when it is not
-- already there. Safe to run more than once.

do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;
end
$$;
