-- ============================================================
-- Modiin4u — Migration 00097
-- The client's mobile upgrade (his spec of 15 Dec, phases 3 and 4)
--
--   1. Articles: "בקצרה" key points and an optional poll, set in the editor.
--   2. Reactions and poll votes from the website, without an account, one
--      per device.
--   3. Reviews and article comments written on the website without an
--      account: a name and text, seen by no one until the panel approves
--      them (the client, 16 Dec).
--   4. Statistics: clicks on Order, Book a table and Deal, and how many
--      times a business's card was shown in a category.
--
-- The installed apps are not changed. An article comment without an account
-- is filed as 'article_web', not 'article': the apps read only 'article',
-- and stop on a comment that has no author (ArticleComment.fromJson).
--
-- Safe to run more than once.
-- ============================================================

-- ─── 1. Articles ───

alter table public.articles
  add column if not exists key_points text[] not null default '{}',
  add column if not exists poll jsonb;

alter table public.articles drop constraint if exists articles_poll_shape;
alter table public.articles add constraint articles_poll_shape check (
  poll is null or (
    jsonb_typeof(poll) = 'object'
    and coalesce(poll->>'id', '') <> ''
    and coalesce(poll->>'question', '') <> ''
    and jsonb_typeof(poll->'options') = 'array'
    and jsonb_array_length(poll->'options') between 2 and 4
  )
);

comment on column public.articles.key_points is
  'The "בקצרה" box under the headline: two or three short lines; empty for none (00097).';
comment on column public.articles.poll is
  'The poll at the story''s end: {id, question, options: [{id, text}]}; null for none. Votes are in article_poll_votes, by these ids (00097).';

-- The businesses a story mentions were for the panel only (00014); the site
-- now draws their cards, so a published story's are anyone's to read.
drop policy if exists article_businesses_public_read on public.article_businesses;
create policy article_businesses_public_read on public.article_businesses for select
  using (exists (select 1 from public.articles a where a.id = article_id and a.status = 'published'));
grant select on public.article_businesses to anon, authenticated;

-- ─── 2. Reactions and votes by device ───
--
-- [visitor] is a random id the browser makes for itself at the first tap.
-- Nothing about the person. Written and counted only through the functions.

create table if not exists public.article_reactions (
  article_id uuid not null references public.articles(id) on delete cascade,
  visitor    text not null check (length(visitor) between 8 and 64),
  kind       text not null check (kind in ('like', 'happy', 'surprised', 'disappointed')),
  created_at timestamptz not null default now(),
  primary key (article_id, visitor)
);

create table if not exists public.article_poll_votes (
  article_id uuid not null references public.articles(id) on delete cascade,
  poll_id    text not null,
  visitor    text not null check (length(visitor) between 8 and 64),
  option_id  text not null,
  created_at timestamptz not null default now(),
  primary key (article_id, poll_id, visitor)
);

-- What one address wrote lately, so that a script cannot fill the panel or
-- the counts. The address is kept only as a hash, for a day.
create table if not exists public.web_writes (
  id         bigint generated always as identity primary key,
  source     text not null,
  kind       text not null,
  created_at timestamptz not null default now()
);
create index if not exists idx_web_writes_source on public.web_writes (source, kind, created_at);
create index if not exists idx_web_writes_time on public.web_writes (created_at);

alter table public.article_reactions enable row level security;
alter table public.article_poll_votes enable row level security;
alter table public.web_writes enable row level security;
-- No policies: the functions below are the only way in.
grant all on public.article_reactions, public.article_poll_votes, public.web_writes to service_role;

-- Refuses the call once this address passed [p_most] of this kind within
-- the hour. Phones share addresses, so the limits are generous.
create or replace function public.web_write_allowed(p_kind text, p_most int)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  h json := nullif(current_setting('request.headers', true), '')::json;
  v_source text := md5(coalesce(h->>'cf-connecting-ip', split_part(h->>'x-forwarded-for', ',', 1), 'unknown'));
begin
  delete from web_writes where created_at < now() - interval '1 day';
  if (select count(*) from web_writes
       where source = v_source and kind = p_kind and created_at > now() - interval '1 hour') >= p_most then
    raise exception 'too-many' using errcode = 'P0001';
  end if;
  insert into web_writes (source, kind) values (v_source, p_kind);
end;
$$;
revoke all on function public.web_write_allowed(text, int) from public, anon, authenticated;

-- The four counts. The app's own likes of the story (00089) are likes too.
create or replace function public.article_reaction_counts(p_article uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'like', count(*) filter (where kind = 'like')
            + (select count(*) from reactions where entity_type = 'article' and entity_id = p_article and kind = 'like'),
    'happy', count(*) filter (where kind = 'happy'),
    'surprised', count(*) filter (where kind = 'surprised'),
    'disappointed', count(*) filter (where kind = 'disappointed'))
    from article_reactions where article_id = p_article;
$$;
revoke all on function public.article_reaction_counts(uuid) from public;
grant execute on function public.article_reaction_counts(uuid) to anon, authenticated;

