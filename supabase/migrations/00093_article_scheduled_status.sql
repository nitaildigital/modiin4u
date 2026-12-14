-- ============================================================
-- Modiin4u — Migration 00093
-- Articles: a "scheduled" status
--
-- The client (13 Dec): a story written ahead, published on its own at a set
-- time. A scheduled article keeps its time in `published_at` and is not
-- shown anywhere — the read policies show `published` only — until 00094's
-- job publishes it.
--
-- On its own because a new enum value cannot be used in the transaction
-- that adds it; 00094 uses it.
-- ============================================================

alter type public.article_status add value if not exists 'scheduled';
