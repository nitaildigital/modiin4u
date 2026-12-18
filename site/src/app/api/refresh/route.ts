import { after, NextResponse, type NextRequest } from 'next/server';
import { revalidateTag } from 'next/cache';
import { SITE_URL, SUPABASE_ANON_KEY, SUPABASE_URL } from '@/lib/config';
import { categoryPath, ROUTES } from '@/lib/routes';
import { href } from '@/lib/seo';
import { renewTableTag } from '@/lib/supabase';
import { isUuid } from '@/lib/params';
import { freshCopies } from '@/lib/page-cache';

/** What a business's page and the lists it stands in are drawn from, and a
 *  story's. */
const TABLES = [
  'businesses', 'entity_categories', 'categories', 'business_hours', 'business_menu_items', 'entity_media',
  'offers', 'jobs', 'reviews', 'comments', 'articles', 'article_businesses', 'posts',
];

/** At most this many pages are fetched again per call; one business has
 *  under ten. The rest follow within nginx's minute. */
const MAX_PAGES = 30;

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST',
  'Access-Control-Allow-Headers': 'authorization, content-type',
  'Access-Control-Max-Age': '86400',
  'Cache-Control': 'no-store',
};

/** A row read now, past every cache, as anyone may read it — or, with the
 *  caller's own [token], as the panel does. */
async function rows<T>(path: string, token = `Bearer ${SUPABASE_ANON_KEY}`): Promise<T[]> {
  const res = await fetch(`${SUPABASE_URL}/rest/v1/${path}`, {
    headers: { apikey: SUPABASE_ANON_KEY, Authorization: token },
    cache: 'no-store', signal: AbortSignal.timeout(8000),
  });
  return res.ok ? res.json() : [];
}

/** Whether the caller is signed in to the panel: the database answers, from
 *  the token the panel sends. */
async function isAdmin(token: string): Promise<boolean> {
  try {
    const res = await fetch(`${SUPABASE_URL}/rest/v1/rpc/is_admin`, {
      method: 'POST', body: '{}', cache: 'no-store', signal: AbortSignal.timeout(8000),
      headers: { apikey: SUPABASE_ANON_KEY, Authorization: token, 'Content-Type': 'application/json' },
    });
    return res.ok && (await res.json()) === true;
  } catch {
    return false;
  }
}

/** The addresses to fetch again: each business's page; every category it is
 *  in and those named in the call (one it was just taken out of), each with
 *  the main category above it, which lists it too; its deals and jobs; and
 *  the directory, the restaurants page, the deals, the jobs and the home
 *  page, whose cards carry its deal. */
async function pagesOf(businesses: string[], categories: string[]): Promise<string[]> {
  const list = `(${businesses.join(',')})`;
  const [own, links, cats, deals, jobs] = await Promise.all([
    businesses.length ? rows<{ slug: string | null }>(`businesses?select=slug&id=in.${list}`) : [],
    businesses.length ? rows<{ category_id: string }>(`entity_categories?select=category_id&entity_type=eq.business&entity_id=in.${list}`) : [],
    rows<{ id: string; slug: string; parent_id: string | null }>('categories?select=id,slug,parent_id&scope=eq.business'),
    businesses.length ? rows<{ id: string }>(`offers?select=id&status=eq.active&business_id=in.${list}&limit=5`) : [],
    businesses.length ? rows<{ id: string }>(`jobs?select=id&status=eq.active&business_id=in.${list}&limit=5`) : [],
  ]);
  const byId = new Map(cats.map((c) => [c.id, c]));
  const wanted = new Set([...categories, ...links.map((l) => l.category_id)]);
  for (const id of [...wanted]) {
    const parent = byId.get(id)?.parent_id;
    if (parent) wanted.add(parent);
  }
  return [...new Set([
    ...own.filter((b) => b.slug).map((b) => `/business/${b.slug}/`),
    // The panel names a recommendation by its business; the feed shows it
    // and the business's name.
    ...(businesses.length ? ['/recommendations/'] : []),
    ...[...wanted].map((id) => byId.get(id)).filter((c) => !!c).map((c) => categoryPath(c.slug)),
    ROUTES.businesses, ROUTES.restaurants,
    ...(businesses.length ? ['/', '/deals/', '/jobs/'] : []),
    ...deals.map((d) => `/deal/${d.id}/`), ...jobs.map((j) => `/jobs/${j.id}/`),
  ])].slice(0, MAX_PAGES);
}

