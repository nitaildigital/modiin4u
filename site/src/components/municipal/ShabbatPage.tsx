import Link from 'next/link';
import { getLang, tr, type Lang } from '@/lib/i18n';
import { breadcrumb, href, SITE_NAME } from '@/lib/seo';
import { SITE_URL } from '@/lib/config';
import { comingShabbatot, shabbatName, shabbatWeek, upcomingHolidays, weekdayDate, weekStart, type ShabbatRow, type ShabbatWeek } from '@/lib/data/shabbat';
import { latestTorahColumn, storyLink, type StoryLink } from '@/lib/data/shabbat-links';
import { faqPage } from '@/lib/faq';
import { JsonLd } from '@/components/JsonLd';
import { BackLink, PhoneBar } from './BackLink';
import { HebcalCredit, HolidayList, ShabbatWeekPanel } from './Shabbat';

/** The guide the page sends "what is open on Shabbat" to (the client, 13 Dec). */
const OPEN_ON_SHABBAT = 'open-on-shabbat-food-modiin';

/** The heading the client chose for the page (13 Dec), in place of
 *  WordPress's; the page's title is the same, with this week's times. */
export const SHABBAT_HEADING = { he: 'זמני שבת במודיעין: כניסת שבת וצאת שבת השבוע', en: "Shabbat Times in Modi'in: This Week's Candle Lighting and Havdalah" };

/** Minutes before sunset the candles are lit, and after it Shabbat ends —
 *  the page's Hebcal settings (lib/data/shabbat.ts, TIMES). */
const BEFORE = 20;
const AFTER = 30;

/** Shabbat & Holidays (web_shabbat_screen.dart; shabbat_screen.dart on the
 *  phone), at WordPress's /shabat-times-modiin/: the coming Shabbat and its
 *  times in a sentence and a card, the next eight weeks in a table, how the
 *  times are counted, the holidays of the next three months, the common
 *  questions, and the stories that go with it (the client, 13 Dec: the page
 *  had times and little else, and stayed on Google's second page). Every
 *  time is Hebcal's for Modi'in, never one of our own. */
