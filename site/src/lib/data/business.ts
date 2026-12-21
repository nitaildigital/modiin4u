import { cache } from 'react';
import { isPromoted, PROMOTION_FIELDS, type Promotion } from '../promotion';
import type { HoursRow } from '../hours';
import { db } from '../supabase';
import { isUuid } from '../params';
import type { Lang } from '../i18n';

/** One business page's row, the columns the page and its metadata read
 *  (business_repository.dart fetchById, Business.fromJson). */
export type Business = {
  id: string; slug: string | null; kind: string;
  name: string; name_en: string | null;
  short_description: string | null; full_description: string | null;
  phone: string | null; website: string | null; whatsapp: string | null; instagram: string | null;
  address: string | null; latitude: number | null; longitude: number | null;
  logo_url: string | null; cover_url: string | null; og_image_url: string | null;
  rating: number | null; review_count: number | null; kosher_level: string | null;
  has_delivery: boolean | null; has_outdoor: boolean | null; is_accessible: boolean | null;
  has_parking: boolean | null; pet_friendly: boolean | null; open_on_shabbat: boolean | null;
  hours_text: string | null; google_place_id: string | null;
  /** A reservation link: a restaurant that takes bookings (acceptsReservations). */
  cta_reserve_url: string | null;
  cta_order_url: string | null; cta_menu_url: string | null;
  waze_url: string | null; google_maps_url: string | null; has_takeaway: boolean | null;
  meta_title: string | null; meta_description: string | null; meta_keywords: string | null;
  og_title: string | null; og_description: string | null; noindex: boolean | null; canonical_url: string | null;
  updated_at: string | null; neighborhood_id: string | null;
  /** The account that runs the business, if any — who reads its Messages. */
  owner_id: string | null;
  neighborhoods: { id: string; name: string; name_en: string | null; slug: string | null } | null;
  business_hours: HoursRow[];
} & Promotion;

const FIELDS = 'id,slug,kind,name,name_en,short_description,full_description,phone,website,whatsapp,instagram,'
  + 'address,latitude,longitude,logo_url,cover_url,og_image_url,rating,review_count,kosher_level,'
  + 'has_delivery,has_outdoor,is_accessible,has_parking,pet_friendly,open_on_shabbat,hours_text,google_place_id,cta_reserve_url,cta_order_url,cta_menu_url,waze_url,google_maps_url,has_takeaway,'
  + PROMOTION_FIELDS + ','
  + 'meta_title,meta_description,meta_keywords,og_title,og_description,noindex,canonical_url,updated_at,neighborhood_id,owner_id,'
  + 'neighborhoods!businesses_neighborhood_id_fkey(id,name,name_en,slug),business_hours(day_of_week,open_time,close_time)';

/** One active business or park, by its slug or by its id — the app takes
 *  both: its own cards link by id, the old site's articles by slug. */
export const businessBySlugOrId = cache(async (key: string): Promise<Business | null> => {
  const k = key.trim().replace(/\/+$/, '');
  if (!k) return null;
  const { data, error } = await db.from('businesses').select(FIELDS)
    .eq(isUuid(k) ? 'id' : 'slug', k).eq('status', 'active').limit(1).maybeSingle();
  // A failed read is an error page, not "no such business": a 404 would tell
  // Google the page is gone.
  if (error) throw new Error(`business ${k}: ${error.message}`);
  return data as Business | null;
});

/** The name in the reader's language (localName): English where the panel
 *  has one, Hebrew otherwise. */
export function localName(he: string, en: string | null | undefined, lang: Lang): string {
  const e = en?.trim();
  return lang === 'en' && e ? e : he;
}

/** The photographs WordPress had for it, in their order (businessGalleryProvider),
 *  each with the alt text WordPress's media library gave it, where it had one. */
