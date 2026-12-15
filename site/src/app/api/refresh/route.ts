import { after, NextResponse, type NextRequest } from 'next/server';
import { revalidateTag } from 'next/cache';
import { SITE_URL, SUPABASE_ANON_KEY, SUPABASE_URL } from '@/lib/config';
import { categoryPath, ROUTES } from '@/lib/routes';
import { href } from '@/lib/seo';
import { renewTableTag } from '@/lib/supabase';
import { isUuid } from '@/lib/params';
import { freshCopies } from '@/lib/page-cache';

/** What a business's page and the lists it stands in are drawn from. */
const TABLES = ['businesses', 'entity_categories', 'categories', 'business_hours', 'business_menu_items', 'entity_media'];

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

/** A row read now, past every cache, as anyone may read it. */
async function rows<T>(path: string): Promise<T[]> {
  const res = await fetch(`${SUPABASE_URL}/rest/v1/${path}`, {
    headers: { apikey: SUPABASE_ANON_KEY, Authorization: `Bearer ${SUPABASE_ANON_KEY}` },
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
 *  the main category above it, which lists it too; and the directory and
 *  the restaurants page. */
async function pagesOf(businesses: string[], categories: string[]): Promise<string[]> {
  const list = `(${businesses.join(',')})`;
  const [own, links, cats] = await Promise.all([
    businesses.length ? rows<{ slug: string | null }>(`businesses?select=slug&id=in.${list}`) : [],
    businesses.length ? rows<{ category_id: string }>(`entity_categories?select=category_id&entity_type=eq.business&entity_id=in.${list}`) : [],
    rows<{ id: string; slug: string; parent_id: string | null }>('categories?select=id,slug,parent_id&scope=eq.business'),
  ]);
  const byId = new Map(cats.map((c) => [c.id, c]));
  const wanted = new Set([...categories, ...links.map((l) => l.category_id)]);
  for (const id of [...wanted]) {
    const parent = byId.get(id)?.parent_id;
    if (parent) wanted.add(parent);
  }
  return [...new Set([
    ...own.filter((b) => b.slug).map((b) => `/business/${b.slug}/`),
    ...[...wanted].map((id) => byId.get(id)).filter((c) => !!c).map((c) => categoryPath(c.slug)),
    ROUTES.businesses, ROUTES.restaurants,
  ])].slice(0, MAX_PAGES);
}

export function OPTIONS() {
  return new NextResponse(null, { status: 204, headers: CORS });
}

/** POST /api/refresh/ — called by the panel after a business or a
 *  category's order is saved (lib/features/admin/providers/site_refresh.dart;
 *  the client, 15 Dec: a change took minutes to show). Drops the cached
 *  reads of the tables a business is drawn from, then has nginx take a new
 *  copy of each page it is on. `{ businesses: [id], categories: [id] }`,
 *  with the admin's own token: each call costs the database a page's worth
 *  of reads, so it is not for anyone to make. */
export async function POST(req: NextRequest) {
  const token = req.headers.get('authorization') ?? '';
  if (!/^Bearer \S+$/.test(token) || !(await isAdmin(token))) {
    return NextResponse.json({ error: 'admins only' }, { status: 403, headers: CORS });
  }
  const body = await req.json().catch(() => null) as { businesses?: unknown; categories?: unknown } | null;
  const ids = (v: unknown) => (Array.isArray(v) ? v.filter((x): x is string => typeof x === 'string' && isUuid(x)).slice(0, 50) : []);
  const pages = await pagesOf(ids(body?.businesses), ids(body?.categories));
  for (const table of TABLES) revalidateTag(renewTableTag(table));
  // After the answer: Next drops the tagged reads as this handler ends, and
  // a page fetched before that would be drawn from the old ones.
  after(() => freshCopies(pages.map((p) => SITE_URL + href(p))));
  return NextResponse.json({ pages }, { headers: CORS });
}
