import type { Lang } from '../i18n';
import { href, plain } from '../seo';
import { categoryPath, eventPath } from '../routes';
import { categoryScore, longEnough, queryWords, score } from '../search-match';
import { searchIndex, type Indexed, type IndexedCategory, type SearchIndex } from './search-index';

export type HitKind = 'business' | 'event' | 'deal' | 'listing' | 'news';

/** One row of the results, whatever it came from (SearchHit). */
export type Hit = { kind: HitKind; title: string; subtitle: string; href: string; image: string | null;
  /** A paid-for story, marked as one. */
  sponsored?: boolean };

/** A category that answers the words, and how many businesses its page lists. */
export type CategoryHit = { name: string; href: string; count: number };

/** What the bar shows while someone types: a few of each kind. `browse` is
 *  offered where there is nothing else to show — before anything is typed,
 *  and when nothing matches. `total` is how many the results page lists. */
export type Suggestions = {
  q: string;
  categories: CategoryHit[];
  groups: { kind: HitKind; hits: Hit[] }[];
  browse: CategoryHit[];
  total: number;
};

/** Today's date in Israel, "2026-10-08". */
function israelToday(): string {
  return new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Jerusalem', year: 'numeric', month: '2-digit', day: '2-digit' }).format(new Date());
}

const join = (parts: (string | null | undefined)[]) => parts.map((p) => (p ?? '').trim()).filter(Boolean).join(' · ');

/** The rows that answer every word, in the order they are held, with how
 *  well each does. */
function answering<T>(rows: Indexed<T>[], words: string[]): { row: T; score: number }[] {
  const out: { row: T; score: number }[] = [];
  for (const r of rows) {
    const s = score(r.fields, words);
    if (s !== null) out.push({ row: r.row, score: s });
  }
  return out;
}

const promoted = (until: string | null) => !!until && Date.parse(until) > Date.now();

function categoryHit(c: IndexedCategory, lang: Lang): CategoryHit {
  return { name: (lang === 'en' && c.name_en?.trim()) || c.name, href: href(categoryPath(c.slug)), count: c.count };
}

/** Two categories under one name (the panel has two spelt "Asian" in
 *  English) are offered once, the fuller one. */
function unique(list: CategoryHit[]): CategoryHit[] {
  const seen = new Set<string>();
  return list.filter((c) => !seen.has(c.name.trim()) && seen.add(c.name.trim()));
}

function categoriesFor(index: SearchIndex, words: string[], lang: Lang): CategoryHit[] {
  return unique(index.categories
    .flatMap((c) => { const s = categoryScore(c.keys, words); return s === null ? [] : [{ c, s }]; })
    .sort((a, b) => a.s - b.s || b.c.count - a.c.count)
    .map(({ c }) => categoryHit(c, lang)))
    .slice(0, 3);
}

const browseCategories = (index: SearchIndex, lang: Lang) => unique(index.categories
  .filter((c) => c.main)
  .sort((a, b) => b.count - a.count)
  .map((c) => categoryHit(c, lang)))
  .slice(0, 8);

/** Everything that answers, by kind. Businesses (parks too) stand with a
 *  running promotion first, then the better match — a name before a
 *  category, a category before a description — then those with a picture;
 *  events are those still to come, soonest first; deals those still running;
 *  articles the better match first, and the newest first among equals. Businesses, listings and articles stop at a
 *  hundred each: one common letter matched 645 articles and 215 businesses
 *  (6 Nov), every one drawn as a card on an address nginx never caches. */
