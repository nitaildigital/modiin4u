import { cache } from 'react';
import { db } from '../supabase';

/** Who wrote a story (00091): the panel's Authors. One is the default — the
 *  newsroom, "מערכת מודיעין בשבילך" — and an article that names no author
 *  is the newsroom's. */
export type Author = {
  id: string; name: string; slug: string; bio: string | null; avatar_url: string | null;
  role: string | null; facebook: string | null; linkedin: string | null; email: string | null;
  is_default: boolean;
};

const FIELDS = 'id,name,slug,bio,avatar_url,role,facebook,linkedin,email,is_default';

/** Every author shown on the site (hidden ones are not readable). */
export const authors = cache(async (): Promise<Author[]> => {
  const { data, error } = await db.from('authors').select(FIELDS).order('sort_order').order('name');
  // A failed read must not pass for "no such author": the page would answer
  // with a 404 and the article with no byline.
  if (error) throw new Error(`authors: ${error.message}`);
  return (data ?? []) as Author[];
});

/** The author of an article: its own, or the newsroom when it names none —
 *  or names one the panel has since hidden. */
export async function authorOf(authorId: string | null | undefined): Promise<Author | null> {
  // A byline is not worth the story: should the authors not be read, the
  // article shows without one, and its data names the site as its author.
  let all: Author[];
  try {
    all = await authors();
  } catch {
    return null;
  }
  return (authorId && all.find((a) => a.id === authorId)) || all.find((a) => a.is_default) || null;
}

export async function authorBySlug(slug: string): Promise<Author | null> {
  return (await authors()).find((a) => a.slug === slug) ?? null;
}

/** The author's published stories, newest first, as ids. The newsroom's are
 *  those that name it and those that name no author, or a hidden one. */
export async function authorStories(author: Author): Promise<string[]> {
  const shown = new Set((await authors()).map((a) => a.id));
  const out: string[] = [];
  // PostgREST answers at most a thousand rows at a time.
  for (let from = 0; ; from += 1000) {
    const { data, error } = await db.from('articles').select('id,author_id').eq('status', 'published')
      .order('published_at', { ascending: false, nullsFirst: false }).order('created_at', { ascending: false }).order('id')
      .range(from, from + 999);
    if (error) throw new Error(`articles: ${error.message}`);
    const rows = (data ?? []) as { id: string; author_id: string | null }[];
    for (const r of rows) {
      const theirs = r.author_id === author.id || (author.is_default && (!r.author_id || !shown.has(r.author_id)));
      if (theirs) out.push(r.id);
    }
    if (rows.length < 1000) break;
  }
  return out;
}
