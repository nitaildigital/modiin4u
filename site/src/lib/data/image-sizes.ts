import { cache } from 'react';
import { db } from '../supabase';

export type ImageSize = { width: number; height: number };

/** The width and height of pictures by their address, as the panel and our
 *  measuring script recorded them (`image_sizes`, 00091), for the share tags
 *  and the feed. A picture never measured is simply missing: its tags go
 *  without a size rather than with a made-up one. */
export async function imageSizes(urls: (string | null | undefined)[]): Promise<Map<string, ImageSize>> {
  const wanted = [...new Set(urls.filter((u): u is string => !!u))];
  const out = new Map<string, ImageSize>();
  // A hundred addresses at a time: they travel in the request's address.
  // A failed read leaves the sizes out: they are optional, and the article
  // or the feed must not fail for them (the client's reads throw).
  try {
    for (let i = 0; i < wanted.length; i += 100) {
      const { data } = await db.from('image_sizes').select('url,width,height').in('url', wanted.slice(i, i + 100));
      for (const r of (data ?? []) as { url: string; width: number; height: number }[]) out.set(r.url, { width: r.width, height: r.height });
    }
  } catch {
    return new Map();
  }
  return out;
}

export const imageSize = cache(async (url: string | null | undefined): Promise<ImageSize | null> => {
  if (!url) return null;
  return (await imageSizes([url])).get(url) ?? null;
});
