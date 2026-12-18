import { cache } from 'react';
import { db } from '../supabase';

// Residents' recommendations (00098), written in the app; the site only
// shows the approved ones. Every read here answers with nothing when it
// fails: the block on a business page is hidden and the feed is empty, and
// neither the page nor the build fails with it (the table may not be in the
// database yet).

export type Recommendation = {
  id: string; author_name: string | null; author_avatar_url: string | null;
  title: string | null; body: string; photos: string[] | null;
  business_id: string | null; event_id: string | null; neighborhood_id: string | null;
  me_too_count: number | null; approved_at: string | null;
  businesses: { slug: string | null; name: string; name_en: string | null } | null;
  events: { title: string } | null;
  neighborhoods: { name: string; name_en: string | null } | null;
};

const FIELDS = 'id,author_name,author_avatar_url,title,body,photos,business_id,event_id,neighborhood_id,me_too_count,approved_at,'
  + 'businesses!posts_business_id_fkey(slug,name,name_en),events!posts_event_id_fkey(title),neighborhoods!posts_neighborhood_id_fkey(name,name_en)';

/** The newest approved recommendations, as many as one read returns. */
export const recommendations = cache(async (): Promise<Recommendation[]> => {
  try {
    const { data } = await db.from('posts').select(FIELDS).eq('status', 'approved')
      .order('approved_at', { ascending: false, nullsFirst: false }).limit(1000);
    return (data ?? []) as unknown as Recommendation[];
  } catch {
    return [];
  }
});

/** One business's: how many, and the newest few. */
export async function businessRecommendations(businessId: string, most = 3): Promise<{ count: number; latest: Recommendation[] }> {
  try {
    const { data, count } = await db.from('posts').select(FIELDS, { count: 'exact' })
      .eq('status', 'approved').eq('business_id', businessId)
      .order('approved_at', { ascending: false, nullsFirst: false }).limit(most);
    const latest = (data ?? []) as unknown as Recommendation[];
    return { count: count ?? latest.length, latest };
  } catch {
    return { count: 0, latest: [] };
  }
}
