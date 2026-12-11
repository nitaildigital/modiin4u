-- ============================================================
-- Modiin4u — rollback of migration 00091 (NOT a migration)
--
-- Kept outside supabase/migrations so tool/run_migrations.py never runs it.
-- Run by hand, in one transaction, only if 00091 has to be undone, after
-- 00092's rollback:
--
--     psql "$DB_URL" -v ON_ERROR_STOP=1 -1 -f supabase/rollbacks/00091_authors_image_sizes_down.sql
--
-- What it does:
--   1. Points articles.author_id back at profiles, as 00005 made it. Every
--      article's author is cleared first: an author's id is not a profile's.
--      The site then shows every story as the newsroom's again — roll the
--      site back with it.
--   2. Drops `authors` and `image_sizes`. The sizes are measurements and
--      can be taken again; the authors the panel added are lost, so copy
--      them out first if they are wanted.
--   3. Leaves the enum value `community` in block_type: Postgres cannot
--      remove a value from an enum, and an unused one does no harm.
-- ============================================================

alter table public.articles drop constraint if exists articles_author_id_fkey;
update public.articles set author_id = null where author_id is not null;
alter table public.articles
  add constraint articles_author_id_fkey
  foreign key (author_id) references public.profiles(id) on delete set null;
drop index if exists public.idx_articles_author;

drop table if exists public.authors;
drop table if exists public.image_sizes;