/** A story's page, the news and its categories, and the home page. Read as
 *  the panel reads them: one just taken off the site has a page to renew
 *  too. */
async function pagesOfArticles(articles: string[], token: string): Promise<string[]> {
  if (!articles.length) return [];
  const list = `(${articles.join(',')})`;
  const [own, links] = await Promise.all([
    rows<{ slug: string | null }>(`articles?select=slug&id=in.${list}`, token),
    rows<{ categories: { slug: string } | null }>(`entity_categories?select=categories(slug)&entity_type=eq.article&entity_id=in.${list}`, token),
  ]);
  return [...new Set([
    ...own.filter((a) => a.slug).map((a) => `/news/${a.slug}/`),
    '/news/', '/modiin-news/', '/',
    ...links.map((l) => l.categories?.slug).filter((s) => !!s).map((s) => `/new/${s}/`),
  ])].slice(0, MAX_PAGES);
}

/** The recommendations feed and the page of each business a recommendation
 *  tags. Read as the panel reads them: one just hidden or rejected has pages
 *  to renew too. */
async function pagesOfPosts(posts: string[], token: string): Promise<string[]> {
  if (!posts.length) return [];
  const own = await rows<{ businesses: { slug: string | null } | null }>(
    `posts?select=businesses!posts_business_id_fkey(slug)&id=in.(${posts.join(',')})`, token);
  return [...new Set([
    '/recommendations/',
    ...own.map((p) => p.businesses?.slug).filter((s) => !!s).map((s) => `/business/${s}/`),
  ])].slice(0, MAX_PAGES);
}

export function OPTIONS() {
  return new NextResponse(null, { status: 204, headers: CORS });
}

/** POST /api/refresh/ — called by the panel after a business, its deals,
 *  jobs or reviews, a category's order, a story or a comment on it, or a
 *  recommendation is saved (lib/features/admin/providers/site_refresh.dart;
 *  the client, 15 Dec: a change took minutes to show). Drops the cached
 *  reads of the tables a business is drawn from, then has nginx take a new
 *  copy of each page it is on. `{ businesses: [id], categories: [id], articles: [id], posts: [id] }`,
 *  with the admin's own token: each call costs the database a page's worth
 *  of reads, so it is not for anyone to make. */
export async function POST(req: NextRequest) {
  const token = req.headers.get('authorization') ?? '';
  if (!/^Bearer \S+$/.test(token) || !(await isAdmin(token))) {
    return NextResponse.json({ error: 'admins only' }, { status: 403, headers: CORS });
  }
  const body = await req.json().catch(() => null) as { businesses?: unknown; categories?: unknown; articles?: unknown; posts?: unknown } | null;
  const ids = (v: unknown) => (Array.isArray(v) ? v.filter((x): x is string => typeof x === 'string' && isUuid(x)).slice(0, 50) : []);
  const [businesses, categories, articles, posts] = [ids(body?.businesses), ids(body?.categories), ids(body?.articles), ids(body?.posts)];
  const pages = [...new Set((await Promise.all([
    // A story or a recommendation alone changes nothing in the directory.
    (articles.length || posts.length) && !businesses.length && !categories.length ? [] : pagesOf(businesses, categories),
    pagesOfArticles(articles, token),
    pagesOfPosts(posts, token),
  ])).flat())];
  for (const table of TABLES) revalidateTag(renewTableTag(table));
  // After the answer: Next drops the tagged reads as this handler ends, and
  // a page fetched before that would be drawn from the old ones.
  after(() => freshCopies(pages.map((p) => SITE_URL + href(p))));
  return NextResponse.json({ pages }, { headers: CORS });
}
