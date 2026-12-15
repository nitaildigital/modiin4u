import { cache } from 'react';
import { db } from '../supabase';

/** The client's own figure (his brief, 15 Dec), until the panel sets one. */
const MEMBERS = 54000;

/** How many are in the residents' Facebook group: one number, from the panel
 *  (Home builder → "קבוצת הפייסבוק"; `facebook_group` in app_settings). A
 *  failed read keeps the figure above, so the strip never costs the page. */
export const groupMembers = cache(async (): Promise<number> => {
  try {
    const { data } = await db.from('app_settings').select('value').eq('key', 'facebook_group').maybeSingle();
    const n = Number((data?.value as { members?: unknown } | null)?.members);
    return Number.isFinite(n) && n > 0 ? Math.floor(n) : MEMBERS;
  } catch {
    return MEMBERS;
  }
});
