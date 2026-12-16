import { cache } from 'react';
import { db } from '../supabase';
import type { Lang } from '../i18n';
import type { HoursRow } from '../hours';

export type Article = {
  id: string; slug: string; title: string; subtitle: string | null;
  excerpt: string | null; body: string | null; featured_image: string | null; og_image: string | null;
  seo_title: string | null; meta_description: string | null; published_at: string | null;
  updated_at: string | null; noindex: boolean | null; canonical_url: string | null; view_count: number | null; share_count: number | null;
  /** The picture's credit the newsroom types in the panel ("צילום: …",
   *  "באדיבות …"), shown under the picture; empty on the imported rows. */
  credit: string | null;
  /** Who wrote it (`authors`, 00091); none is the newsroom's. */
  author_id: string | null;
  og_title: string | null; og_description: string | null; meta_keywords: string | null;
  /** Its own banners — top, middle, end — from the panel's editor (00087). */
  banners: unknown;
  /** Paid for: marked "ממומן" wherever it is listed (the client, 15 Dec). */
  is_sponsored: boolean | null;
  /** The "בקצרה" box under the headline, and the poll at the story's end
   *  (00097); both optional, from the panel's editor. */
  key_points: string[] | null;
  poll: Poll | null;
};

export type Poll = { id: string; question: string; options: { id: string; text: string }[] };

const FIELDS = 'id,slug,title,subtitle,excerpt,body,featured_image,og_image,seo_title,meta_description,published_at,updated_at,noindex,view_count,share_count,credit,author_id,og_title,og_description,meta_keywords,canonical_url,banners,is_sponsored,key_points,poll';
const LIST_FIELDS = 'id,slug,title,excerpt,featured_image,published_at,is_sponsored';

/** One published article by its slug — or by its old address's slug. */
export const articleBySlug = cache(async (slug: string): Promise<Article | null> => {
  const { data } = await db.from('articles').select(FIELDS).eq('slug', slug).eq('status', 'published').maybeSingle();
  return data as Article | null;
});

export type ArticleCard = Pick<Article, 'id' | 'slug' | 'title' | 'excerpt' | 'featured_image' | 'published_at' | 'is_sponsored'>;

export async function latestArticles(limit: number, excludeId?: string): Promise<ArticleCard[]> {
  let q = db.from('articles').select(LIST_FIELDS).eq('status', 'published')
    .order('published_at', { ascending: false, nullsFirst: false }).limit(limit + 1);
  if (excludeId) q = q.neq('id', excludeId);
  const { data } = await q;
  return ((data ?? []) as ArticleCard[]).slice(0, limit);
}

export type Category = { id: string; slug: string; name: string; name_en: string | null; scope: string; parent_id: string | null };

/** The categories an article or business is filed under. */
export async function categoriesOf(entityType: 'article' | 'business', id: string): Promise<Category[]> {
  const { data } = await db.from('entity_categories')
    .select('categories(id,slug,name,name_en,scope,parent_id)').eq('entity_type', entityType).eq('entity_id', id);
  return ((data ?? []) as unknown as { categories: Category | null }[]).map((r) => r.categories).filter(Boolean) as Category[];
}

export function categoryName(c: Pick<Category, 'name' | 'name_en'>, lang: Lang): string {
  return lang === 'en' && c.name_en ? c.name_en : c.name;
}

/** The newest articles in the same categories, else the newest overall. */
export async function relatedArticles(articleId: string, categoryIds: string[], limit = 4): Promise<ArticleCard[]> {
  if (categoryIds.length) {
    const { data: links } = await db.from('entity_categories').select('entity_id')
      .eq('entity_type', 'article').in('category_id', categoryIds).neq('entity_id', articleId).limit(400);
    const ids = [...new Set((links ?? []).map((l) => l.entity_id as string))];
    if (ids.length) {
      const { data } = await db.from('articles').select(LIST_FIELDS).eq('status', 'published').in('id', ids.slice(0, 300))
        .order('published_at', { ascending: false, nullsFirst: false }).limit(limit);
      if (data?.length) return data as ArticleCard[];
    }
  }
  return latestArticles(limit, articleId);
}

export type Comment = { id: string; parent_id: string | null; body: string; author_name: string | null; created_at: string; entity_type: 'article' | 'article_web' };

/** The approved comments under an article: the app's and, as `article_web`,
 *  those written here without an account (00097). */
export async function articleComments(articleId: string): Promise<Comment[]> {
  const { data } = await db.from('comments').select('id,parent_id,body,author_name,created_at,entity_type')
    .in('entity_type', ['article', 'article_web']).eq('entity_id', articleId).eq('status', 'approved').order('created_at');
  return (data ?? []) as Comment[];
}

export type ReactionKind = 'like' | 'happy' | 'surprised' | 'disappointed';
export type Reactions = Record<ReactionKind, number>;

/** How many chose each reaction, the app's likes among them (00097). A
 *  failed read counts none: the story still opens. */
export async function articleReactions(articleId: string): Promise<Reactions> {
  const none = { like: 0, happy: 0, surprised: 0, disappointed: 0 };
  const { data } = await db.rpc('article_reaction_counts', { p_article: articleId }).then((r) => r, () => ({ data: null }));
  return { ...none, ...(data as Partial<Reactions> | null) };
}

/** The votes of the story's poll, by option id. */
export async function pollResults(articleId: string): Promise<Record<string, number>> {
  const { data } = await db.rpc('article_poll_results', { p_article: articleId }).then((r) => r, () => ({ data: null }));
  return (data ?? {}) as Record<string, number>;
}

export type Mentioned = {
  id: string; slug: string | null; name: string; name_en: string | null;
  logo_url: string | null; cover_url: string | null; hours_text: string | null; business_hours: HoursRow[] | null;
};

/** The businesses the story mentions, as the editor chose them
 *  (`article_businesses`); only those still on the site. */
export async function mentionedBusinesses(articleId: string): Promise<Mentioned[]> {
  const { data: links } = await db.from('article_businesses').select('business_id').eq('article_id', articleId).limit(10);
  const ids = (links ?? []).map((l) => l.business_id as string);
  if (!ids.length) return [];
  const { data } = await db.from('businesses').select('id,slug,name,name_en,logo_url,cover_url,hours_text,business_hours(day_of_week,open_time,close_time)')
    .in('id', ids).eq('status', 'active').order('name');
  return (data ?? []) as unknown as Mentioned[];
}
