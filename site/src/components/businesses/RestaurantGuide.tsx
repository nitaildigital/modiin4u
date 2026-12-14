import Link from 'next/link';
import { tr, type Lang } from '@/lib/i18n';
import { href } from '@/lib/seo';
import { categoryPath } from '@/lib/routes';
import { bizName, catName, kosherLabel, type BizCategory, type BizRow } from '@/lib/data/businesses';

// The restaurants page's words around its lists (the client, 13 Dec): the
// opening words with the count, quick links to the categories people look
// for, a table of the cuisines, and the common questions — each answered
// from the data (who is filed where, who marked kosher or open on Shabbat,
// the Friday hours the businesses published), never written by us.

const catHref = (slug: string) => href(categoryPath(slug));

/** The quick links: each an existing category, or the restaurants list
 *  narrowed the way it already can be (`?delivery=1`). A category the panel
 *  has switched off is left out. Kosher mehadrin has no category (and two
 *  restaurants marked so), so it has no link. */
const QUICK: { slug: string; he: string; en: string; query?: string }[] = [
  { slug: 'kosher-rest-modiin', he: 'כשר', en: 'Kosher' },
  { slug: 'dairy-kosher-rest', he: 'חלבי', en: 'Dairy' },
  { slug: 'meat', he: 'בשרי', en: 'Meat' },
  { slug: 'restaurants', he: 'משלוחים', en: 'Delivery', query: '?delivery=1' },
  { slug: 'open-on-saturday', he: 'פתוח בשבת', en: 'Open on Shabbat' },
  { slug: 'yishpro-restaurants-modiin', he: 'ישפרו', en: 'Yishpro' },
  { slug: 'city-center-restaurants-modiin', he: 'מע״ר', en: 'City centre' },
];

export type GuideData = {
  count: number;
  intro: string;
  cats: Map<string, BizCategory>;
  /** The cuisines under מסעדות with how many places each holds. */
  cuisines: { c: BizCategory; n: number }[];
  /** Restaurants (in מסעדות or a sub-category), best rated first. */
  restaurants: BizRow[];
  /** Who is in each category, by the category's slug. */
  inCategory: (slug: string) => Set<string>;
  openGuide: { slug: string; title: string } | null;
};

/** The opening words — the panel's, "{count}" made the number — and the
 *  quick links. */
export function RestaurantIntro({ g, lang }: { g: GuideData; lang: Lang }) {
  const t = tr(lang);
  const intro = lang === 'he' && g.intro ? g.intro.replaceAll('{count}', String(g.count)) : null;
  const quick = QUICK.filter((q) => g.cats.has(q.slug));
  if (!intro && !quick.length) return null;
  return (
    <section className="mx-auto mt-5 max-w-[430px] px-4 desk:mt-10 desk:max-w-[848px] desk:px-0 desk:text-center">
      {intro && <p className="text-sm leading-[1.7] text-[#3D3D3D] desk:text-lg">{intro}</p>}
      {quick.length > 0 && (
        <nav aria-label={t('סינון מהיר', 'Quick filters')} className="mt-4 flex flex-wrap gap-2 desk:justify-center">
          {quick.map((q) => (
            <Link key={q.he} prefetch={false} href={catHref(q.slug) + (q.query ?? '')}
              className="rounded-full border border-midblue/30 bg-white px-3.5 py-1.5 text-sm text-midblue hover:border-midblue">
              {t(q.he, q.en)}
            </Link>
          ))}
        </nav>
      )}
    </section>
  );
}

type Question = { question: string; text: string; answer: React.ReactNode };

