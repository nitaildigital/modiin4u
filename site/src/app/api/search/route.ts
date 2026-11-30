import { suggest } from '@/lib/data/search';

export const dynamic = 'force-dynamic';

/** /api/search/?q=…&lang=he — what the search bar shows while someone types.
 *  The language is part of the address, so that a copy held for one reader
 *  (nginx keeps it a minute, deploy/next/proxy.conf) is never another's. */
export async function GET(req: Request) {
  const sp = new URL(req.url).searchParams;
  const q = (sp.get('q') ?? '').slice(0, 100);
  const lang = sp.get('lang') === 'en' ? 'en' : 'he';
  const headers = { 'Cache-Control': 'no-store', 'X-Robots-Tag': 'noindex' };
  try {
    return Response.json(await suggest(q, lang), { headers });
  } catch (e) {
    console.error(e);
    // 503, which nginx does not keep: the next letter tries again.
    return Response.json({ error: 'unavailable' }, { status: 503, headers });
  }
}
