import type { Metadata } from 'next';
import Link from 'next/link';
import { Briefcase } from 'iconsax-react';
import { getLang, tr } from '@/lib/i18n';
import { pageMetadata, breadcrumb, href, SITE_NAME } from '@/lib/seo';
import { SITE_URL } from '@/lib/config';
import { JOB_TYPES, jobCard, jobPath, openJobs } from '@/lib/data/jobs';
import { sitePage, contentLang } from '@/lib/data/site-pages';
import { faqFromText, faqPage } from '@/lib/faq';
import { JsonLd } from '@/components/JsonLd';
import { PhoneBar } from '@/components/municipal/BackLink';
import { JobsBrowser } from '@/components/jobs/JobsBrowser';

const PATH = '/jobs/';
/** The group the client keeps for jobs (21 Dec). */
const WHATSAPP_GROUP = 'https://chat.whatsapp.com/Jfs0yvyM1q49QwbehPMPrs';
/** Business owners who want to post a job write to the team from the contact page. */
const POST_A_JOB = '/יצירת-קשר/';

// The title, heading and description the client set (21 Dec), written here
// as the events page's are.
const TITLE_HE = 'דרושים במודיעין: משרות פתוחות השבוע | מודיעין בשבילך';
const H1_HE = 'דרושים במודיעין – משרות פתוחות בעסקים בעיר';
const H1_EN = 'Jobs in Modiin – open positions at the city\'s businesses';
const DESCRIPTION_HE = 'משרות פתוחות במודיעין מכבים רעות – מסעדות, חנויות, משרדים ועבודות לנוער ולסטודנטים. פנייה ישירה לעסק, מתעדכן כל יום.';

export async function generateMetadata(): Promise<Metadata> {
  const first = (await openJobs()).find((j) => j.image_url || j.images?.[0] || j.businesses?.cover_url);
  return pageMetadata({
    path: PATH, title: TITLE_HE, description: DESCRIPTION_HE,
    image: first?.image_url || first?.images?.[0] || first?.businesses?.cover_url || SITE_URL + '/images/hero_modiin.jpg',
  });
}

/** /jobs/ — the open jobs, each to its page. Call and WhatsApp work from the
 *  card; the application form is the app's. */
