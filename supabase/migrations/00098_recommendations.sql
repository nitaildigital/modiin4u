-- Resident recommendations and Apple's rules for user content (the client,
-- 18 Dec, stages 1 and 2). Needs 00054, 00065, 00069. Safe to run again.
--
--   1. A Hebrew/English bad-word list the panel edits. A comment, review or
--      post that has one waits for approval; a name that has one is refused.
--   2. Posts. A resident's first waits for approval; later ones go live after
--      the filter. Two reports take one down until it is looked at. A
--      restricted resident waits for approval every time.
--   3. A post tags a business, a park (businesses.kind) or an event, or names
--      a new place, which is added to the directory when the post is approved.

-- ─── 1. The word filter ───

create table if not exists public.banned_words (
  id         uuid primary key default gen_random_uuid(),
  word       text not null unique check (length(btrim(word)) >= 2),
  created_at timestamptz not null default now()
);
alter table public.banned_words enable row level security;
drop policy if exists banned_words_admin on public.banned_words;
create policy banned_words_admin on public.banned_words for all to authenticated
  using (is_admin()) with check (is_admin());
grant select, insert, update, delete on public.banned_words to authenticated;
grant all on public.banned_words to service_role;

-- A starting list (18 Dec), for the client to check and change in the panel.
-- A match only holds the text for review. Words that are also ordinary ones
-- ("זבל" is rubbish, which a resident may well write about) are left out.
insert into public.banned_words (word)
select unnest(array[
  'זונה','זונות','שרמוטה','שרמוטות','מניאק','מניאקים','חרא','כוסאמק','כוסעמק','כוס אמק','כוס אמא שלך',
  'תזדיין','תזדייני','להזדיין','מזדיין','זדיין','לזיין','זיון','קוקסינל','אידיוט','אידיוטים','מטומטם','מטומטמת','מטומטמים','דביל','דבילים','מפגר','מפגרת','מפגרים','נאצי',
  'fuck','fucking','fucker','motherfucker','shit','bullshit','bitch','asshole','cunt','whore','slut','bastard','dickhead','idiot','moron','retard'
])
on conflict (word) do nothing;

-- Whole words only, so a banned word inside an innocent one does not hold a
-- post. Hebrew joins "the", "and", "to" to the word, so those prefixes count.
create or replace function public.has_banned_word(p_text text)
returns boolean language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from banned_words b
     where ' ' || regexp_replace(lower(coalesce(p_text, '')), '[^a-z0-9א-ת]+', ' ', 'g') || ' '
           ~ (' [והבלמשכ]{0,2}' ||
              regexp_replace(regexp_replace(lower(btrim(b.word)), '[^a-z0-9א-ת]+', ' ', 'g'), '\s+', ' ', 'g') || ' ')
  );
$$;
revoke all on function public.has_banned_word(text) from public;
grant execute on function public.has_banned_word(text) to anon, authenticated, service_role;

-- Named to run after the guard and author triggers, which set the status and
-- the name. Invoker, so is_resident_write() sees who is writing.
create or replace function public.hold_banned_comment()
returns trigger language plpgsql set search_path = public
as $$
begin
  if not is_admin() and has_banned_word(concat_ws(' ', new.body, new.author_name)) then
    new.status := 'pending';
  end if;
  return new;
end;
$$;
drop trigger if exists zz_comments_word_filter on public.comments;
create trigger zz_comments_word_filter before insert on public.comments
  for each row execute function public.hold_banned_comment();

create or replace function public.hold_banned_review()
returns trigger language plpgsql set search_path = public
as $$
begin
  if not is_admin() and has_banned_word(concat_ws(' ', new.title, new.body, new.author_name)) then
    new.status := 'pending';
  end if;
  return new;
end;
$$;
drop trigger if exists zz_reviews_word_filter on public.reviews;
create trigger zz_reviews_word_filter before insert on public.reviews
  for each row execute function public.hold_banned_review();

alter table public.profiles add column if not exists posts_need_approval boolean not null default false;
alter table public.profiles add column if not exists ugc_terms_accepted_at timestamptz;

