-- ============================================================
-- Modiin4u — rollback of migration 00095 (NOT a migration)
--
-- Kept outside supabase/migrations so tool/run_migrations.py never runs it.
-- Run by hand, in one transaction, only if 00095 has to be undone:
--
--     psql "$DB_URL" -v ON_ERROR_STOP=1 -1 -f supabase/rollbacks/00095_restaurants_page_settings_down.sql
--
-- Removes the restaurants page's settings; the site then falls back to
-- WordPress's title and description and shows no opening words.
-- ============================================================

delete from public.app_settings where key = 'restaurants_page';
