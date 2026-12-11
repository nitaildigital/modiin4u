import { SITE_URL } from '@/lib/config';
import { db } from '@/lib/supabase';
import { href, SITE_NAME } from '@/lib/seo';

/** Google News's sitemap: the articles published in the last 48 hours, the
 *  window Google reads it for (the client, 10 Dec). The full list of every
 *  page stays /sitemap.xml. Built at most every ten minutes, like the feed:
 *  one small read. */
export const revalidate = 600;

const esc = (s: string) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/'/g, '&apos;');

type Row = { slug: string; title: string; published_at: string; canonical_url: string | null };

export async function GET() {
  const since = new Date(Date.now() - 48 * 3600_000).toISOString();
  const { data } = await db.from('articles')
    .select('slug,title,published_at,canonical_url')
    .eq('status', 'published').gte('published_at', since).lte('published_at', new Date().toISOString())
    .or('noindex.is.null,noindex.eq.false')
    .order('published_at', { ascending: false }).limit(1000);
  // An article whose canonical names another page is that page's copy, and
  // is not offered as news of its own.
  const rows = ((data ?? []) as Row[]).filter((a) => a.slug && !/^https?:\/\//i.test(a.canonical_url?.trim() ?? ''));
  const urls = rows.map((a) => [
    '<url>',
    `<loc>${esc(SITE_URL + href(`/news/${a.slug}/`))}</loc>`,
    '<news:news>',
    `<news:publication><news:name>${esc(SITE_NAME)}</news:name><news:language>he</news:language></news:publication>`,
    `<news:publication_date>${new Date(a.published_at).toISOString()}</news:publication_date>`,
    `<news:title>${esc(a.title)}</news:title>`,
    '</news:news>',
    '</url>',
  ].join(''));
  const xml = '<?xml version="1.0" encoding="UTF-8"?>'
    + '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:news="http://www.google.com/schemas/sitemap-news/0.9">'
    + urls.join('') + '</urlset>';
  return new Response(xml, { headers: { 'Content-Type': 'application/xml; charset=utf-8' } });
}