/** The cuisine table and the common questions, after the lists. */
export function RestaurantFacts({ g, lang }: { g: GuideData; lang: Lang }) {
  const t = tr(lang);
  const faq = questions(g, lang);
  const h2 = 'font-nunito text-xl font-semibold text-midblue desk:text-[28px] desk:leading-[34px]';
  return (
    <div className="mx-auto max-w-[430px] desk:max-w-none">
      {g.cuisines.length > 0 && (
        <section className="mt-12 desk:mt-[72px]">
          <h2 className={h2}>{t('מסעדות במודיעין לפי סוג מטבח', 'Restaurants in Modiin by cuisine')}</h2>
          <div className="mt-4 overflow-x-auto desk:mt-6 desk:max-w-[720px]">
            <table className="w-full border-collapse text-sm desk:text-base">
              <thead>
                <tr className="text-start text-[#6D6D6D]">
                  <th className="border-b border-line py-2.5 pe-4 text-start font-semibold">{t('מטבח', 'Cuisine')}</th>
                  <th className="border-b border-line py-2.5 text-start font-semibold">{t('מספר מקומות', 'Places')}</th>
                </tr>
              </thead>
              <tbody>
                {g.cuisines.map(({ c, n }) => (
                  <tr key={c.id}>
                    <td className="border-b border-line py-2.5 pe-4">
                      <Link prefetch={false} href={catHref(c.slug)} className="text-midblue underline-offset-2 hover:underline">{catName(c, lang)}</Link>
                    </td>
                    <td className="border-b border-line py-2.5 text-[#1F1F1F]">{n}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </section>
      )}
      {faq.length > 0 && (
        <section className="mt-12 desk:mt-[72px] desk:max-w-[896px]">
          <h2 className={h2}>{t('שאלות נפוצות על מסעדות במודיעין', 'Common questions about restaurants in Modiin')}</h2>
          <div className="mt-2 desk:mt-4">
            {faq.map((q) => (
              <div key={q.question} className="border-b border-line py-4 last:border-b-0">
                <h3 className="text-base font-semibold text-[#1F1F1F] desk:text-lg">{q.question}</h3>
                <p className="mt-1.5 text-sm leading-[1.7] text-[#3D3D3D] desk:text-base">{q.answer}</p>
              </div>
            ))}
          </div>
        </section>
      )}
    </div>
  );
}

/** The questions as FAQPage data: the same questions and answers, as text. */
export function restaurantQuestions(g: GuideData, lang: Lang): { question: string; answer: string }[] {
  return questions(g, lang).map((q) => ({ question: q.question, answer: q.text }));
}

/** Up to four names, best rated first, each linking to its page. */
function names(rows: BizRow[], lang: Lang): { text: string; node: React.ReactNode } {
  const pick = rows.slice(0, 4);
  const sep = (i: number) => (i === 0 ? '' : i === pick.length - 1 ? (lang === 'he' ? ' ו' : ' and ') : ', ');
  return {
    text: pick.map((b, i) => sep(i) + bizName(b, lang)).join(''),
    node: pick.map((b, i) => (
      <span key={b.id}>{sep(i)}<Link prefetch={false} href={href(`/business/${b.slug}/`)} className="text-midblue underline">{bizName(b, lang)}</Link></span>
    )),
  };
}

/** Friday's closing time as the business published it, when it reads as one
 *  day's hours ("יום שישי12:00–23:00"); true when that is at 20:00 or later,
 *  or past midnight. Anything else is not read. */
function openFridayEvening(b: BizRow): boolean {
  const line = (b.hours_text ?? '').split('\n').map((l) => l.replace(/[‎‏ ]/g, ' ').trim())
    .find((l) => /^יום שישי/.test(l));
  const m = line && /^יום שישי:?\s*(\d{1,2}):(\d{2})\s*[–-]\s*(\d{1,2}):(\d{2})$/.exec(line);
  if (!m) return false;
  const open = +m[1] * 60 + +m[2];
  const close = +m[3] * 60 + +m[4];
  return close >= 20 * 60 || close <= open;
}

function questions(g: GuideData, lang: Lang): Question[] {
  const t = tr(lang);
  const out: Question[] = [];
  const link = (slug: string, label: string) => (
    <Link prefetch={false} href={catHref(slug)} className="text-midblue underline">{label}</Link>
  );
  // A category's restaurants, best rated first; and a question about them
  // when there are some.
  const ask = (slug: string, question: [string, string], lead: (n: number) => [string, string], rows?: BizRow[]) => {
    const c = g.cats.get(slug);
    const list = rows ?? (c ? g.restaurants.filter((b) => g.inCategory(slug).has(b.id)) : []);
    if (!list.length) return;
    const n = names(list, lang);
    const [he, en] = lead(list.length);
    const all = c ? catName(c, lang) : null;
    out.push({
      question: t(...question),
      text: `${t(he, en)} ${n.text}.${all ? t(` הרשימה המלאה: ${all}.`, ` The full list: ${all}.`) : ''}`,
      answer: <>{t(he, en)} {n.node}.{c && all ? <> {t('הרשימה המלאה: ', 'The full list: ')}{link(slug, all)}.</> : null}</>,
    });
  };
  ask('kosher-rest-modiin', ['אילו מסעדות כשרות יש במודיעין?', 'Which kosher restaurants are there in Modiin?'],
    (n) => [`באתר ${n} מסעדות כשרות במודיעין, בהן`, `The site lists ${n} kosher restaurants in Modiin, among them`],
    g.restaurants.filter((b) => g.inCategory('kosher-rest-modiin').has(b.id) || !!kosherLabel(b.kosher_level)));
  {
    const open = g.restaurants.filter((b) => b.open_on_shabbat || g.inCategory('open-on-saturday').has(b.id));
    if (open.length) {
      const n = names(open, lang);
      const c = g.cats.get('open-on-saturday');
      out.push({
        question: t('אילו מסעדות פתוחות בשבת במודיעין?', 'Which restaurants are open on Shabbat in Modiin?'),
        text: t(`באתר ${open.length} מסעדות שפתוחות בשבת, בהן ${n.text}.`, `The site lists ${open.length} restaurants open on Shabbat, among them ${n.text}.`)
          + (g.openGuide ? t(` ריכזנו אותן במדריך "${g.openGuide.title}".`, ` They are in our guide "${g.openGuide.title}".`) : ''),
        answer: <>
          {t(`באתר ${open.length} מסעדות שפתוחות בשבת, בהן `, `The site lists ${open.length} restaurants open on Shabbat, among them `)}{n.node}.
          {g.openGuide && <> {t('ריכזנו אותן במדריך ', 'They are in our guide ')}<Link prefetch={false} href={href(`/news/${g.openGuide.slug}/`)} className="text-midblue underline">{g.openGuide.title}</Link>.</>}
          {!g.openGuide && c && <> {t('הרשימה המלאה: ', 'The full list: ')}{link('open-on-saturday', catName(c, lang))}.</>}
        </>,
      });
    }
  }
  {
    const late = g.restaurants.filter(openFridayEvening);
    if (late.length) {
      const n = names(late, lang);
      const lead = t(`לפי שעות הפתיחה שהעסקים פרסמו, ${late.length} מסעדות פתוחות ביום שישי עד 20:00 ואחריה, בהן`,
        `By the hours the businesses published, ${late.length} restaurants stay open on Friday until 20:00 or later, among them`);
      const check = t(' כדאי לוודא מול המקום לפני שמגיעים.', ' Check with the place before you go.');
      out.push({
        question: t('אילו מסעדות פתוחות בשישי בערב במודיעין?', 'Which restaurants are open on Friday evening in Modiin?'),
        text: `${lead} ${n.text}.${check}`,
        answer: <>{lead} {n.node}.{check}</>,
      });
    }
  }
  ask('dairy-kosher-rest', ['אילו מסעדות חלביות יש במודיעין?', 'Which dairy restaurants are there in Modiin?'],
    (n) => [`באתר ${n} מסעדות חלביות במודיעין, בהן`, `The site lists ${n} dairy restaurants in Modiin, among them`]);
  ask('yishpro-restaurants-modiin', ['אילו מסעדות יש בישפרו סנטר?', 'Which restaurants are there in Yishpro Center?'],
    (n) => [`בישפרו סנטר ${n} מסעדות ובתי קפה, בהם`, `Yishpro Center has ${n} restaurants and cafés, among them`],
    undefined);
  return out;
}
