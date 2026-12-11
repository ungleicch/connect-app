create or replace function public.reject_blocked_message_text()
returns trigger
language plpgsql
as $$
begin
  if new.original_text ~*
  '(^|[^[:alnum:]])(cacozealous|empleomania|filipendulous|fugacious|jentacular|matutinal|noctivagant|peristeronic|scripturient|sialoquent)([^[:alnum:]]|$)'
  then
    raise exception 'Message contains language that is not allowed';
  end if;

  return new;
end;
$$;

drop trigger if exists messages_reject_blocked_text on public.messages;

create trigger messages_reject_blocked_text
  before insert on public.messages
  for each row
  execute function public.reject_blocked_message_text();