-- One reaction per device per story: another replaces it, null takes it back.
create or replace function public.react_to_article(p_article uuid, p_kind text, p_visitor text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (select 1 from articles where id = p_article and status = 'published') then
    raise exception 'article-not-found';
  end if;
  perform web_write_allowed('reaction', 300);
  if p_kind is null then
    delete from article_reactions where article_id = p_article and visitor = p_visitor;
  else
    insert into article_reactions (article_id, visitor, kind) values (p_article, p_visitor, p_kind)
    on conflict (article_id, visitor) do update set kind = excluded.kind, created_at = now();
  end if;
  return article_reaction_counts(p_article);
end;
$$;
revoke all on function public.react_to_article(uuid, text, text) from public;
grant execute on function public.react_to_article(uuid, text, text) to anon, authenticated;

-- The votes of the story's present poll, by option id. An option the panel
-- removed is not counted.
create or replace function public.article_poll_results(p_article uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(jsonb_object_agg(o.id, (
           select count(*) from article_poll_votes v
            where v.article_id = a.id and v.poll_id = a.poll->>'id' and v.option_id = o.id)), '{}'::jsonb)
    from articles a
    cross join lateral (select x->>'id' as id from jsonb_array_elements(a.poll->'options') x) o
   where a.id = p_article and a.status = 'published' and a.poll is not null;
$$;
revoke all on function public.article_poll_results(uuid) from public;
grant execute on function public.article_poll_results(uuid) to anon, authenticated;

-- The first vote of a device stands.
create or replace function public.vote_in_article_poll(p_article uuid, p_option text, p_visitor text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_poll jsonb;
begin
  select poll into v_poll from articles where id = p_article and status = 'published';
  if v_poll is null or not exists (
    select 1 from jsonb_array_elements(v_poll->'options') x where x->>'id' = p_option
  ) then
    raise exception 'poll-not-found';
  end if;
  perform web_write_allowed('vote', 300);
  insert into article_poll_votes (article_id, poll_id, visitor, option_id)
  values (p_article, v_poll->>'id', p_visitor, p_option)
  on conflict (article_id, poll_id, visitor) do nothing;
  return article_poll_results(p_article);
end;
$$;
revoke all on function public.vote_in_article_poll(uuid, text, text) from public;
grant execute on function public.vote_in_article_poll(uuid, text, text) to anon, authenticated;

-- ─── 3. Reviews and comments without an account ───

alter table public.reviews alter column author_id drop not null;
alter table public.comments alter column author_id drop not null;

-- Without an account there is still a name; and an article's comment without
-- one is always 'article_web' (see the top).
alter table public.reviews drop constraint if exists reviews_author_or_name;
alter table public.reviews add constraint reviews_author_or_name
  check (author_id is not null or coalesce(btrim(author_name), '') <> '');
alter table public.comments drop constraint if exists comments_author_or_web;
alter table public.comments add constraint comments_author_or_web
  check ((author_id is null) = (entity_type = 'article_web')
         and (author_id is not null or coalesce(btrim(author_name), '') <> ''));

-- 00076's two, which copy the name from the profile: with no profile the
-- name typed on the website stays.
create or replace function public.reviews_fill_author()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.author_id is null then
    return new;
  end if;
  select p.full_name, post_photo_of(p)
    into new.author_name, new.author_avatar_url
  from public.profiles p
  where p.id = new.author_id;
  return new;
end;
$$;

create or replace function public.comments_fill_author()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.author_id is null then
    return new;
  end if;
  select p.full_name, post_photo_of(p)
    into new.author_name, new.author_avatar_url
  from public.profiles p
  where p.id = new.author_id;
  return new;
end;
$$;

-- The team hears of a website comment as it does of the app's (00071). A
-- review needs nothing: its own trigger (00065) already tells them.
create or replace function public.on_web_comment()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_title text;
  v_text  text;
begin
  if new.entity_type <> 'article_web' or new.status <> 'pending' then
    return new;
  end if;
  select title into v_title from articles where id = new.entity_id;
  v_text := new.author_name || ': ' || snippet(new.body, 120);
  perform notify_people(
    moderator_profile_ids('moderation', null),
    'תגובה חדשה מהאתר ממתינה לאישור', coalesce(v_title || ' · ', '') || v_text || ' — בניהול ← תגובות.',
    'New website comment awaiting approval', coalesce(v_title || ' · ', '') || v_text || ' — Panel → Comments.',
    null, 'moderation', new.id
  );
  return new;
end;
$$;
revoke all on function public.on_web_comment() from public, anon, authenticated;
drop trigger if exists comments_web_notify on public.comments;
create trigger comments_web_notify
  after insert on public.comments
  for each row execute function public.on_web_comment();

create or replace function public.add_web_comment(p_article uuid, p_name text, p_text text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text := btrim(coalesce(p_name, ''));
  v_text text := btrim(coalesce(p_text, ''));
begin
  if char_length(v_name) not between 2 and 60 then raise exception 'name-length'; end if;
  if char_length(v_text) not between 2 and 2000 then raise exception 'text-length'; end if;
  if not exists (select 1 from articles where id = p_article and status = 'published') then
    raise exception 'article-not-found';
  end if;
  perform web_write_allowed('comment', 20);
  insert into comments (entity_type, entity_id, author_id, author_name, body, status)
  values ('article_web', p_article, null, v_name, v_text, 'pending');
end;
$$;
revoke all on function public.add_web_comment(uuid, text, text) from public;
grant execute on function public.add_web_comment(uuid, text, text) to anon, authenticated;

create or replace function public.add_web_review(p_business uuid, p_rating int, p_name text, p_text text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text := btrim(coalesce(p_name, ''));
  v_text text := btrim(coalesce(p_text, ''));
begin
  if p_rating is null or p_rating not between 1 and 5 then raise exception 'rating'; end if;
  if char_length(v_name) not between 2 and 60 then raise exception 'name-length'; end if;
  if char_length(v_text) > 2000 then raise exception 'text-length'; end if;
  if not exists (select 1 from businesses where id = p_business and status = 'active') then
    raise exception 'business-not-found';
  end if;
  perform web_write_allowed('review', 10);
  insert into reviews (business_id, author_id, author_name, rating, body, status)
  values (p_business, null, v_name, p_rating, nullif(v_text, ''), 'pending');
end;
$$;
revoke all on function public.add_web_review(uuid, int, text, text) from public;
grant execute on function public.add_web_review(uuid, int, text, text) to anon, authenticated;

-- ─── 4. Statistics ───

alter table public.business_events drop constraint if exists business_events_kind_check;
alter table public.business_events add constraint business_events_kind_check check (kind in (
  'view', 'call', 'website', 'whatsapp', 'directions', 'share', 'instagram', 'facebook', 'email', 'menu',
  'order', 'reserve', 'deal'));

-- Cards shown in category pages: a count per business per day, not a row
-- each — a category page shows up to a few dozen cards at every visit.
create table if not exists public.business_impressions (
  business_id uuid not null references public.businesses(id) on delete cascade,
  day         date not null,
  platform    text not null check (platform in ('app', 'web')),
  total       bigint not null default 0,
  primary key (business_id, day, platform)
);
alter table public.business_impressions enable row level security;
-- No policies: the functions are the only way in.
grant all on public.business_impressions to service_role;

create or replace function public.record_business_impressions(p_businesses uuid[], p_platform text)
returns void
language sql
security definer
set search_path = public
as $$
  insert into business_impressions (business_id, day, platform, total)
  select b.id, (now() at time zone 'Asia/Jerusalem')::date, p_platform, 1
    from businesses b
   where b.id = any (p_businesses[1:100])
   order by b.id
  on conflict (business_id, day, platform) do update set total = business_impressions.total + 1;
$$;
revoke all on function public.record_business_impressions(uuid[], text) from public;
grant execute on function public.record_business_impressions(uuid[], text) to anon, authenticated;

-- 00051's two readings, with the impressions beside the events. An
-- impression has no visitors: who saw a card is not kept.
create or replace function public.business_stats(
  p_business uuid,
  p_from     date,
  p_to       date,
  p_bucket   text default 'day'
)
returns table (period date, kind text, total bigint, visitors bigint)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not (is_admin() or owns_business(p_business)) then
    raise exception 'not allowed';
  end if;
  if p_bucket not in ('day', 'week', 'month') then
    raise exception 'bucket must be day, week or month';
  end if;

  return query
    with local as (
      select e.kind, e.visitor, (e.created_at at time zone 'Asia/Jerusalem')::date as d, 1::bigint as n
        from business_events e
       where e.business_id = p_business
         and e.created_at >= (p_from::timestamp at time zone 'Asia/Jerusalem')
         and e.created_at <  ((p_to + 1)::timestamp at time zone 'Asia/Jerusalem')
      union all
      select 'impression', null, i.day, i.total
        from business_impressions i
       where i.business_id = p_business and i.day between p_from and p_to
    )
    select case p_bucket
             when 'day' then l.d
             when 'week' then l.d - extract(dow from l.d)::int
             else date_trunc('month', l.d)::date
           end as period,
           l.kind,
           sum(l.n)::bigint as total,
           count(distinct l.visitor) as visitors
      from local l
     group by 1, 2
     order by 1, 2;
end;
$$;

create or replace function public.business_stats_totals(
  p_business uuid,
  p_from     date,
  p_to       date
)
returns table (kind text, total bigint, visitors bigint)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not (is_admin() or owns_business(p_business)) then
    raise exception 'not allowed';
  end if;

  return query
    select e.kind, count(*), count(distinct e.visitor)
      from business_events e
     where e.business_id = p_business
       and e.created_at >= (p_from::timestamp at time zone 'Asia/Jerusalem')
       and e.created_at <  ((p_to + 1)::timestamp at time zone 'Asia/Jerusalem')
     group by e.kind
    union all
    select 'impression', sum(i.total)::bigint, 0::bigint
      from business_impressions i
     where i.business_id = p_business and i.day between p_from and p_to
    having sum(i.total) > 0;
end;
$$;
