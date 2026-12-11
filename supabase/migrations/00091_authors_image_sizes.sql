-- ============================================================
-- Modiin4u — Migration 00091
-- Article authors, the size of each picture, and a home block for the
-- residents' Facebook group
--
-- The client's Discover & AI tasks (10 Dec). Google judges a story by who
-- wrote it, and shows it large in Discover only with a picture 1200 px wide
-- or more:
--
--   * `authors` — who writes the stories: a name, a page of their own
--     (/author/<slug>/), a photo, a short bio, a role and their links. One
--     row is the default, "מערכת מודיעין בשבילך", the newsroom itself: an
--     article with no author is the newsroom's, so the 779 articles written
--     so far need no update. The panel edits authors; it hides one rather
--     than deleting it (removal is reversible — the client's rule).
--   * `articles.author_id` pointed at `profiles` and was empty on every
--     article; it now points at `authors`.
--   * `image_sizes` — the width and height of a picture, by its address, for
--     the share tags (og:image:width/height) and the feed, and for the
--     panel's warning under 1200 px. Its own table, not columns on
--     `articles`: writing a size into an article would move its "updated"
--     date (articles_updated_at), and Google would read 727 stories as
--     changed today.
--   * `block_type` gains `community`: the home page's block that links the
--     Facebook group and the article about it, which the panel's home
--     builder shows, edits and hides. Its row is 00092: a value added to an
--     enum cannot be used in the transaction that adds it.
--
-- Since 30 Oct a new table has no API access until it is granted; each is
-- granted here as the site, the panel and our scripts use it.
--
-- Safe to run more than once.
-- ============================================================

-- ─── 1. Authors ───

create table if not exists public.authors (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (length(trim(name)) > 0),
  slug        text not null unique check (slug ~ '^[a-z0-9]+(-[a-z0-9]+)*$'),
  bio         text,
  avatar_url  text,
  role        text,
  facebook    text,
  linkedin    text,
  email       text,
  -- The newsroom: the author of every article that names none.
  is_default  boolean not null default false,
  is_active   boolean not null default true,
  sort_order  int not null default 0,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- One default at most.
create unique index if not exists authors_one_default on public.authors (is_default) where is_default;

drop trigger if exists authors_updated_at on public.authors;
create trigger authors_updated_at before update on public.authors
  for each row execute function update_updated_at();

alter table public.authors enable row level security;

-- Anyone reads an author shown on the site; an administrator reads the
-- hidden ones too.
drop policy if exists authors_read on public.authors;
create policy authors_read on public.authors
  for select using (is_active or is_admin());

drop policy if exists authors_admin_insert on public.authors;
create policy authors_admin_insert on public.authors
  for insert to authenticated with check (is_admin());

drop policy if exists authors_admin_update on public.authors;
create policy authors_admin_update on public.authors
  for update to authenticated using (is_admin()) with check (is_admin());

-- An administrator's role holds here as on the articles (00050): writing an
-- author is the articles section's to allow.
drop policy if exists authors_role_articles_insert on public.authors;
create policy authors_role_articles_insert on public.authors
  as restrictive for insert to authenticated with check (admin_may('articles', 'create'));

drop policy if exists authors_role_articles_update on public.authors;
create policy authors_role_articles_update on public.authors
  as restrictive for update to authenticated
  using (admin_may('articles', 'edit')) with check (admin_may('articles', 'edit'));

-- No delete for anyone but the service role: the panel hides an author.
grant select on public.authors to anon, authenticated;
grant insert, update on public.authors to authenticated;
grant all on public.authors to service_role;

insert into public.authors (name, slug, is_default, sort_order)
select 'מערכת מודיעין בשבילך', 'modiin4u', true, 0
where not exists (select 1 from public.authors where is_default);

-- ─── 2. An article's author ───

alter table public.articles drop constraint if exists articles_author_id_fkey;
-- Every article's author_id was empty (10 Dec); one that is not an author's
-- id would stop the constraint, so any such value is cleared first.
update public.articles set author_id = null
 where author_id is not null and author_id not in (select id from public.authors);
alter table public.articles
  add constraint articles_author_id_fkey
  foreign key (author_id) references public.authors(id) on delete set null;

create index if not exists idx_articles_author on public.articles(author_id) where author_id is not null;

-- ─── 3. The size of a picture ───

create table if not exists public.image_sizes (
  url         text primary key,
  width       int not null check (width > 0),
  height      int not null check (height > 0),
  measured_at timestamptz not null default now()
);

alter table public.image_sizes enable row level security;

drop policy if exists image_sizes_read on public.image_sizes;
create policy image_sizes_read on public.image_sizes
  for select using (true);

-- The panel records the size of the picture it saves on an article.
drop policy if exists image_sizes_admin_insert on public.image_sizes;
create policy image_sizes_admin_insert on public.image_sizes
  for insert to authenticated with check (is_admin());

drop policy if exists image_sizes_admin_update on public.image_sizes;
create policy image_sizes_admin_update on public.image_sizes
  for update to authenticated using (is_admin()) with check (is_admin());

grant select on public.image_sizes to anon, authenticated;
grant insert, update on public.image_sizes to authenticated;
grant all on public.image_sizes to service_role;

-- ─── 4. The Facebook group's home block ───

alter type block_type add value if not exists 'community';