create or replace function public.profiles_ugc_guard()
returns trigger language plpgsql set search_path = public
as $$
begin
  -- A blocked resident is back to approval, however they were blocked.
  if tg_op = 'UPDATE' and new.is_banned and not coalesce(old.is_banned, false) then
    new.posts_need_approval := true;
  end if;
  if not is_resident_write() then return new; end if;
  if tg_op = 'INSERT' then
    new.posts_need_approval := false;
  else
    new.posts_need_approval := old.posts_need_approval;
    if new.full_name is distinct from old.full_name and has_banned_word(new.full_name) then
      raise exception 'name-not-allowed';
    end if;
  end if;
  return new;
end;
$$;
drop trigger if exists zz_profiles_ugc_guard on public.profiles;
create trigger zz_profiles_ugc_guard before insert or update on public.profiles
  for each row execute function public.profiles_ugc_guard();

-- ─── 2. Posts ───

create table if not exists public.posts (
  id                uuid primary key default gen_random_uuid(),
  kind              text not null default 'recommendation' check (kind in ('recommendation')),
  author_id         uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  author_name       text,
  author_avatar_url text,
  business_id       uuid references public.businesses(id) on delete set null,
  event_id          uuid references public.events(id) on delete set null,
  new_place_name    text check (length(btrim(new_place_name)) between 2 and 80),
  new_place_kind    text check (new_place_kind in ('business', 'park')),
  neighborhood_id   uuid references public.neighborhoods(id) on delete set null,
  title             text check (length(title) <= 80),
  body              text not null check (length(btrim(body)) between 20 and 500),
  photos            text[] not null check (cardinality(photos) between 1 and 5),
  no_connection     boolean not null check (no_connection),
  status            moderation_status not null default 'pending',
  hold_reason       text check (hold_reason in ('first', 'filter', 'new_place', 'restricted', 'reports')),
  reject_reason     text,
  report_count      int not null default 0,
  me_too_count      int not null default 0,
  approved_at       timestamptz,
  created_at        timestamptz not null default now()
);
create index if not exists posts_feed on public.posts (approved_at desc) where status = 'approved';
create index if not exists posts_business on public.posts (business_id) where status = 'approved';
create index if not exists posts_author on public.posts (author_id);

-- What a resident may not choose: the status, the counts, whose name it is.
create or replace function public.posts_before_insert()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  p profiles;
begin
  select * into p from profiles where id = new.author_id;
  if p.ugc_terms_accepted_at is null then raise exception 'terms-not-accepted'; end if;
  if (select count(*) from posts where author_id = new.author_id and created_at > now() - interval '24 hours') >= 3 then
    raise exception 'daily-limit';
  end if;
  if new.business_id is not null and exists (
       select 1 from posts where author_id = new.author_id and business_id = new.business_id
          and status in ('pending', 'approved') and created_at > now() - interval '90 days') then
    raise exception 'place-limit';
  end if;
  if new.event_id is not null and (
       not exists (select 1 from events where id = new.event_id and status = 'published')
       or exists (select 1 from posts where author_id = new.author_id and event_id = new.event_id
                     and status in ('pending', 'approved') and created_at > now() - interval '90 days')) then
    raise exception 'place-limit';
  end if;
  -- Only the author's own uploads: not an address from elsewhere.
  -- The whole address, anchored: a link elsewhere with the folder's name in it
  -- is not one.
  if exists (select 1 from unnest(new.photos) u where coalesce(u, '') !~
       ('^https://zbtgietqoxkglfxfocrb\.supabase\.co/storage/v1/object/public/media/posts/' || new.author_id || '/[A-Za-z0-9._-]+$')) then
    raise exception 'photo-required';
  end if;
  if num_nonnulls(new.business_id, new.event_id, new.new_place_name) <> 1
     or (new.new_place_name is not null and (new.new_place_kind is null or new.neighborhood_id is null)) then
    raise exception 'place-required';
  end if;
  if new.business_id is not null then
    select neighborhood_id into new.neighborhood_id from businesses where id = new.business_id and status = 'active';
    if not found then raise exception 'place-required'; end if;
  end if;

  new.author_name := p.full_name;
  new.author_avatar_url := post_photo_of(p);
  new.report_count := 0;
  new.me_too_count := 0;
  new.reject_reason := null;
  new.created_at := now();
  new.hold_reason := case
    when has_banned_word(concat_ws(' ', new.title, new.body, new.new_place_name, p.full_name)) then 'filter'
    when new.new_place_name is not null then 'new_place'
    when p.posts_need_approval then 'restricted'
    when not exists (select 1 from posts where author_id = new.author_id and approved_at is not null) then 'first'
  end;
  new.status := case when new.hold_reason is null then 'approved' else 'pending' end::moderation_status;
  new.approved_at := case when new.hold_reason is null then now() end;
  return new;
