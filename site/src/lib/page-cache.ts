/** The languages a page is cached in (proxy.conf: the key ends in the
 *  `lang` cookie): none, Hebrew, English. */
const CACHE_LANGS = ['', 'he', 'en'];

/** How many are fetched at once. nginx lets one address have forty pages
 *  in a burst and ten a second after it, the server included. */
const AT_ONCE = 6;

/** Has nginx fetch a new copy of each page, in each language, in place of
 *  the one it keeps for a minute. Only the live server's nginx honours the
 *  header, and only from the server itself (deploy/next/cache.conf); a
 *  local run skips it. One that fails keeps its old copy until the minute
 *  is up. */
export async function freshCopies(urls: string[]): Promise<void> {
  if (process.env.NODE_ENV !== 'production') return;
  const jobs = urls.flatMap((url) => CACHE_LANGS.map((lang) => ({ url, lang })));
  const worker = async () => {
    for (let job = jobs.shift(); job; job = jobs.shift()) {
      await fetch(job.url, {
        headers: { 'X-Modiin4u-Refresh': '1', ...(job.lang ? { Cookie: `lang=${job.lang}` } : {}) },
        redirect: 'manual',
        cache: 'no-store',
        signal: AbortSignal.timeout(8000),
      }).then((r) => r.arrayBuffer()).catch(() => null);
    }
  };
  await Promise.all(Array.from({ length: AT_ONCE }, worker));
}
