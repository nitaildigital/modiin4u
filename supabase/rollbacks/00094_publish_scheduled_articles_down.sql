-- ============================================================
-- Modiin4u — rollback of migrations 00094 and 00093 (NOT a migration)
--
-- Kept outside supabase/migrations so tool/run_migrations.py never runs it.
-- Run by hand, in one transaction, only if scheduled publishing has to be
-- undone:
--
--     psql "$DB_URL" -v ON_ERROR_STOP=1 -1 -f supabase/rollbacks/00094_publish_scheduled_articles_down.sql
--
-- Stops the job and removes its function. Articles still waiting are put
-- back to draft, with their time kept, so nothing publishes and nothing is
-- lost. The enum value 00093 added stays: Postgres cannot remove one, and
-- unused it does nothing.
-- ============================================================

select cron.unschedule('publish-scheduled-articles')
 where exists (select 1 from cron.job where jobname = 'publish-scheduled-articles');
drop function if exists public.publish_scheduled_articles();
update public.articles set status = 'draft' where status = 'scheduled';
