-- UC2: Daily Matching and Notification
-- 1. Expires any active sessions past their 24-hour window.
-- 2. Pairs eligible active, unpaused, unmatched users (prioritizing different countries
--    and excluding blocked pairs) into new 24-hour match_sessions.
-- 3. Provides a lookup RPC returning the active match + partner country, avatar, and tastes.

create or replace function public.run_daily_matching()
returns table (
  session_id bigint,
  user_a_id bigint,
  user_b_id bigint,
  matched_at timestamptz,
  expires_at timestamptz,
  is_theme_match boolean,
  status text
)
language plpgsql
security definer
set search_path = public
as $$
declare
v_user_a record;
  v_user_b record;
  v_has_blocks boolean;
  v_matched_ids bigint[] := '{}';
  v_new_session record;
begin
  -- Close any sessions whose 24-hour window has already passed.
update public.match_sessions
set status = 'expired'
where public.match_sessions.status = 'active'
  and public.match_sessions.expires_at <= now();

-- Check whether user_blocks exists in this database so the function never crashes if omitted.
v_has_blocks := to_regclass('public.user_blocks') is not null;

  -- Loop through eligible users in randomized order.
for v_user_a in
select u.user_id::bigint as uid, btrim(coalesce(u.country_code, '')) as ccode
from public.users u
where u.is_active = true
  and u.is_paused = false
  and not exists (
    select 1
    from public.match_sessions ms
    where ms.status = 'active'
      and ms.expires_at > now()
      and (ms.user_a_id = u.user_id or ms.user_b_id = u.user_id)
)
order by random()
    loop
    -- Skip if already paired earlier in this run.
    if v_user_a.uid = any(v_matched_ids) then
      continue;
end if;

    -- Find a partner: prefer a different country_code first, then fall back to any eligible user.
select u2.user_id::bigint as uid
into v_user_b
from public.users u2
where u2.user_id::bigint <> v_user_a.uid
       and not (u2.user_id::bigint = any(v_matched_ids))
       and u2.is_active = true
       and u2.is_paused = false
       and not exists (
         select 1
           from public.match_sessions ms
          where ms.status = 'active'
            and ms.expires_at > now()
            and (ms.user_a_id = u2.user_id or ms.user_b_id = u2.user_id)
       )
       and (
         not v_has_blocks
         or not exists (
           select 1
             from public.user_blocks ub
            where (ub.blocker_id = v_user_a.uid and ub.blocked_user_id = u2.user_id)
               or (ub.blocker_id = u2.user_id and ub.blocked_user_id = v_user_a.uid)
         )
       )
order by
    case when btrim(coalesce(u2.country_code, '')) <> v_user_a.ccode then 0 else 1 end,
       random()
     limit 1;

    if v_user_b.uid is not null then
      insert into public.match_sessions (
        user_a_id,
        user_b_id,
        matched_at,
        expires_at,
        is_theme_match,
        status
      )
      values (
        v_user_a.uid,
        v_user_b.uid,
        now(),
        now() + interval '24 hours',
        false,
        'active'
      )
      returning
        public.match_sessions.session_id::bigint,
        public.match_sessions.user_a_id::bigint,
        public.match_sessions.user_b_id::bigint,
        public.match_sessions.matched_at,
        public.match_sessions.expires_at,
        public.match_sessions.is_theme_match,
        public.match_sessions.status
      into v_new_session;

      v_matched_ids := array_append(v_matched_ids, v_user_a.uid);
      v_matched_ids := array_append(v_matched_ids, v_user_b.uid);

      session_id := v_new_session.session_id;
      user_a_id := v_new_session.user_a_id;
      user_b_id := v_new_session.user_b_id;
      matched_at := v_new_session.matched_at;
      expires_at := v_new_session.expires_at;
      is_theme_match := v_new_session.is_theme_match;
      status := v_new_session.status;
return next;
end if;
end loop;
end;
$$;

create or replace function public.get_active_match_notification(p_user_id bigint)
returns table (
  session_id bigint,
  matched_at timestamptz,
  expires_at timestamptz,
  status text,
  is_theme_match boolean,
  partner_user_id bigint,
  partner_username text,
  partner_country_code text,
  avatar_preset_id text,
  favorite_book text,
  favorite_song text,
  favorite_movie text
)
language sql
security definer
set search_path = public
as $$
select
    ms.session_id::bigint,
    ms.matched_at,
    ms.expires_at,
    ms.status::text,
    ms.is_theme_match,
    partner.user_id::bigint as partner_user_id,
    partner.username::text as partner_username,
    btrim(coalesce(partner.country_code, ''))::text as partner_country_code,
    up.avatar_preset_id::text,
    up.favorite_book::text,
    up.favorite_song::text,
    up.favorite_movie::text
from public.match_sessions ms
         join public.users partner
              on partner.user_id = case
                                       when ms.user_a_id = p_user_id then ms.user_b_id
                                       else ms.user_a_id
                  end
         left join public.user_profiles up
                   on up.user_id = partner.user_id
where (ms.user_a_id = p_user_id or ms.user_b_id = p_user_id)
  and ms.status = 'active'
  and ms.expires_at > now()
order by ms.matched_at desc
    limit 1;
$$;

grant execute on function public.run_daily_matching() to anon, authenticated;
grant execute on function public.get_active_match_notification(bigint) to anon, authenticated;