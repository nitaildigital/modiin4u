-- ============================================================
-- Modiin4u — Migration 00099
-- The text of the events page, written in the panel
--
-- The client (21 Dec): the intro under the heading of /events/ and the
-- common questions at its foot are his to write, as the other information
-- pages are (00037). The page is the row with the slug `events`: the text
-- before a line "שאלות נפוצות" is the intro, and after it each question on
-- a line ending in "?" with its answer on the lines below, as on a
-- business's description. Not published until he has written it, so the
-- page shows neither until then.
--
-- Safe to run more than once.
-- ============================================================

insert into site_pages (slug, title_he, title_en)
values ('events', 'אירועים במודיעין', 'Events in Modiin')
on conflict (slug) do nothing;
