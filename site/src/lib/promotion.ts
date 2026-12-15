/** The columns that say whether a business is promoted. */
export const PROMOTION_FIELDS = 'promoted_until,is_featured,featured_start,featured_end';

export type Promotion = {
  promoted_until: string | null; is_featured: boolean | null;
  featured_start: string | null; featured_end: string | null;
};

/** Whether a business is promoted now (the client, 15 Dec): the panel's
 *  "Promoted" switch inside its dates — an empty date is no limit — or an
 *  approved promotion request (00069) still running. Asked each time a page
 *  is drawn, so a promotion ends by itself when its date passes. The app
 *  asks the same (Business.isPromoted). */
export function isPromoted(b: Promotion): boolean {
  const now = Date.now();
  if (b.promoted_until && Date.parse(b.promoted_until) > now) return true;
  return !!b.is_featured
    && !(b.featured_start && Date.parse(b.featured_start) > now)
    && !(b.featured_end && Date.parse(b.featured_end) < now);
}