function find(index: SearchIndex, words: string[], lang: Lang) {
  const local = (he: string | null | undefined, en: string | null | undefined) => (lang === 'en' && en?.trim()) || he || '';
  const today = israelToday();
  const now = Date.now();

  const businesses = answering(index.businesses, words)
    .sort((a, b) => Number(promoted(b.row.promoted_until)) - Number(promoted(a.row.promoted_until))
      || a.score - b.score
      || Number(!!(b.row.cover_url || b.row.og_image_url)) - Number(!!(a.row.cover_url || a.row.og_image_url)))
    .slice(0, 100)
    .map(({ row: b }): Hit => ({
      kind: 'business',
      title: local(b.name, b.name_en),
      subtitle: join([plain(b.short_description ?? b.full_description, 160), local(b.neighborhoods?.name, b.neighborhoods?.name_en)]),
      href: href(`/business/${b.slug || b.id}/`),
      image: b.cover_url || b.og_image_url,
    }));

  // An event is still to come until the day it ends (or starts, when it
  // gives no end) is over, so one running today is found.
  const events = answering(index.events, words)
    .filter(({ row: e }) => { const last = (e.end_date ?? e.start_date)?.slice(0, 10); return !last || last >= today; })
    .sort((a, b) => a.score - b.score)
    .map(({ row: e }): Hit => {
      const m = /^(\d{1,2}):(\d{2})/.exec(e.start_time ?? '');
      return {
        kind: 'event', title: e.title,
        subtitle: join([e.venue_name, !e.is_all_day && m ? `${m[1]}:${m[2]}` : null]),
        href: href(eventPath(e)), image: e.image_url || e.og_image,
      };
    });

  const deals = answering(index.deals, words)
    .filter(({ row: o }) => !o.end_at || Date.parse(o.end_at) > now)
    .sort((a, b) => Number(promoted(b.row.promoted_until)) - Number(promoted(a.row.promoted_until)) || a.score - b.score)
    .map(({ row: o }): Hit => ({
      kind: 'deal', title: o.name,
      subtitle: local(o.businesses?.name, o.businesses?.name_en),
      href: href(`/deal/${o.id}/`), image: o.image_url,
    }));

  const listings = answering(index.listings, words)
    .slice(0, 100)
    .map(({ row: l }): Hit => ({
      kind: 'listing', title: l.title,
      subtitle: join([l.address, local(l.neighborhoods?.name, l.neighborhoods?.name_en)]),
      href: href(`/listing/${l.id}/`), image: l.cover_url,
    }));

  const articles = answering(index.articles, words)
    .sort((a, b) => a.score - b.score)
    .slice(0, 100)
    .map(({ row: a }): Hit => ({
      kind: 'news', title: a.title, subtitle: (a.excerpt ?? a.subtitle ?? '').trim(),
      href: href(`/news/${a.slug}/`), image: a.featured_image || a.mobile_image || a.og_image,
      ...(a.is_sponsored ? { sponsored: true } : {}),
    }));

  return [
    { kind: 'business' as const, hits: businesses },
    { kind: 'event' as const, hits: events },
    { kind: 'deal' as const, hits: deals },
    { kind: 'listing' as const, hits: listings },
    { kind: 'news' as const, hits: articles },
  ].filter((g) => g.hits.length > 0);
}

/** The results page: every hit, in the order businesses, events, deals,
 *  listings, news, and the categories that answer. */
export async function search(query: string, lang: Lang): Promise<{ hits: Hit[]; categories: CategoryHit[] }> {
  const words = queryWords(query);
  if (!words.length) return { hits: [], categories: [] };
  const index = await searchIndex();
  return { hits: find(index, words, lang).flatMap((g) => g.hits), categories: categoriesFor(index, words, lang) };
}

/** How many of each kind the bar shows. */
const FEW: Record<HitKind, number> = { business: 4, event: 3, deal: 2, listing: 2, news: 3 };

export async function suggest(query: string, lang: Lang): Promise<Suggestions> {
  const index = await searchIndex();
  const q = query.trim();
  const words = longEnough(q) ? queryWords(q) : [];
  if (!words.length) return { q, categories: [], groups: [], browse: browseCategories(index, lang), total: 0 };
  const found = find(index, words, lang);
  const categories = categoriesFor(index, words, lang);
  // With only one kind to show there is room for a few more of it.
  const groups = found.map((g) => ({ kind: g.kind, hits: g.hits.slice(0, found.length === 1 ? 6 : FEW[g.kind]) }));
  return {
    q, categories, groups,
    browse: found.length || categories.length ? [] : browseCategories(index, lang),
    total: found.reduce((n, g) => n + g.hits.length, 0),
  };
}
