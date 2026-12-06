-- UC3: keep one translation per message and target language.
--
-- messages.translated_text is a single column, so the latest translation
-- replaced any earlier one. This adds message_translations next to it.
-- messages.translated_text stays in place and the app still writes it.
--
-- Additive and idempotent. Nothing existing is dropped or renamed.
-- The message_id column takes its type from messages.message_id so the
-- foreign key matches however the team created that column.

do $$
declare
  id_type text;
begin
  if to_regclass('public.message_translations') is null then
    select format_type(a.atttypid, a.atttypmod)
      into id_type
    from pg_attribute a
    where a.attrelid = 'public.messages'::regclass
      and a.attname = 'message_id'
      and not a.attisdropped;

    if id_type is null then
      raise exception 'public.messages.message_id was not found';
    end if;

    execute format($f$
      create table public.message_translations (
        message_id %s not null
          references public.messages (message_id) on delete cascade,
        target_lang text not null,
        translated_text text not null,
        created_at timestamptz not null default now(),
        primary key (message_id, target_lang),
        constraint message_translations_lang_format
          check (target_lang = lower(target_lang) and length(target_lang) between 2 and 12),
        constraint message_translations_text_not_blank
          check (length(btrim(translated_text)) > 0)
      )
    $f$, id_type);
  end if;
end
$$;

alter table public.message_translations enable row level security;

-- Visibility follows messages. The subselect runs with the caller's rights,
-- so it only matches messages the caller can already read. If the team
-- turns on RLS for messages, translations follow without another change.
drop policy if exists message_translations_select on public.message_translations;
create policy message_translations_select
  on public.message_translations
  for select
  to anon, authenticated
  using (
    exists (
      select 1
      from public.messages as m
      where m.message_id = message_translations.message_id
    )
  );

drop policy if exists message_translations_insert on public.message_translations;
create policy message_translations_insert
  on public.message_translations
  for insert
  to anon, authenticated
  with check (
    exists (
      select 1
      from public.messages as m
      where m.message_id = message_translations.message_id
    )
  );

-- Upsert replaces a translation for the same message and language.
drop policy if exists message_translations_update on public.message_translations;
create policy message_translations_update
  on public.message_translations
  for update
  to anon, authenticated
  using (
    exists (
      select 1
      from public.messages as m
      where m.message_id = message_translations.message_id
    )
  )
  with check (
    exists (
      select 1
      from public.messages as m
      where m.message_id = message_translations.message_id
    )
  );

grant select, insert, update on public.message_translations to anon, authenticated;
