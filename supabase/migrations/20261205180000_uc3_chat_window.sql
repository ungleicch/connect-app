-- UC3: reject message inserts when the match session is missing, not active,
-- or past expires_at.
--
-- The trigger enforces the rule for every role, including service role.
-- The restrictive RLS policy adds the same check when row level security is
-- already enabled. This migration does not enable RLS, so existing access
-- stays as it is until the team turns RLS on and adds permissive policies.
-- A restrictive policy alone does not grant access.

create or replace function public.enforce_uc3_message_chat_window()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  session_status text;
  session_expires timestamptz;
begin
  select status, expires_at
    into session_status, session_expires
  from public.match_sessions
  where session_id = new.session_id;

  if session_status is null then
    raise exception 'Cannot send a message because the match session does not exist'
      using errcode = '42501';
  end if;

  if session_status <> 'active' then
    raise exception 'Cannot send a message because the match session is not active'
      using errcode = '42501';
  end if;

  if session_expires is null or session_expires <= now() then
    raise exception 'Cannot send a message because the 24-hour chat window has ended'
      using errcode = '42501';
  end if;

  return new;
end;
$$;

revoke all on function public.enforce_uc3_message_chat_window() from public;
revoke all on function public.enforce_uc3_message_chat_window() from anon, authenticated;

drop trigger if exists messages_enforce_uc3_chat_window on public.messages;

create trigger messages_enforce_uc3_chat_window
  before insert on public.messages
  for each row
  execute function public.enforce_uc3_message_chat_window();

drop policy if exists messages_reject_outside_uc3_chat_window on public.messages;

create policy messages_reject_outside_uc3_chat_window
  on public.messages
  as restrictive
  for insert
  to public
  with check (
    exists (
      select 1
      from public.match_sessions as s
      where s.session_id = messages.session_id
        and s.status = 'active'
        and s.expires_at > now()
    )
  );
