import { createClient } from '@supabase/supabase-js';
import { SUPABASE_ANON_KEY, SUPABASE_URL } from '../config';
import { categoryKey, fold, nameWords, type Fields } from '../search-match';

/** Everything the search looks through, read once and held for two minutes
 *  (the site's own REVALIDATE: a panel edit is found within that). Results
 *  appear while someone types, so asking the database each time — five reads
 *  a keystroke — is not an option; matched in memory they come back at once
 *  and cost the database one round of reads however many people search. */
const TTL = 2 * 60 * 1000;

/** Its own client: this module does the holding, so Next's data cache (which
 *  refuses anything over 2 MB, and would age the rows a second time) is left
 *  out of it. */
const reader = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
  auth: { persistSession: false, autoRefreshToken: false },
  global: { fetch: (input, init) => fetch(input, { ...init, cache: 'no-store', signal: AbortSignal.timeout(10_000) }) },
});

/** Every row of a read, a thousand at a time (the API's page size): a single
 *  read stops there without saying so. A failed read throws, so that it
 *  never passes for "nothing found". */
async function all<T>(what: string, page: (from: number, to: number) => PromiseLike<{ data: unknown; error: { message: string } | null }>): Promise<T[]> {
  const out: T[] = [];
  for (let from = 0; ; from += 1000) {
    const { data, error } = await page(from, from + 999);
    if (error) throw new Error(`search ${what}: ${error.message}`);
    const rows = (data ?? []) as T[];
    out.push(...rows);
    if (rows.length < 1000) return out;
  }
}

type Hood = { name: string | null; name_en: string | null } | null;

export type BusinessRow = {
  id: string; slug: string | null; kind: string; name: string; name_en: string | null;
  short_description: string | null; full_description?: string | null;
  cover_url: string | null; og_image_url: string | null; promoted_until: string | null; neighborhoods: Hood;
};
export type EventRow = {
  id: string; slug: string | null; title: string; short_description: string | null; venue_name: string | null; start_date: string | null;
  start_time: string | null; end_date: string | null; is_all_day: boolean | null; image_url: string | null; og_image: string | null;
};
export type DealRow = {
  id: string; name: string; description: string | null; image_url: string | null; end_at: string | null;
  promoted_until: string | null; businesses: { name: string | null; name_en: string | null } | null;
};
export type ListingRow = { id: string; title: string; address: string | null; cover_url: string | null; neighborhoods: Hood };
export type ArticleRow = {
  id: string; slug: string; title: string; subtitle: string | null; excerpt: string | null;
  featured_image: string | null; mobile_image: string | null; og_image: string | null;
  is_sponsored: boolean | null;
};
type CategoryRow = { id: string; slug: string; name: string; name_en: string | null; parent_id: string | null; in_menus: boolean | null };

/** A row beside what it is matched on, folded once here rather than at every
 *  keystroke. */
export type Indexed<T> = { row: T; fields: Fields };

export type IndexedCategory = { slug: string; name: string; name_en: string | null; main: boolean; count: number; keys: string[] };

export type SearchIndex = {
  businesses: Indexed<BusinessRow>[];
  events: Indexed<EventRow>[];
  deals: Indexed<DealRow>[];
  listings: Indexed<ListingRow>[];
  articles: Indexed<ArticleRow>[];
  categories: IndexedCategory[];
};

const folded = (...texts: (string | null | undefined)[]) => texts.map(fold).filter(Boolean);
/** A row's names, whole and word by word. */
const named = (...names: (string | null | undefined)[]) => ({ names: folded(...names), words: nameWords(...names) });