export const businessGallery = cache(async (id: string): Promise<{ url: string; alt: string | null }[]> => {
  const { data } = await db.from('entity_media').select('sort_order,media(url,alt_text)')
    .eq('entity_type', 'business').eq('entity_id', id).eq('role', 'gallery').order('sort_order', { ascending: true });
  return ((data ?? []) as unknown as { media: { url: string | null; alt_text: string | null } | null }[])
    .filter((r) => !!r.media?.url)
    .map((r) => ({ url: r.media!.url!, alt: r.media!.alt_text?.trim() || null }));
});

export type Review = {
  id: string; author_name: string | null; rating: number; body: string | null; created_at: string | null;
  /** The author's photo, only when they agreed to show it (00076). */
  author_avatar_url: string | null;
  /** Photographs attached to the review (00076). */
  photos: string[] | null;
  profiles: { full_name: string | null } | null;
  /** The answer under it — the business's owner's or the team's (00089). */
  admin_response: string | null;
  responded_by: string | null;
};

/** The approved reviews, newest first. The website has no accounts, so no
 *  one's own pending review is ever among them (businessReviewsProvider). */
export const businessReviews = cache(async (id: string): Promise<Review[]> => {
  const { data } = await db.from('reviews')
    .select('id,author_name,author_avatar_url,photos,rating,body,created_at,admin_response,responded_by,profiles!reviews_author_id_fkey(full_name)')
    .eq('business_id', id).eq('status', 'approved').order('created_at', { ascending: false });
  return (data ?? []) as unknown as Review[];
});

export type Reply = { id: string; entity_id: string; author_name: string | null; body: string | null; created_at: string | null };

/** Residents' approved replies under these reviews, oldest first, by review
 *  id (reviewRepliesProvider; the web page shows the approved ones only). */
export async function reviewReplies(reviewIds: string[]): Promise<Record<string, Reply[]>> {
  if (!reviewIds.length) return {};
  const { data } = await db.from('comments').select('id,entity_id,author_name,body,created_at')
    .eq('entity_type', 'review').in('entity_id', reviewIds).eq('status', 'approved')
    .order('created_at', { ascending: true });
  const out: Record<string, Reply[]> = {};
  for (const r of (data ?? []) as Reply[]) (out[r.entity_id] ??= []).push(r);
  return out;
}

export type MenuItem = { id: string; section: string | null; name: string; description: string | null; price_agorot: number | null; is_available: boolean | null };

/** The menu the panel keeps, in its order; empty for most businesses. */
export const businessMenu = cache(async (id: string): Promise<MenuItem[]> => {
  const { data } = await db.from('business_menu_items').select('id,section,name,description,price_agorot,is_available')
    .eq('business_id', id).order('sort_order', { ascending: true });
  return (data ?? []) as MenuItem[];
});

type Cat = { id: string; slug: string; name: string; name_en: string | null; parent_id: string | null; in_menus: boolean | null };
export type { Cat as BusinessCategory };
export type Kind = { category: Cat; rootSlug: string };

const activeCategories = cache(async (): Promise<Cat[]> => {
  const { data } = await db.from('categories').select('id,slug,name,name_en,parent_id,in_menus')
    .eq('scope', 'business').eq('is_active', true).order('sort_order', { ascending: true });
  return (data ?? []) as Cat[];
});

/** A thousand at a time, the API's page size: one read stops there without
 *  saying so (627 links on 6 Nov). */
const categoryLinks = cache(async (): Promise<{ entity_id: string; category_id: string }[]> => {
  const out: { entity_id: string; category_id: string }[] = [];
  for (let from = 0; ; from += 1000) {
    const { data } = await db.from('entity_categories').select('entity_id,category_id')
      .eq('entity_type', 'business').order('entity_id').order('category_id').range(from, from + 999);
    out.push(...((data ?? []) as typeof out));
    if (!data || data.length < 1000) break;
  }
  return out;
});

/** The category each business is named by, keyed by business id, and the
 *  slug at the top of its branch (businessPrimaryCategoryProvider): the most
 *  specific one in the menus — a pizzeria is "פיצה", not "מסעדות". */
