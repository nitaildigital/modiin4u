import { plain } from './seo';

/** A story's common questions, for its FAQPage data (the client, 10 Dec).
 *  The newsroom writes them under an h2 "שאלות נפוצות": each question an h3
 *  that ends in a question mark, its answer the paragraph (or list) right
 *  after it. Only that one block is the answer — the stories end the section
 *  with a note of their own ("הפרטים נכונים ל…", "שלחו לנו…"), which is not
 *  part of the last answer. The section ends at the next h2. Empty when the
 *  story has no such section. */
export function faqFromHtml(html: string | null | undefined): { question: string; answer: string }[] {
  const blocks = [...(html ?? '').matchAll(/<(h[1-6]|p|ul|ol)\b[^>]*>([\s\S]*?)<\/\1\s*>/gi)]
    .map((m) => ({ tag: m[1].toLowerCase(), text: text(m[2]) }));
  const out: { question: string; answer: string }[] = [];
  let inFaq = false;
  for (let i = 0; i < blocks.length; i++) {
    const b = blocks[i];
    if (b.tag === 'h1' || b.tag === 'h2') {
      // A story has one such section; a later h2 closes it.
      if (inFaq) break;
      inFaq = b.text.includes('שאלות נפוצות');
      continue;
    }
    if (!inFaq || b.tag !== 'h3' || !/[?؟]$/.test(b.text)) continue;
    const next = blocks[i + 1];
    if (next && (next.tag === 'p' || next.tag === 'ul' || next.tag === 'ol') && next.text) {
      out.push({ question: b.text, answer: next.text });
    }
  }
  return out;
}

/** The plain text of a piece of the story, its numbered entities read too. */
function text(s: string): string {
  // The tags go first, so an escaped "&lt;" in the text is not taken for one.
  return plain(s).replace(/&#(\d+);/g, (_, n: string) => String.fromCodePoint(Number(n)))
    .replace(/&#x([0-9a-f]+);/gi, (_, n: string) => String.fromCodePoint(parseInt(n, 16)))
    .replace(/&lt;/g, '<').replace(/&gt;/g, '>')
    // A tag gives way to a space, which left one before the comma after a
    // link ("אצל טובה , אקא").
    .replace(/\s+([,.;:!?])/g, '$1');
}

/** The schema.org FAQPage for those questions, or null when there are none. */
export function faqPage(items: { question: string; answer: string }[]) {
  if (!items.length) return null;
  return {
    '@context': 'https://schema.org',
    '@type': 'FAQPage',
    mainEntity: items.map((q) => ({
      '@type': 'Question',
      name: q.question,
      acceptedAnswer: { '@type': 'Answer', text: q.answer },
    })),
  };
}
