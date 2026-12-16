import { plain } from './seo';

// Where things that are not the story's own stand within it: its banners and
// the cards of the businesses it mentions.

const textOf = (s: string) => s.replace(/<[^>]*>/g, '');

/** The places the story can be cut: the end of each paragraph of its own —
 *  never inside a list, a table, a quote or a figure — passing over the
 *  empty ones WordPress left. */
function breaks(html: string): number[] {
  const tags = /<(\/?)(p|ul|ol|table|blockquote|figure)\b[^>]*>/gi;
  const cuts: number[] = [];
  let depth = 0;
  let from = 0;
  for (const m of html.matchAll(tags)) {
    const closing = m[1] === '/';
    if (m[2].toLowerCase() === 'p') {
      if (!closing || depth > 0) continue;
      const end = m.index + m[0].length;
      if (!plain(html.slice(from, end))) continue;
      cuts.push(end);
      from = end;
    } else {
      depth = Math.max(0, depth + (closing ? -1 : 1));
    }
  }
  return cuts;
}

/** The end of the paragraph nearest the story's middle, for the banner there
 *  (the client, 4 Nov); null when the story is too short to have one: it
 *  takes two paragraphs or more on each side, and one at least after
 *  [after], the banner above it. */
function middleOf(html: string, cuts: number[], after: number | null): number | null {
  if (cuts.length < 4) return null;
  const clear = after == null ? 1 : Math.max(1, cuts.indexOf(after) + 1);
  const able = cuts.slice(clear, -1);
  if (!able.length) return null;
  // Nearest the middle of what is read, not of the markup: a photo's tag is
  // long and says nothing.
  const half = textOf(html).length / 2;
  const at = (c: number) => textOf(html.slice(0, c)).length;
  const cut = able.reduce((best, c) => (Math.abs(at(c) - half) < Math.abs(at(best) - half) ? c : best));
  // One very long paragraph can leave no break near the middle; a banner at
  // nine tenths would sit on the one at the end (6 of 583 stories, 4 Nov).
  const share = at(cut) / (half * 2);
  return share < 0.25 || share > 0.75 ? null : cut;
}

export type StoryPart = { html: string } | { slot: 'top' | 'middle' } | { business: string };

/** The story in order, with what stands in it: the top banner after the
 *  second paragraph (the client, 15 Dec; before, it came ahead of the
 *  first), the middle one halfway, and each mentioned business's card after
 *  the paragraph that first names it — at the end, when none does. */
export function layStory(html: string, slots: { top: boolean; middle: boolean }, businesses: { id: string; names: string[] }[]): StoryPart[] {
  const cuts = breaks(html);
  const placed: { at: number; part: StoryPart }[] = [];
  for (const b of businesses) {
    const names = b.names.map((n) => plain(n)).filter((n) => n.length > 1);
    const at = cuts.find((c, i) => {
      const said = plain(html.slice(i ? cuts[i - 1] : 0, c));
      return names.some((n) => said.includes(n));
    });
    placed.push({ at: at ?? html.length, part: { business: b.id } });
  }
  const top = slots.top ? cuts[1] ?? html.length : null;
  if (top != null) placed.push({ at: top, part: { slot: 'top' } });
  const middle = slots.middle ? middleOf(html, cuts, top) : null;
  if (middle != null) placed.push({ at: middle, part: { slot: 'middle' } });
  // At one place, a card goes before a banner: it belongs to the paragraph.
  placed.sort((a, b) => a.at - b.at || Number('slot' in a.part) - Number('slot' in b.part));

  const out: StoryPart[] = [];
  let from = 0;
  for (const p of placed) {
    if (html.slice(from, p.at).trim()) out.push({ html: html.slice(from, p.at) });
    out.push(p.part);
    from = p.at;
  }
  if (html.slice(from).trim()) out.push({ html: html.slice(from) });
  return out;
}

/** Minutes to read it, at two hundred words a minute; one at least. */
export function readingMinutes(html: string): number {
  const words = plain(html).split(/\s+/).filter(Boolean).length;
  return Math.max(1, Math.round(words / 200));
}