export async function ShabbatPage({ path }: { path: string }) {
  const lang = await getLang();
  const t = tr(lang);
  const [week, holidays, coming, openGuide] = await Promise.all([
    shabbatWeek(), upcomingHolidays(), comingShabbatot(8), storyLink(OPEN_ON_SHABBAT),
  ]);
  const torah = coming ? await latestTorahColumn(coming.parashot) : null;
  const name = t('שבת וחגים', 'Shabbat & Holidays');
  const heading = SHABBAT_HEADING[lang];
  const thisWeek = coming?.rows.find((r) => week && r.end === week.saturday) ?? null;
  const faq = questions(week, thisWeek, openGuide, lang);
  const failed = (
    <div className="py-6">
      <p className="text-sm text-[#6D6D6D] desk:text-base">{t('לא ניתן היה לטעון את זמני השבת.', 'The Shabbat times could not be loaded.')}</p>
      <a href={href(path)} className="mt-4 inline-block rounded-full border border-line px-5 py-2 text-sm text-midblue">{t('נסו שוב', 'Try again')}</a>
    </div>
  );
  const h2 = 'mt-9 text-base font-semibold text-[#1F1F1F] desk:mt-12 desk:text-[22px]';
  const body = 'text-sm leading-[1.7] text-[#3D3D3D] desk:text-base';

  return (
    <div className="wrap">
      <JsonLd data={[
        {
          '@context': 'https://schema.org', '@type': 'WebPage', name: heading, url: SITE_URL + href(path), inLanguage: lang,
          // The times move on each week; the page with them.
          dateModified: weekStart(),
        },
        breadcrumb([[SITE_NAME, '/'], [t('שירותים עירוניים במודיעין', 'Municipal Services in Modiin'), '/municipal/'], [heading, path]]),
        ...(faq.length ? [faqPage(faq.map((q) => ({ question: q.question, answer: q.text })))!] : []),
      ]} />
      <div className="mx-auto max-w-[430px] pb-6 pt-2.5 desk:max-w-[720px] desk:pb-[100px] desk:pt-14">
        <PhoneBar back="/municipal/" lang={lang}><span className="text-sm font-semibold text-[#1F1F1F]" aria-hidden>{name}</span></PhoneBar>
        <BackLink href="/municipal/" label={t('חזרה', 'Back')} lang={lang} className="hidden desk:block" />
        <h1 className="mt-2 font-nunito text-xl font-semibold leading-snug text-[#1C1C1E] desk:mt-6 desk:text-[40px] desk:leading-[1.2]">{heading}</h1>
        {/* The answer first, in one sentence (the client, 13 Dec). */}
        {week?.candles && week.havdalah && (
          <p className="mt-3 text-base leading-[1.6] text-[#1F1F1F] desk:mt-4 desk:text-lg">
            {t('כניסת שבת במודיעין השבוע', "Shabbat in Modi'in this week")}
            {shabbatName(week, lang) ? ` (${shabbatName(week, lang)})` : ''}{': '}
            <b dir="ltr">{week.candles}</b>. {t('צאת שבת', 'Havdalah')}: <b dir="ltr">{week.havdalah}</b>.
          </p>
        )}
        <div className="mt-5 desk:mt-8">
          <div className="desk:hidden">{week ? <ShabbatWeekPanel week={week} lang={lang} /> : failed}</div>
          <div className="hidden desk:block">{week ? <ShabbatWeekPanel week={week} lang={lang} large /> : failed}</div>

          <h2 className={h2}>{t('זמני שבת ל-8 השבועות הקרובים', 'Shabbat times for the next 8 weeks')}</h2>
          <div className="mt-3">{coming?.rows.length ? <WeeksTable rows={coming.rows} lang={lang} /> : failed}</div>

          <h2 className={h2}>{t('איך מחושבים הזמנים?', 'How the times are calculated')}</h2>
          <p className={`mt-3 ${body}`}>
            {t(`זמן הדלקת הנרות בעמוד מחושב ${BEFORE} דקות לפני השקיעה במודיעין, וצאת השבת ${AFTER} דקות אחרי השקיעה, לפי מיקום העיר וגובהה (Hebcal). יש משפחות שמדליקות מוקדם יותר, 30 או 40 דקות לפני השקיעה, לפי המנהג שלהן — לכן בטבלה מופיעה גם שעת השקיעה, וכל אחד יכול לחשב ממנה לפי המנהג שלו.`,
              `Candle lighting on this page is ${BEFORE} minutes before sunset in Modi'in, and Havdalah ${AFTER} minutes after it, for the city's location and elevation (Hebcal). Some families light earlier, 30 or 40 minutes before sunset, by their custom — so the table shows the sunset too, to count from.`)}
          </p>

          <h2 className={h2}>{t('חגים ומועדים קרובים', 'Upcoming holidays')}</h2>
          <div className="mt-2 desk:mt-3">
            {holidays == null ? failed : (
              <>
                <div className="desk:hidden"><HolidayList days={holidays} lang={lang} /></div>
                <div className="hidden desk:block"><HolidayList days={holidays} lang={lang} large /></div>
              </>
            )}
          </div>

          {faq.length > 0 && (
            <>
              <h2 className={h2}>{t('שאלות נפוצות', 'Common questions')}</h2>
              <div className="mt-1">
                {faq.map((q) => (
                  <div key={q.question} className="border-b border-line py-4 last:border-b-0">
                    <h3 className="text-[15px] font-semibold text-[#1F1F1F] desk:text-lg">{q.question}</h3>
                    <p className={`mt-1.5 ${body}`}>{q.answer}</p>
                  </div>
                ))}
              </div>
            </>
          )}

          {(torah || openGuide) && (
            <>
              <h2 className={h2}>{t('עוד לשבת', 'More for Shabbat')}</h2>
              <ul className="mt-3 flex flex-col gap-2.5">
                {torah && <li className={body}>{t('פרשת השבוע: ', "This week's Torah column: ")}<Link className="text-midblue underline" href={href(`/news/${torah.slug}/`)}>{torah.title}</Link></li>}
                {openGuide && <li className={body}>{t('מה פתוח בשבת: ', 'Open on Shabbat: ')}<Link className="text-midblue underline" href={href(`/news/${openGuide.slug}/`)}>{openGuide.title}</Link></li>}
                <li className={body}>{t('מה קורה בעיר: ', "What's on: ")}<Link className="text-midblue underline" href={href('/events/')}>{t('אירועים במודיעין', "Events in Modi'in")}</Link></li>
              </ul>
            </>
          )}

          <div className="mt-8 desk:mt-10">
            <span className="desk:hidden"><HebcalCredit lang={lang} /></span>
            <span className="hidden desk:inline"><HebcalCredit lang={lang} size={14} /></span>
          </div>
        </div>
      </div>
    </div>
  );
}

/** The next weeks, one row a Shabbat or festival. A festival's row says so
 *  and gives its days, from its eve to its end. */
