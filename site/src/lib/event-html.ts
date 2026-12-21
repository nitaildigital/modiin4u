// An event's description, written in the panel, may carry a little HTML:
// paragraphs, line breaks, bold and italic, lists and links (the client,
// 21 Dec). Anything else is dropped, so a pasted script or a style cannot
// reach a visitor.

const ALLOWED = new Set(['p', 'br', 'strong', 'em', 'ul', 'ol', 'li', 'a']);
/** Tags written another way, as they are kept. */
const RENAMED: Record<string, string> = { b: 'strong', i: 'em' };

const escapeText = (s: string) => s.replace(/&(?!#?\w+;)/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const escapeAttr = (s: string) => s.replace(/&(?!#?\w+;)/g, '&amp;').replace(/"/g, '&quot;').replace(/</g, '&lt;').replace(/>/g, '&gt;');

/** Whether the text is HTML the panel's editor wrote, as against plain text
 *  with line breaks, which the page prints as it always did. */
export const looksLikeHtml = (s: string | null | undefined) => /<\/?(p|br|strong|em|b|i|ul|ol|li|a)\b[^>]*>/i.test(s ?? '');

/** The address of a link, or null for one that is not a web page, an email
 *  or a phone number (javascript:, data: and the like). */
function safeHref(raw: string): string | null {
  // Browsers ignore whitespace and control characters inside a scheme.
  const url = raw.replace(/&amp;/g, '&').replace(/[\u0000-\u0020\u007f-\u009f]+/g, '');
  return /^(https?:\/\/|mailto:|tel:|\/(?!\/))/i.test(url) ? url : null;
}

/** [html] reduced to the tags above, balanced, with links opening in a new
 *  tab. */
export function safeHtml(html: string): string {
  const source = html.replace(/<!--[\s\S]*?-->/g, '').replace(/<(script|style|iframe|object|embed)\b[\s\S]*?<\/\1\s*>/gi, '');
  const open: string[] = [];
  let out = '';
  let at = 0;
  for (const m of source.matchAll(/<(\/?)([a-zA-Z][a-zA-Z0-9]*)\b([^>]*)>/g)) {
    out += escapeText(source.slice(at, m.index));
    at = m.index + m[0].length;
    const name = RENAMED[m[2].toLowerCase()] ?? m[2].toLowerCase();
    if (!ALLOWED.has(name)) continue;
    if (m[1]) {
      // A closing tag closes what it names, and what was left open inside.
      const i = open.lastIndexOf(name);
      if (i < 0) continue;
      while (open.length > i) out += `</${open.pop()}>`;
      continue;
    }
    // Editors leave <li> and <p> unclosed: a new one ends the one before.
    if ((name === 'li' || name === 'p') && open[open.length - 1] === name) out += `</${open.pop()}>`;
    if (name === 'br') { out += '<br>'; continue; }
    if (name === 'a') {
      const attr = /\bhref\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s>]+))/i.exec(m[3]);
      const href = attr ? safeHref(attr[1] ?? attr[2] ?? attr[3] ?? '') : null;
      if (!href) continue;
      out += `<a href="${escapeAttr(href)}" target="_blank" rel="noopener noreferrer">`;
    } else {
      out += `<${name}>`;
    }
    open.push(name);
  }
  out += escapeText(source.slice(at));
  while (open.length) out += `</${open.pop()}>`;
  return out;
}

/** [text] without the address [url], where an editor pasted it in (the
 *  ticket link, which the page has a button for): as bare text, or as a link
 *  to it; the blank space it leaves goes with it. Unchanged when [url] is
 *  null. */
export function withoutUrl(text: string | null, url: string | null): string | null {
  if (!text || !url) return text;
  const bare = url.replace(/\/+$/, '');
  const escaped = bare.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
  return text
    .replace(new RegExp(`<a\\b[^>]*href=["']${escaped}/?["'][^>]*>[\\s\\S]*?</a>`, 'gi'), '')
    // A line that was only a label for it ("לרכישת כרטיסים: <link>") goes
    // whole; a longer one keeps its words.
    .split('\n').map((line) => {
      const rest = line.replace(new RegExp(`${escaped}/?`, 'g'), '');
      return rest === line ? line : /^.{0,40}:\s*$/.test(rest) ? '' : rest;
    }).join('\n')
    .replace(/<p>\s*<\/p>/gi, '')
    .replace(/[ \t]+\n/g, '\n').replace(/\n{3,}/g, '\n\n').trim();
}
