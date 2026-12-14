import { cache } from 'react';
import { db } from '../supabase';

// The stories the Shabbat page links to (the client, 13 Dec). Optional: the
// page stands without them, so a failed read leaves the link out rather than
// failing the page (db throws on a failed read).

export type StoryLink = { slug: string; title: string };

/** The section the weekly Torah column is filed in ("עירוני"). */
const TORAH_SECTION = 'municipal-news';

/** The newest Torah column: the newest story in עירוני whose title opens
 *  with one of the weeks' parashot ("פרשת מקץ: …"). By the name, not by
 *  "פרשת" alone — "פרשת הצבוע במודיעין" is news. Null when there is none. */
export const latestTorahColumn = cache(async (parashot: string[]): Promise<StoryLink | null> => {
  const names = [...new Set(parashot)].filter(Boolean);
  if (!names.length) return null;
  try {
    const { data: cats } = await db.from('categories').select('id').eq('slug', TORAH_SECTION).eq('scope', 'article').limit(1);
    const cat = cats?.[0]?.id as string | undefined;
    if (!cat) return null;
    const { data: stories } = await db.from('articles').select('id,slug,title')
      .eq('status', 'published').like('title', 'פרשת %').order('published_at', { ascending: false }).limit(20);
    const columns = ((stories ?? []) as { id: string; slug: string; title: string }[])
      .filter((a) => names.some((n) => a.title.startsWith(n + ':') || a.title.startsWith(n + ' -') || a.title.startsWith(n + ' –')));
    if (!columns.length) return null;
    const { data: links } = await db.from('entity_categories').select('entity_id')
      .eq('entity_type', 'article').eq('category_id', cat).in('entity_id', columns.map((a) => a.id));
    const filed = new Set((links ?? []).map((l) => l.entity_id as string));
    const a = columns.find((x) => filed.has(x.id));
    return a ? { slug: a.slug, title: a.title } : null;
  } catch {
    return null;
  }
});

/** A published story by its slug, for a link with its own title. */
export const storyLink = cache(async (slug: string): Promise<StoryLink | null> => {
  try {
    const { data } = await db.from('articles').select('slug,title').eq('slug', slug).eq('status', 'published').limit(1);
    const a = data?.[0] as StoryLink | undefined;
    return a ?? null;
  } catch {
    return null;
  }
});
