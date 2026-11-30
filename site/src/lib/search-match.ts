/** How the site's search compares what was typed with what is stored. The
 *  matching is done here, over rows held in memory (data/search-index.ts),
 *  rather than by the database's `ilike`: it has to read category names too,
 *  answer while someone is still typing, and forgive the ways Hebrew is
 *  typed. */

/** Final letters count as their ordinary forms: "מוסך" finds "מוסכים". */
const FINALS: Record<string, string> = { ך: 'כ', ם: 'מ', ן: 'נ', ף: 'פ', ץ: 'צ' };

/** Left out of both sides: spaces, so "נאי תאי" finds "נאיתאי"; geresh,
 *  gershayim and quote marks, typed several ways; hyphens, the maqaf and the
 *  rest of the punctuation. */
const IGNORED = /[\s'"`´׳״‘’“”\-־–—_.,:;!?()[\]{}|/\\%*+&]/;

function foldChar(c: string): string {
  if (IGNORED.test(c)) return '';
  const low = c.toLowerCase();
  return FINALS[low] ?? low;
}

/** [text] as it is compared. */
export function fold(text: string | null | undefined): string {
  let out = '';
  for (const c of text ?? '') out += foldChar(c);
  return out;
}

/** Every business is in Modi'in, and people type it as they would to Google:
 *  "אינסטלטור במודיעין", "plumber in modiin". Next to other words it narrows
 *  nothing, and would lose the plumber whose name does not say where. */
const CITY = new Set(['מודיעין', 'במודיעין', 'modiin', 'modin', 'modein'].map(fold));
const CITY_LINK = new Set(['in', 'ב'].map(fold));

/** The words of a query, folded. Empty for a query with nothing to match. */
export function queryWords(query: string): string[] {
  const all = query.split(/[\s,()]+/).map(fold).filter(Boolean);
  if (!all.some((w) => CITY.has(w))) return all;
  const rest = all.filter((w) => !CITY.has(w) && !CITY_LINK.has(w));
  return rest.length ? rest : all;
}

/** Whether there is enough typed to suggest from: two letters. */
export function longEnough(query: string): boolean {
  return fold(query).length >= 2;
}

/** The forms of a word tried against category names only, so that one finds
 *  the other: "מסעדה" and "מסעדות", "plumbers" and "Plumber". Too short a
 *  stem would match half the list, so each keeps a few letters. */
function forms(word: string): string[] {
  const out = [word];
  const cut = (end: string, keep: number) => {
    if (word.endsWith(end) && word.length - end.length >= keep) out.push(word.slice(0, -end.length));
  };
  cut(fold('ים'), 3);
  cut('ות', 3);
  cut('ה', 3);
  cut('es', 4);
  cut('s', 4);
  return out;
}

/** The words of a name one by one, folded: what a match can begin. */
export function nameWords(...names: (string | null | undefined)[]): string[] {
  return names.flatMap((n) => (n ?? '').split(/[\s\-־–—.,:;()|/]+/)).map(fold).filter(Boolean);
}

/** "ה", "ו", "ב" and the other letters Hebrew writes onto a word's front. */
const PREFIX = new Set([...'הובלמשכ'].map(fold));

/** Whether [word] begins [token], with up to two such letters before it:
 *  "שבת" begins "בשבת" and "והשבת", not "תושבת". */
function begins(token: string, word: string): boolean {
  if (token.startsWith(word)) return true;
  for (let n = 1; n <= 2 && PREFIX.has(token[n - 1]); n++) {
    if (token.startsWith(word, n)) return true;
  }
  return false;
}

/** What one row is matched on. `names` is what it is called, and `words`
 *  those names' own words; `cats` the categories it is filed under; `text`
 *  everything else it is found by. Each entry is folded, and kept apart so
 *  that a word cannot match across the end of one field and the start of the
 *  next. */
export type Fields = { names: string[]; words?: string[]; cats?: string[]; text?: string[] };

/** How well a row answers the words, lower being better, or null when it does
 *  not: 0 a name starting with them, 1 all of them in the names, 2 all in the
 *  names or categories, 3 only with the rest of its text — and half a step
 *  worse where one is found only in the middle of a name's word. Every word
 *  has to be found somewhere, in any order. */
export function score(fields: Fields, words: string[]): number | null {
  if (!words.length) return null;
  let worst = 1;
  let inside = 0;
  for (const w of words) {
    if (fields.names.some((n) => n.includes(w))) {
      if (fields.words && !fields.words.some((t) => begins(t, w))) inside = 0.5;
      continue;
    }
    if (fields.cats?.length && forms(w).some((f) => fields.cats!.some((c) => c.includes(f)))) {
      worst = Math.max(worst, 2);
      continue;
    }
    if (fields.text?.some((t) => t.includes(w))) {
      worst = 3;
      continue;
    }
    return null;
  }
  const whole = words.join('');
  return worst === 1 && fields.names.some((n) => n.startsWith(whole)) ? 0 : worst + inside;
}

/** A category name without the city most of them end with ("פיצה במודיעין",
 *  "Dentists in Modiin"): matched with it, "מודיעין" would find nearly
 *  every business through its category. */
export function categoryKey(name: string | null | undefined): string {
  return fold((name ?? '').trim().replace(/\s+(במודיעין|in modiin)$/i, ''));
}

/** Whether a category's names answer every word. */
export function categoryScore(names: string[], words: string[]): number | null {
  if (!words.length) return null;
  const all = words.every((w) => forms(w).some((f) => names.some((n) => n.includes(f))));
  if (!all) return null;
  return names.some((n) => forms(words[0]).some((f) => n.startsWith(f))) ? 0 : 1;
}

/** [text] cut into the parts that matched the words and the parts that did
 *  not, to mark what was typed within a name. */
export function highlight(text: string, query: string): { text: string; hit: boolean }[] {
  // Each folded letter, and where it came from.
  let folded = '';
  const at: number[] = [];
  for (let i = 0; i < text.length; i++) {
    const f = foldChar(text[i]);
    for (let k = 0; k < f.length; k++) at.push(i);
    folded += f;
  }
  const marked = new Array<boolean>(text.length).fill(false);
  for (const w of queryWords(query)) {
    const found = folded.indexOf(w);
    if (found < 0) continue;
    for (let i = at[found]; i <= at[found + w.length - 1]; i++) marked[i] = true;
  }
  const out: { text: string; hit: boolean }[] = [];
  for (let i = 0; i < text.length; i++) {
    const last = out[out.length - 1];
    if (last && last.hit === marked[i]) last.text += text[i];
    else out.push({ text: text[i], hit: marked[i] });
  }
  return out;
}