end;
$$;
revoke all on function public.posts_before_insert() from public, anon, authenticated;
drop trigger if exists posts_before_insert on public.posts;
create trigger posts_before_insert before insert on public.posts
  for each row execute function public.posts_before_insert();

alter table public.posts enable row level security;
drop policy if exists posts_read on public.posts;
create policy posts_read on public.posts for select to anon, authenticated
  using (status = 'approved' or author_id = auth.uid() or is_admin());
drop policy if exists posts_insert on public.posts;
create policy posts_insert on public.posts for insert to authenticated
  with check (author_id = auth.uid() and not is_banned_user());
drop policy if exists posts_delete on public.posts;
create policy posts_delete on public.posts for delete to authenticated
  using (author_id = auth.uid() or is_admin());
drop policy if exists posts_admin_update on public.posts;
create policy posts_admin_update on public.posts for update to authenticated
  using (is_admin()) with check (is_admin());
grant select on public.posts to anon;
grant select, insert, update, delete on public.posts to authenticated;
grant all on public.posts to service_role;

-- The team hears of a post that waits, the author of the decision, and a
-- business's owner of a recommendation that goes up.
create or replace function public.posts_after_change()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  v_text text := coalesce(new.author_name, '') || ': ' || snippet(new.body, 120);
begin
  if tg_op = 'UPDATE' and old.status = new.status then return new; end if;
  if new.status = 'pending' then
    perform notify_people(moderator_profile_ids('moderation', new.author_id),
      'המלצה ממתינה לאישור', v_text || ' — בניהול ← המלצות.',
      'A recommendation awaits approval', v_text || ' — Panel → Recommendations.',
      null, 'moderation', new.id);
    return new;
  end if;
  -- Only the first time it goes up, not when it is put back.
  if tg_op = 'UPDATE' and new.status = 'approved' and old.approved_at is null then
    perform notify_people(jsonb_build_array(new.author_id),
      'ההמלצה שלך פורסמה', snippet(new.body, 120), 'Your recommendation is up', snippet(new.body, 120),
      '/community?post=' || new.id, 'post_decision', new.id);
  elsif tg_op = 'UPDATE' and new.status = 'rejected' then
    perform notify_people(jsonb_build_array(new.author_id),
      'ההמלצה שלך לא אושרה', coalesce(new.reject_reason, ''),
      'Your recommendation was not approved', coalesce(new.reject_reason, ''),
      '/community', 'post_decision', new.id);
  end if;
  -- Once: not again when it is put back after reports.
  if new.status = 'approved' and new.business_id is not null and (tg_op = 'INSERT' or old.approved_at is null) then
    perform notify_people(business_owner_ids(new.business_id),
      'המלצה חדשה על העסק שלך', v_text, 'A new recommendation of your business', v_text,
      '/community?post=' || new.id, 'post_on_business', new.id);
  end if;
  return new;
end;
$$;
revoke all on function public.posts_after_change() from public, anon, authenticated;
drop trigger if exists posts_after_change on public.posts;
create trigger posts_after_change after insert or update of status on public.posts
  for each row execute function public.posts_after_change();

-- Approving: a new place is added to the directory first, as a basic listing
-- that announces nothing, and the reports on the post are closed.
create or replace function public.approve_post(p_id uuid)
returns void language plpgsql security definer set search_path = public
as $$
declare
  p posts;
  v_business uuid;
