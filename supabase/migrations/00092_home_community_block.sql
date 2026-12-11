-- ============================================================
-- Modiin4u — Migration 00092
-- The home page's block for the residents' Facebook group
--
-- The client (10 Dec): a small block on the home page linking straight to
-- the group "מודיעין מודיעינים" and to the article about it, so Google and
-- AI answers tie the group to the site. It is a home-builder row of the new
-- type `community` (00091), so the panel shows it, edits its words and
-- links, and switches it off. Its words are the client's own, from his About
-- page ("להצטרפות לקבוצה בפייסבוק", "כל מה שצריך לדעת על הקבוצה"); the
-- picture and the summary are the article's.
--
-- Safe to run more than once: the row is added only if there is none.
-- ============================================================

insert into public.home_blocks (block_type, title, config, sort_order, is_active, published, published_at, audience)
select
  'community',
  'קבוצת הפייסבוק מודיעין מודיעינים',
  jsonb_build_object(
    'url', 'https://www.facebook.com/groups/modiinourhome',
    'link_label_he', 'להצטרפות לקבוצה בפייסבוק',
    'link_label_en', 'Join the group on Facebook',
    'article_slug', 'modiin-modiinim-facebook-group',
    'article_label_he', 'כל מה שצריך לדעת על הקבוצה',
    'article_label_en', 'All about the group'
  ),
  coalesce((select max(sort_order) + 1 from public.home_blocks), 0),
  true, true, now(), 'all'
where not exists (select 1 from public.home_blocks where block_type = 'community');