async function load(): Promise<SearchIndex> {
  const [businesses, long, categories, links, events, deals, listings, articles] = await Promise.all([
    all<BusinessRow>('businesses', (a, b) => reader.from('businesses')
      .select('id,slug,kind,name,name_en,short_description,cover_url,og_image_url,promoted_until,neighborhoods!businesses_neighborhood_id_fkey(name,name_en)')
      .eq('status', 'active')
      .order('promoted_until', { ascending: false, nullsFirst: false }).order('created_at', { ascending: false }).order('id').range(a, b)),
    // The long description only where there is no short one, for the line
    // under the name: read for every business it would be most of the weight.
    all<{ id: string; full_description: string | null }>('descriptions', (a, b) => reader.from('businesses')
      .select('id,full_description').eq('status', 'active').is('short_description', null).order('id').range(a, b)),
    all<CategoryRow>('categories', (a, b) => reader.from('categories')
      .select('id,slug,name,name_en,parent_id,in_menus').eq('scope', 'business').eq('is_active', true)
      .order('sort_order').order('id').range(a, b)),
    all<{ entity_id: string; category_id: string }>('category links', (a, b) => reader.from('entity_categories')
      .select('entity_id,category_id').eq('entity_type', 'business').order('entity_id').order('category_id').range(a, b)),
    all<EventRow>('events', (a, b) => reader.from('events')
      .select('id,slug,title,short_description,venue_name,start_date,start_time,end_date,is_all_day,image_url,og_image')
      .eq('status', 'published').order('start_date', { ascending: true }).order('id').range(a, b)),
    // The live deals, as the deals pages list them (activeOffersProvider).
    reader.from('offers').select('id,name,description,image_url,end_at,promoted_until,businesses(name,name_en)')
      .eq('status', 'active')
      .order('promoted_until', { ascending: false, nullsFirst: false }).order('is_featured', { ascending: false })
      .order('end_at', { ascending: true, nullsFirst: false }).limit(60)
      .then(({ data, error }) => {
        if (error) throw new Error(`search deals: ${error.message}`);
        return (data ?? []) as unknown as DealRow[];
      }),
    all<ListingRow>('listings', (a, b) => reader.from('listings')
      .select('id,title,address,cover_url,neighborhoods(name,name_en)').eq('status', 'active')
      .order('is_featured', { ascending: false }).order('created_at', { ascending: false }).order('id').range(a, b)),
    all<ArticleRow>('articles', (a, b) => reader.from('articles')
      .select('id,slug,title,subtitle,excerpt,featured_image,mobile_image,og_image,is_sponsored').eq('status', 'published')
      .order('published_at', { ascending: false, nullsFirst: false }).order('created_at', { ascending: false }).order('id').range(a, b)),
  ]);

  const longOf = new Map(long.map((r) => [r.id, r.full_description]));

  // The old site's lists kept out of the menus ("open during the war",
  // "businesses on the site") are no description of what a business does.
  const shown = new Map(categories.filter((c) => c.in_menus !== false).map((c) => [c.id, c]));
  const keysOf = (c: CategoryRow) => [categoryKey(c.name), categoryKey(c.name_en)].filter(Boolean);

  // What each business is filed under, a sub-category bringing its parent's
  // name with it: a pizzeria is also found under restaurants.
  const filed = new Map<string, Set<string>>();
  const members = new Map<string, Set<string>>();
  const listed = new Set(businesses.filter((b) => b.kind === 'business').map((b) => b.id));
  for (const l of links) {
    const c = shown.get(l.category_id);
    if (!c) continue;
    const parent = c.parent_id ? shown.get(c.parent_id) : undefined;
    for (const at of parent ? [c, parent] : [c]) {
      if (!filed.has(l.entity_id)) filed.set(l.entity_id, new Set());
      keysOf(at).forEach((k) => filed.get(l.entity_id)!.add(k));
      // Counted as the category's page lists them.
      if (!listed.has(l.entity_id)) continue;
      if (!members.has(at.id)) members.set(at.id, new Set());
      members.get(at.id)!.add(l.entity_id);
    }
  }

  return {
    businesses: businesses.map((row) => ({
      row: { ...row, full_description: longOf.get(row.id) ?? null },
      fields: { ...named(row.name, row.name_en), cats: [...(filed.get(row.id) ?? [])], text: folded(row.short_description) },
    })),
    events: events.map((row) => ({ row, fields: { ...named(row.title), text: folded(row.short_description) } })),
    deals: deals.map((row) => ({
      row,
      fields: { ...named(row.name, row.businesses?.name, row.businesses?.name_en), text: folded(row.description) },
    })),
    listings: listings.map((row) => ({ row, fields: { ...named(row.title), text: folded(row.address) } })),
    articles: articles.map((row) => ({ row, fields: { ...named(row.title), text: folded(row.slug) } })),
    categories: [...shown.values()].map((c) => ({
      slug: c.slug, name: c.name, name_en: c.name_en, main: !c.parent_id,
      count: members.get(c.id)?.size ?? 0, keys: keysOf(c),
    })).filter((c) => c.count > 0),
  };
}

let held: { index: SearchIndex; at: number } | null = null;
let reading: Promise<SearchIndex> | null = null;

export async function searchIndex(): Promise<SearchIndex> {
  const age = held ? Date.now() - held.at : Infinity;
  if (held && age < TTL) return held.index;
  reading ??= load()
    .then((index) => { held = { index, at: Date.now() }; return index; })
    .finally(() => { reading = null; });
  // Only just out of date: answer at once with what is held, and have the
  // new rows for the next letter.
  if (held && age < 2 * TTL) {
    reading.catch((e) => console.error(e));
    return held.index;
  }
  try {
    return await reading;
  } catch (e) {
    // The database not answering: the last rows read are better than none.
    if (held) return held.index;
    throw e;
  }
}