export const primaryKinds = cache(async (): Promise<Record<string, Kind>> => {
  const [cats, links] = await Promise.all([activeCategories(), categoryLinks()]);
  const byId = new Map(cats.map((c) => [c.id, c]));
  const chosen: Record<string, Cat> = {};
  for (const l of links) {
    const c = byId.get(l.category_id);
    if (!c || c.in_menus === false) continue;
    const have = chosen[l.entity_id];
    if (!have || (have.parent_id == null && c.parent_id != null)) chosen[l.entity_id] = c;
  }
  const rootOf = (c: Cat) => {
    let at = c;
    for (let d = 0; d < 5 && at.parent_id; d++) {
      const p = byId.get(at.parent_id);
      if (!p) break;
      at = p;
    }
    return at.slug;
  };
  return Object.fromEntries(Object.entries(chosen).map(([id, c]) => [id, { category: c, rootSlug: rootOf(c) }]));
});

/** Every category a business is filed under, the narrowest first, each with
 *  the slug at the top of its branch: what its schema.org type is read from
 *  (schemaType), where the one category it is named by (primaryKinds) can be
 *  a list like "פתוח בשבת" that says nothing of what it is. */
export async function businessCategorySlugs(businessId: string): Promise<{ slug: string; rootSlug: string }[]> {
  const [cats, links] = await Promise.all([activeCategories(), categoryLinks()]);
  const byId = new Map(cats.map((c) => [c.id, c]));
  const rootOf = (c: Cat) => {
    let at = c;
    for (let d = 0; d < 5 && at.parent_id; d++) {
      const p = byId.get(at.parent_id);
      if (!p) break;
      at = p;
    }
    return at.slug;
  };
  return links.filter((l) => l.entity_id === businessId).map((l) => byId.get(l.category_id))
    .filter((c): c is Cat => !!c && !NOT_A_KIND.test(c.name))
    .sort((x, y) => Number(!x.parent_id) - Number(!y.parent_id))
    .map((c) => ({ slug: c.slug, rootSlug: rootOf(c) }));
}

/** For a business filed under מסעדות or one of its sub-categories, the
 *  cuisines those sub-categories name, for its structured data
 *  (`servesCuisine`); null for any other business. A sub-category's name
 *  carries the town ("אסייתי במודיעין"), which a cuisine does not; the
 *  kashrut ones ("מסעדות כשרות במודיעין") and the food trucks are not
 *  cuisines, and are left out. */
export async function restaurantCuisines(businessId: string): Promise<string[] | null> {
  const [cats, links] = await Promise.all([activeCategories(), categoryLinks()]);
  const restaurants = cats.find((c) => c.slug === 'restaurants');
  if (!restaurants) return null;
  const mine = links.filter((l) => l.entity_id === businessId)
    .map((l) => cats.find((c) => c.id === l.category_id))
    .filter((c): c is Cat => !!c && (c.id === restaurants.id || c.parent_id === restaurants.id));
  if (!mine.length) return null;
  const cuisines = mine.filter((c) => c.parent_id === restaurants.id && !/כשר|^מסעדות|פודטראק/.test(c.name))
    .map((c) => c.name.replace(/\s+במודיעין(\s+והסביבה)?\s*$/, '').trim()).filter(Boolean);
  return [...new Set(cuisines)];
}

export type BusinessCard = {
  id: string; slug: string | null; name: string; name_en: string | null;
  short_description: string | null; full_description: string | null; address: string | null;
  cover_url: string | null; og_image_url: string | null; logo_url: string | null;
  rating: number | null; review_count: number | null; neighborhood_id: string | null; open_on_shabbat: boolean | null;
  hours_text: string | null; business_hours: HoursRow[] | null;
  neighborhoods: { name: string; name_en: string | null } | null;
} & Promotion;

/** Every active business (not parks), promoted first, then newest
 *  (businessesProvider → fetchAll). */
