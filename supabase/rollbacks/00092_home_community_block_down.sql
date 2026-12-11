-- ============================================================
-- Modiin4u — rollback of migration 00092 (NOT a migration)
--
-- Kept outside supabase/migrations so tool/run_migrations.py never runs it.
-- Run by hand, in one transaction, only if 00092 has to be undone:
--
--     psql "$DB_URL" -v ON_ERROR_STOP=1 -1 -f supabase/rollbacks/00092_home_community_block_down.sql
--
-- Removes the home page's Facebook group block. Switching it off in the
-- panel's home builder does the same for the site and can be undone there.
-- ============================================================

delete from public.home_blocks where block_type = 'community';
