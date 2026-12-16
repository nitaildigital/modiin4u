import { browserDb } from '@/lib/supabase';
import { currentConsent } from '@/lib/consent';
import { SUPABASE_ANON_KEY, SUPABASE_URL } from '@/lib/config';

/** What can be counted on a business page (00048, business_stats.dart). */
export type BusinessStat = 'view' | 'call' | 'website' | 'whatsapp' | 'directions' | 'share' | 'instagram' | 'menu'
  // 00097 (the client's spec of 15 Dec, "Tracking").
  | 'order' | 'reserve' | 'deal';

/** The same storage key the Flutter site used (shared_preferences keeps
 *  `flutter.<key>` in localStorage, the value JSON-encoded), so a visitor the
 *  old site already counted stays one visitor. */
const KEY = 'flutter.stats_visitor';

function randomId(): string {
  const a = new Uint8Array(16);
  crypto.getRandomValues(a);
  return Array.from(a, (b) => b.toString(16).padStart(2, '0')).join('');
}

let visitor: string | null = null;
let client: ReturnType<typeof browserDb> | null = null;

/** A random id this browser made for itself, so the panel can tell ten
 *  visits from ten visitors. Nothing about the person.
 *
 *  Kept in the browser only with the visitor's consent to analytics (the
 *  cookie notice, lib/consent.ts). Without it the id lives in memory for
 *  this visit only: the views and taps still count for the business, but
 *  this browser is not recognised the next time it comes. */
function visitorId(): string {
  if (visitor) return visitor;
  if (!currentConsent()?.analytics) return (visitor = randomId());
  try {
    const raw = localStorage.getItem(KEY);
    const saved = raw ? (JSON.parse(raw) as unknown) : null;
    if (typeof saved === 'string' && saved.length >= 8) return (visitor = saved);
    visitor = randomId();
    localStorage.setItem(KEY, JSON.stringify(visitor));
  } catch {
    // Storage the browser will not open: a visitor for this visit only.
    visitor ??= randomId();
  }
  return visitor;
}

/** Counts [stat] for the business through record_business_event, which
 *  anyone may call (a view counts once per visitor per half hour, by the
 *  database). In the background: the button does its job whatever happens. */
export function track(businessId: string, stat: BusinessStat): void {
  // Only the live site counts: before launch every visit is someone testing,
  // and a test visit is a real row in the client's statistics.
  // tool/deploy_site.sh --live builds with NEXT_PUBLIC_RECORD_STATS=1.
  if (process.env.NEXT_PUBLIC_RECORD_STATS !== '1') return;
  try {
    void (client ??= browserDb()).rpc('record_business_event', {
      p_business: businessId, p_kind: stat, p_platform: 'web', p_visitor: visitorId(),
    }).then(() => undefined, () => undefined);
  } catch { /* never fails the page */ }
}

/** Counts each business's card as shown once, through
 *  record_business_impressions (00097): a number per business per day, with
 *  nothing about who saw it. `keepalive`, as the last ones are sent while
 *  the reader is leaving the page. */
export function trackImpressions(businessIds: string[]): void {
  if (process.env.NEXT_PUBLIC_RECORD_STATS !== '1' || !businessIds.length) return;
  try {
    void fetch(`${SUPABASE_URL}/rest/v1/rpc/record_business_impressions`, {
      method: 'POST', keepalive: true,
      headers: { apikey: SUPABASE_ANON_KEY, Authorization: `Bearer ${SUPABASE_ANON_KEY}`, 'Content-Type': 'application/json' },
      body: JSON.stringify({ p_businesses: businessIds, p_platform: 'web' }),
    }).catch(() => undefined);
  } catch { /* never fails the page */ }
}

/** Counts a view of an article through record_article_view (00066): once
 *  per visitor per article per half hour, by the database — as the current
 *  site counts it. Only on the live site, as above. */
export function trackArticleView(articleId: string): void {
  if (process.env.NEXT_PUBLIC_RECORD_STATS !== '1') return;
  try {
    void (client ??= browserDb()).rpc('record_article_view', {
      p_article: articleId, p_platform: 'web', p_visitor: visitorId(),
    }).then(() => undefined, () => undefined);
  } catch { /* never fails the page */ }
}
