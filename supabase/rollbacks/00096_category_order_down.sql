-- ============================================================
-- Modiin4u — rollback of migration 00096 (NOT a migration)
--
-- Kept outside supabase/migrations so tool/run_migrations.py never runs it.
-- Run by hand, in one transaction, only if 00096 has to be undone:
--
--     psql "$DB_URL" -v ON_ERROR_STOP=1 -1 -f supabase/rollbacks/00096_category_order_down.sql
--
-- First put back a website and a panel from before 00096: both read the
-- column, and a category page fails without it. The places set by hand are
-- lost with the column.
-- ============================================================

drop function if exists public.set_business_position(uuid, uuid, integer);
drop function if exists public.set_category_order(uuid, uuid[]);
alter table public.entity_categories drop constraint if exists entity_categories_sort_order_positive;
alter table public.entity_categories drop column if exists sort_order;
notify pgrst, 'reload schema';