function WeeksTable({ rows, lang }: { rows: ShabbatRow[]; lang: Lang }) {
  const t = tr(lang);
  // Narrow enough for a phone's width, Havdalah included: a Shabbat's row
  // gives its Friday only (Saturday is the next day); a festival's gives
  // both ends.
  const th = 'whitespace-nowrap border-b border-line px-1.5 py-2.5 text-start text-xs font-semibold text-[#6D6D6D] desk:px-3 desk:text-sm';
  const td = 'whitespace-nowrap border-b border-line px-1.5 py-2.5 text-[13px] text-[#1F1F1F] desk:px-3 desk:text-[15px]';
  return (
    <div className="overflow-x-auto">
      <table className="w-full border-collapse">
        <thead>
          <tr>
            <th className={th}>{t('תאריך', 'Date')}</th>
            <th className={th}>{t('פרשה', 'Parasha')}</th>
            <th className={th}>{t('הדלקת נרות', 'Candles')}</th>
            <th className={th}>{t('שקיעה', 'Sunset')}</th>
            <th className={th}>{t('צאת שבת', 'Ends')}</th>
          </tr>
        </thead>
        <tbody>
          {rows.map((r) => (
            <tr key={r.start} className={r.holiday ? 'bg-[#FEF8EF]' : ''}>
              <td className={td}>
                {weekdayDate(r.start, lang)}{r.holiday && r.end !== r.start ? ` – ${weekdayDate(r.end, lang)}` : ''}
              </td>
              <td className={`${td} whitespace-normal`}>
                {/* "פרשת" once, in the heading, not on every row. */}
                {r.names.map((n) => n[lang].replace(/^(פרשת|Parashat) /, '')).join(' · ') || (r.holiday ? t('חג', 'Holiday') : t('שבת', 'Shabbat'))}
                {r.holiday && <span className="ms-1.5 rounded bg-[#D68200]/10 px-1.5 py-0.5 text-[11px] font-medium text-[#D68200]">{t('חג', 'Holiday')}</span>}
              </td>
              <td className={`${td} font-semibold`}><span dir="ltr">{r.candles}</span></td>
              <td className={`${td} text-[#6D6D6D]`}><span dir="ltr">{r.sunset ?? '—'}</span></td>
              <td className={`${td} font-semibold`}><span dir="ltr">{r.havdalah}</span></td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

type Question = { question: string; answer: React.ReactNode; text: string };

/** The client's four questions (13 Dec), answered from this week's times and
 *  the page's settings; the last points to the guide, by its own title. A
 *  question is left out when what answers it could not be read. */
function questions(week: ShabbatWeek | null, row: ShabbatRow | null, guide: StoryLink | null, lang: Lang): Question[] {
  const t = tr(lang);
  const out: Question[] = [];
  const name = week ? shabbatName(week, lang) : null;
  const of = name ? ` (${name})` : '';
  if (week?.candles) {
    const sunset = row?.sunset ? t(`, השקיעה בשעה ${row.sunset}`, `; sunset is at ${row.sunset}`) : '';
    const text = t(
      `השבת${of} נכנסת במודיעין ביום שישי, ${weekdayDate(week.friday, lang).split(' ')[1]}, עם הדלקת הנרות בשעה ${week.candles} — ${BEFORE} דקות לפני השקיעה${sunset}.`,
      `This Shabbat${of} begins in Modi'in on Friday, ${weekdayDate(week.friday, lang).split(' ')[1]}, with candle lighting at ${week.candles} — ${BEFORE} minutes before sunset${sunset}.`);
    out.push({ question: t('מתי נכנסת שבת במודיעין?', "When does Shabbat begin in Modi'in?"), answer: text, text });
  }
  if (week?.havdalah) {
    const text = t(
      `צאת השבת${of} במודיעין: במוצאי שבת, ${weekdayDate(week.saturday, lang).split(' ')[1]}, בשעה ${week.havdalah} — ${AFTER} דקות אחרי השקיעה.`,
      `Shabbat${of} ends in Modi'in on Saturday, ${weekdayDate(week.saturday, lang).split(' ')[1]}, at ${week.havdalah} — ${AFTER} minutes after sunset.`);
    out.push({ question: t('מתי יוצאת שבת?', 'When does Shabbat end?'), answer: text, text });
  }
  {
    const text = t(
      `הזמנים בעמוד הזה מחושבים ${BEFORE} דקות לפני השקיעה במודיעין. יש משפחות שמדליקות מוקדם יותר, 30 או 40 דקות לפני השקיעה, לפי המנהג שלהן.`,
      `The times on this page are ${BEFORE} minutes before sunset in Modi'in. Some families light earlier, 30 or 40 minutes before sunset, by their custom.`);
    out.push({ question: t('כמה דקות לפני השקיעה מדליקים נרות?', 'How many minutes before sunset are the candles lit?'), answer: text, text });
  }
  if (guide) {
    const text = t(`ריכזנו את המקומות הפתוחים בשבת במודיעין במדריך "${guide.title}".`, `The places open on Shabbat in Modi'in are in our guide "${guide.title}".`);
    out.push({
      question: t('מה פתוח בשבת במודיעין?', "What's open on Shabbat in Modi'in?"),
      answer: <>{t('ריכזנו את המקומות הפתוחים בשבת במודיעין במדריך ', "The places open on Shabbat in Modi'in are in our guide ")}<Link className="text-midblue underline" href={href(`/news/${guide.slug}/`)}>{guide.title}</Link>.</>,
      text,
    });
  }
  return out;
}
