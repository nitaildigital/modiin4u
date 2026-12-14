-- ============================================================
-- Modiin4u — Migration 00095
-- The restaurants page's title, description and opening words
--
-- The client (13 Dec): /search-rest-modiin/, the site's main restaurants
-- page, had its title, description and text written into the code. They are
-- kept here, in app_settings under `restaurants_page`, and edited in the
-- panel (Businesses → "עמוד המסעדות"). The title and the description are
-- the client's own words; the opening words are drawn from his description,
-- and "{count}" in them is replaced on the site by the number of
-- restaurants, counted from the data.
--
-- app_settings already exists with its grants and policies (read by all,
-- written by admins). Safe to run more than once: the row is added only if
-- there is none, so nothing the client has since written is replaced.
-- ============================================================

insert into public.app_settings (key, value)
select 'restaurants_page', jsonb_build_object(
  'title', 'מסעדות במודיעין 2026: כל המסעדות, כשרות, משלוחים ופתוח בשבת',
  'description', 'כל המסעדות במודיעין מכבים רעות במקום אחד: בשרי, חלבי, אסייתי, פיצה והמבורגר, עם כשרות, משלוחים, פתוח בשבת ושעות פתיחה. מפה וסינון מהיר.',
  'intro', '{count} מסעדות במודיעין מכבים רעות במקום אחד: בשרי, חלבי, אסייתי, פיצה והמבורגר. אפשר לסנן לפי כשרות, משלוחים ופתוח בשבת, ולראות את כולן על המפה.'
)
where not exists (select 1 from public.app_settings where key = 'restaurants_page');