export default async function JobsPage() {
  const lang = await getLang();
  const t = tr(lang);
  const jobs = await openJobs();
  const cards = jobs.map((j) => jobCard(j, lang));
  // The intro and the questions the client writes in the panel, the same
  // way as the events page's (information page "jobs").
  const written = await sitePage('jobs');
  const body = written && contentLang(written, lang);
  const text = body ? faqFromText(body === 'he' ? written.body_he : written.body_en) : null;
  const faq = text?.items ?? [];
  const heading = t(H1_HE, H1_EN);
  const buttons = (
    <div className="mt-5 flex flex-col gap-3 sm:flex-row">
      <a href={WHATSAPP_GROUP} target="_blank" rel="noopener"
        className="flex h-12 items-center justify-center rounded-full bg-[#25D366] px-6 text-base font-semibold text-white">{t('קבוצת דרושים בוואטסאפ', 'Jobs WhatsApp group')}</a>
      <Link href={encodeURI(POST_A_JOB)} className="flex h-12 items-center justify-center rounded-full border border-midblue px-6 text-base font-semibold text-midblue">
        {t('פרסמו משרה לעסק שלכם', 'Post a job for your business')}
      </Link>
    </div>
  );

  return (
    <div className="wrap pb-[calc(var(--tabbar)+48px)] pt-2 desk:pb-[100px] desk:pt-12">
      <JsonLd data={[
        breadcrumb([[SITE_NAME, '/'], [t('דרושים', 'Jobs'), PATH]]),
        {
          '@context': 'https://schema.org', '@type': 'ItemList', name: H1_HE, url: SITE_URL + href(PATH),
          itemListElement: jobs.map((j, i) => ({ '@type': 'ListItem', position: i + 1, url: SITE_URL + href(jobPath(j)), name: j.title })),
        },
        faqPage(faq),
      ].filter(Boolean) as object[]} />
      <PhoneBar back="/" lang={lang}><span className="font-rubik text-lg font-bold text-navy" aria-hidden>{t('דרושים', 'Jobs')}</span></PhoneBar>
      <div className="mx-auto min-w-0 max-w-[1200px]">
        <h1 className="font-nunito text-2xl font-semibold leading-tight text-midblue desk:text-4xl desk:leading-[1.2]">{heading}</h1>
        <p className="mt-2 text-sm leading-[1.5] text-gray-text desk:text-base">
          {t('פונים ישירות לעסק בשיחה או בוואטסאפ. משרות חדשות מתווספות כל יום.', 'Contact the business directly by call or WhatsApp. New jobs are added every day.')}
        </p>
        {jobs.length > 0 && <p className="mt-2 text-sm font-semibold text-navy">{t(`${jobs.length} משרות פתוחות כעת`, `${jobs.length} open jobs right now`)}</p>}
        {buttons}
        {text?.before && (
          <div className="mt-6 max-w-[900px] space-y-3 text-sm leading-[1.6] text-[#3D3D3D] desk:text-base">
            {text.before.split(/\n\s*\n/).map((p, i) => <p key={i} className="whitespace-pre-line">{p.trim()}</p>)}
          </div>
        )}
        {jobs.length === 0 ? (
          <div className="mt-8 flex flex-col items-center rounded-2xl border border-line bg-midblue/[0.03] px-6 py-12 text-center">
            <Briefcase aria-hidden size={44} color="#123A724D" />
            <p className="mt-4 text-base font-medium text-[#1C1C1E]">{t('אין כרגע משרות פתוחות', 'No open jobs right now')}</p>
            <p className="mt-2 max-w-[420px] text-sm text-gray-text">{t('משרות חדשות מופיעות כאן. אפשר להצטרף לקבוצת הדרושים כדי לקבל אותן ישר לטלפון.', 'New jobs appear here. Join the jobs group to get them on your phone.')}</p>
            <div className="mt-2 w-full max-w-[420px]">{buttons}</div>
          </div>
        ) : (
          <div className="mt-8">
            <JobsBrowser jobs={cards} lang={lang}
              types={JOB_TYPES.map((x) => ({ key: x.key, label: lang === 'he' ? x.he : x.en }))}
              words={{
                search: t('חיפוש משרה, עסק או מקום', 'Search a job, business or place'), type: t('סוג משרה', 'Job type'), allTypes: t('כל סוגי המשרות', 'All job types'),
                hood: t('שכונה', 'Neighbourhood'), allHoods: t('כל השכונות', 'All neighbourhoods'),
                shifts: t('משמרות', 'Shifts'), youth: t('נוער', 'Youth'), students: t('סטודנטים', 'Students'), noExp: t('ללא ניסיון', 'No experience'),
                none: t('לא נמצאו משרות לפי הסינון. נסו לשנות או לנקות אותו.', 'No jobs match. Change or clear the filters.'), clear: t('ניקוי', 'Clear'),
                jobs: t('משרות', 'jobs'), isNew: t('חדש', 'New'), call: t('התקשרו', 'Call'),
              }} />
          </div>
        )}
        {faq.length > 0 && (
          <section className="mt-12 max-w-[896px]">
            <h2 className="font-nunito text-xl font-semibold text-midblue desk:text-2xl">{text!.title}</h2>
            <div className="mt-4 divide-y divide-line border-y border-line">
              {faq.map((q, i) => (
                <details key={i} className="group">
                  <summary className="flex cursor-pointer list-none items-center justify-between gap-4 py-3.5 [&::-webkit-details-marker]:hidden">
                    <h3 className="text-sm font-semibold text-[#1F1F1F] desk:text-lg">{q.question}</h3>
                    <span aria-hidden className="shrink-0 text-midblue transition-transform group-open:rotate-180">⌄</span>
                  </summary>
                  <p className="whitespace-pre-line pb-4 text-sm leading-[1.6] text-[#3D3D3D] desk:text-base">{q.answer}</p>
                </details>
              ))}
            </div>
          </section>
        )}
      </div>
    </div>
  );
}