begin
  if not is_admin() then raise exception 'not-allowed' using errcode = '42501'; end if;
  select * into p from posts where id = p_id for update;
  if not found then raise exception 'post-not-found'; end if;
  v_business := p.business_id;
  if p.new_place_name is not null and p.business_id is null then
    v_business := gen_random_uuid();
    insert into businesses (id, name, slug, kind, neighborhood_id, address, status, notify_on_publish)
    values (v_business, btrim(p.new_place_name),
            btrim(regexp_replace(lower(btrim(p.new_place_name)), '[^a-z0-9א-ת]+', '-', 'g'), '-')
              || '-' || left(v_business::text, 6),
            p.new_place_kind, p.neighborhood_id, '', 'active', false);
  end if;
  update reports set status = 'dismissed', resolved_by = auth.uid(), resolved_at = now()
   where entity_type = 'post' and entity_id = p_id and status in ('open', 'reviewed');
  update posts set status = 'approved', hold_reason = null, reject_reason = null,
         business_id = v_business, new_place_name = null, new_place_kind = null,
         report_count = 0, approved_at = coalesce(approved_at, now())
   where id = p_id;
end;
$$;
revoke all on function public.approve_post(uuid) from public, anon;
grant execute on function public.approve_post(uuid) to authenticated;

-- Two reports take a post down until the team has looked.
create or replace function public.posts_on_report()
returns trigger language plpgsql security definer set search_path = public
as $$
declare
  v_open int;
begin
  if new.entity_type <> 'post' then return new; end if;
  select count(*) into v_open from reports
   where entity_type = 'post' and entity_id = new.entity_id and status in ('open', 'reviewed');
  update posts set report_count = v_open,
         status = case when v_open >= 2 and status = 'approved' then 'pending'::moderation_status else status end,
         hold_reason = case when v_open >= 2 and status = 'approved' then 'reports' else hold_reason end
   where id = new.entity_id;
  return new;
end;
$$;
revoke all on function public.posts_on_report() from public, anon, authenticated;
drop trigger if exists posts_on_report on public.reports;
create trigger posts_on_report after insert or update of status on public.reports
  for each row execute function public.posts_on_report();

-- ─── Me too, and saved ───

create table if not exists public.post_me_too (
  post_id    uuid not null references public.posts(id) on delete cascade,
  profile_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, profile_id)
);
create table if not exists public.post_saves (
  post_id    uuid not null references public.posts(id) on delete cascade,
  profile_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, profile_id)
);
do $$
declare t text;
begin
  foreach t in array array['post_me_too', 'post_saves'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists %I on public.%I', t || '_own', t);
    execute format('create policy %I on public.%I for all to authenticated using (profile_id = auth.uid()) with check (profile_id = auth.uid() and not is_banned_user())', t || '_own', t);
    execute format('grant select, insert, delete on public.%I to authenticated', t);
    execute format('grant all on public.%I to service_role', t);
  end loop;
end $$;

create or replace function public.posts_count_me_too()
returns trigger language plpgsql security definer set search_path = public
as $$
declare v uuid := coalesce(new.post_id, old.post_id);
begin
  update posts set me_too_count = (select count(*) from post_me_too where post_id = v) where id = v;
  return null;
end;
$$;
revoke all on function public.posts_count_me_too() from public, anon, authenticated;
drop trigger if exists post_me_too_count on public.post_me_too;
create trigger post_me_too_count after insert or delete on public.post_me_too
  for each row execute function public.posts_count_me_too();

-- A resident's post photos, in their own folder.
drop policy if exists media_posts_insert on storage.objects;
create policy media_posts_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'media' and (storage.foldername(name))[1] = 'posts'
              and (storage.foldername(name))[2] = auth.uid()::text);
drop policy if exists media_posts_delete on storage.objects;
create policy media_posts_delete on storage.objects for delete to authenticated
  using (bucket_id = 'media' and (storage.foldername(name))[1] = 'posts'
         and (storage.foldername(name))[2] = auth.uid()::text);
drop policy if exists media_posts_list on storage.objects;
create policy media_posts_list on storage.objects for select to authenticated
  using (bucket_id = 'media' and (storage.foldername(name))[1] = 'posts'
         and (storage.foldername(name))[2] = auth.uid()::text);
