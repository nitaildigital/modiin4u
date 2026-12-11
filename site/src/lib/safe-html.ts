/** A business category's description as its page shows it (the client,
 *  1 Dec). The panel stores it as HTML — an introduction, then the common
 *  questions as headings with their answers — and only these tags reach the
 *  page: paragraphs, h2 and h3, lists, links, bold, italics, line breaks and
 *  tables (the client, 10 Dec: a table of prices or halls in a description).
 *
 *  Nothing of the stored markup is passed through: each allowed tag is
 *  written anew, with no attribute but a link's address, text has its angle
 *  brackets escaped, and every tag left open is closed. What comes out holds
 *  only what this file wrote. */

const ALLOWED = new Set(['p', 'h2', 'h3', 'ul', 'ol', 'li', 'a', 'strong', 'em', 'br', 'table', 'thead', 'tbody', 'tr', 'th', 'td']);

/** A table is written inside a box of its own, which scrolls sideways when the
 *  table is wider than a phone (`.table-scroll` in globals.css), so the page
 *  itself never does. */
const OPEN_TAG: Record<string, string> = { table: '<div class="table-scroll"><table>' };
const END_TAG: Record<string, string> = { table: '</table></div>' };
const TABLE_PARTS = new Set(['thead', 'tbody', 'tr', 'th', 'td']);

/** Tags with an allowed equivalent. An h1 becomes an h2: the page's one H1 is
 *  the category's name. */
const SAME_AS: Record<string, string> = { b: 'strong', i: 'em', h1: 'h2', h4: 'h3', h5: 'h3', h6: 'h3' };

/** Dropped with everything inside them, not just their tags. */
const WITH_CONTENT = ['script', 'style', 'iframe', 'object', 'embed', 'noscript', 'template', 'textarea', 'select', 'svg', 'math', 'title'];

const BLOCKS = /<(p|h2|h3|ul|ol|div)[\s>]/;

/** A link's address, if it is one a reader may follow: on this site, a web
 *  page, an e-mail or a telephone number. Anything else — javascript:, data:,
 *  an address written to slip past this check — leaves the link without one. */
function safeHref(raw: string): string | null {
  const v = raw.replace(/&amp;/gi, '&').replace(/&quot;/gi, '"').replace(/&#0*39;|&apos;/gi, "'").trim();
  if (/^(https?:\/\/|mailto:|tel:)/i.test(v)) return v;
  if ((v.startsWith('/') && !v.startsWith('//')) || v.startsWith('#')) return v;
  return null;
}

const quoted = (s: string) => s.replace(/&/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const text = (s: string) => s.replace(/</g, '&lt;').replace(/>/g, '&gt;');

export function safeCategoryHtml(input: string | null | undefined): string {
  let s = (input ?? '').replace(/<!--[\s\S]*?(?:-->|$)/g, '');
  for (const tag of WITH_CONTENT) {
    s = s.replace(new RegExp(`<${tag}\\b[\\s\\S]*?(?:</${tag}\\s*>|$)`, 'gi'), '');
  }
  const out: string[] = [];
  const open: string[] = [];
  const end = (tag: string) => END_TAG[tag] ?? `</${tag}>`;
  const close = (tag: string) => {
    const at = open.lastIndexOf(tag);
    if (at < 0) return;
    while (open.length > at) out.push(end(open.pop()!));
  };
  // A cell, row or section a new one ends, as a browser ends it — but only
  // one inside the same row or table, never an enclosing table's.
  const closeWithin = (tags: string[], boundary: string) => {
    const at = Math.max(...tags.map((t) => open.lastIndexOf(t)));
    if (at >= 0 && at > open.lastIndexOf(boundary)) close(open[at]);
  };
  let last = 0;
  for (const m of s.matchAll(/<(\/?)([a-zA-Z][a-zA-Z0-9]*)\b([^>]*)>|<[!?/][^>]*>/g)) {
    out.push(text(s.slice(last, m.index)));
    last = m.index + m[0].length;
    if (!m[2]) continue;
    const tag = SAME_AS[m[2].toLowerCase()] ?? m[2].toLowerCase();
    if (!ALLOWED.has(tag)) continue;
    // A table's parts only inside a table; a stray cell is dropped, its text kept.
    if (TABLE_PARTS.has(tag) && !open.includes('table')) continue;
    if (m[1]) { close(tag); continue; }
    if (tag === 'br') { out.push('<br>'); continue; }
    // A link inside a link, or a list item outside its list's end tag: the
    // one still open closes first, as a browser would.
    if (tag === 'a' || tag === 'li' || tag === 'p') close(tag);
    if (tag === 'td' || tag === 'th') closeWithin(['td', 'th'], 'tr');
    if (tag === 'tr') closeWithin(['tr'], 'table');
    if (tag === 'thead' || tag === 'tbody') closeWithin(['thead', 'tbody'], 'table');
    if (tag === 'a') {
      const href = /\bhref\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'>]+))/i.exec(m[3]);
      const url = href ? safeHref(href[1] ?? href[2] ?? href[3] ?? '') : null;
      out.push(url ? `<a href="${quoted(url)}">` : '<a>');
    } else {
      out.push(OPEN_TAG[tag] ?? `<${tag}>`);
    }
    open.push(tag);
  }
  out.push(text(s.slice(last)));
  while (open.length) out.push(end(open.pop()!));
  const html = out.join('').replace(/<(p|h2|h3|li|strong|em)>\s*<\/\1>/g, '').trim();
  // Plain text, as some descriptions are, is one paragraph.
  return !html || BLOCKS.test(html) ? html : `<p>${html}</p>`;
}