const activeBusinesses = cache(async (): Promise<BusinessCard[]> => {
  const { data } = await db.from('businesses')
    .select('id,slug,name,name_en,short_description,full_description,address,cover_url,og_image_url,logo_url,rating,review_count,neighborhood_id,'
      + `open_on_shabbat,hours_text,business_hours(day_of_week,open_time,close_time),${PROMOTION_FIELDS},neighborhoods!businesses_neighborhood_id_fkey(name,name_en)`)
    .eq('status', 'active').eq('kind', 'business')
    .order('promoted_until', { ascending: false, nullsFirst: false }).order('created_at', { ascending: false }).order('id');
  return (data ?? []) as unknown as BusinessCard[];
});

/** Lists that say where a place is or a detail of it, not what it is: two
 *  businesses in one shopping centre are not alike. */
const NOT_A_KIND = /כשר|ישפרו|שילת|מע["״]ר|פתוח|מרכזים מסחריים/;

/** The businesses like this one (the client's spec, 15 Dec: "פיצריות
 *  נוספות", where the page had whatever stood in the same neighbourhood —
 *  a vet under a pizzeria): those in its narrowest category, or, when it is
 *  alone there, in the main category above it. The promoted first, then
 *  those with a photograph. [category] heads the row. */
export async function similarBusinesses(b: Business, most = 6): Promise<{ cards: BusinessCard[]; category: Cat | null; kinds: Record<string, Kind> }> {
  const [all, kinds, cats, links] = await Promise.all([activeBusinesses(), primaryKinds(), activeCategories(), categoryLinks()]);
  const members = new Map<string, Set<string>>();
  const add = (category: string, business: string) => {
    if (!members.has(category)) members.set(category, new Set());
    members.get(category)!.add(business);
  };
  const byId = new Map(cats.map((c) => [c.id, c]));
  for (const l of links) {
    add(l.category_id, l.entity_id);
    const parent = byId.get(l.category_id)?.parent_id;
    if (parent) add(parent, l.entity_id);
  }
  const others = (c: Cat) => all.filter((x) => x.id !== b.id && members.get(c.id)?.has(x.id));
  const mine = links.filter((l) => l.entity_id === b.id).map((l) => byId.get(l.category_id))
    .filter((c): c is Cat => !!c && c.in_menus !== false && !NOT_A_KIND.test(c.name));
  const size = (c: Cat) => members.get(c.id)?.size ?? 0;
  const own = [...mine].sort((x, y) => Number(!x.parent_id) - Number(!y.parent_id) || size(x) - size(y));
  const above = own.map((c) => (c.parent_id ? byId.get(c.parent_id) : undefined)).filter((c): c is Cat => !!c);
  const category = [...own, ...above].find((c) => others(c).length > 0) ?? null;
  if (!category) return { cards: [], category: null, kinds };
  // The paid ones first, as on the category pages, then the best rated (the
  // client, 21 Dec); an unrated one after the rated, those with a photograph
  // before those without.
  const rank = (x: BusinessCard) => (isPromoted(x) ? 0 : 1);
  const stars = (x: BusinessCard) => ((x.review_count ?? 0) > 0 ? x.rating ?? 0 : 0);
  const photo = (x: BusinessCard) => (x.cover_url || x.og_image_url ? 0 : 1);
  return {
    cards: others(category).sort((x, y) => rank(x) - rank(y) || stars(y) - stars(x) || photo(x) - photo(y)).slice(0, most),
    category, kinds,
  };
}

/** Likes and "helpful" (00089) for a page's items, by id; who reacted is not
 *  given. A failed read shows no counts rather than no page. */
export async function reactionCounts(type: 'review' | 'comment' | 'article' | 'business', ids: string[]): Promise<Record<string, { likes: number; helpful: number }>> {
  if (!ids.length) return {};
  const { data } = await db.rpc('reaction_counts', { p_entity_type: type, p_ids: ids }).then((r) => r, () => ({ data: null }));
  const out: Record<string, { likes: number; helpful: number }> = {};
  for (const r of (data ?? []) as { entity_id: string; likes: number; helpful: number }[]) {
    out[r.entity_id] = { likes: Number(r.likes) || 0, helpful: Number(r.helpful) || 0 };
  }
  return out;
}
