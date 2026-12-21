import type { Metadata } from 'next';
import Link from 'next/link';
import { notFound, permanentRedirect } from 'next/navigation';
import { Briefcase, Calendar1, Call, Clock, Location, MoneySend, Sms, Teacher, Timer1 } from 'iconsax-react';
import { getLang, tr } from '@/lib/i18n';
import { slugParam } from '@/lib/params';
import { pageMetadata, plain, breadcrumb, href, SITE_NAME } from '@/lib/seo';
import { SITE_URL } from '@/lib/config';
import { telNumber, waNumber } from '@/lib/contact';
import {
  jobByKey, jobBusiness, jobCard, jobEnded, jobExperience, jobFlags, jobPath, jobPlace, jobSalary, jobSchedule, jobType,
  moreJobs, openJobs, type Job,
} from '@/lib/data/jobs';
import { storeLinks } from '@/lib/data/steps';
import { ownPhoto } from '@/lib/photos';
import { JsonLd } from '@/components/JsonLd';
import { BackLink, PhoneBar } from '@/components/municipal/BackLink';
import { AppStores } from '@/components/jobs/AppStores';
import { ApplyLinks, type ApplyWay } from '@/components/jobs/ApplyLinks';
import { JobCard } from '@/components/jobs/JobsBrowser';

type Props = { params: Promise<{ id: string }> };

const WHATSAPP_GROUP = 'https://chat.whatsapp.com/Jfs0yvyM1q49QwbehPMPrs';

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const key = slugParam((await params).id);
  const j = await jobByKey(key);
  if (!j) {
    const ended = await jobEnded(key);
    // A job that has ended stays out of the search results.
    return ended ? pageMetadata({ path: `/jobs/${key}/`, title: `${ended.title} | דרושים במודיעין`, noindex: true }) : {};
  }
  return pageMetadata({
    path: jobPath(j),
    title: `${j.title} | דרושים במודיעין`,
    description: plain(j.description || j.responsibilities || j.requirements, 160) || undefined,
    image: j.image_url || j.images?.[0] || j.businesses?.cover_url || j.businesses?.logo_url,
  });
}

// Google's employment types, for what the form's kinds mean.
const EMPLOYMENT: Record<string, string> = { full_time: 'FULL_TIME', part_time: 'PART_TIME', temporary: 'TEMPORARY', freelance: 'CONTRACTOR', internship: 'INTERN', shifts: 'OTHER' };
const UNIT: Record<string, string> = { hour: 'HOUR', month: 'MONTH', year: 'YEAR' };

const escapeHtml = (s: string) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
/** A section of the job's text as HTML, a paragraph to each block. */
const paragraphs = (s: string) => plain(s).split(/\n\s*\n|\n/).map((p) => p.trim()).filter(Boolean).map((p) => `<p>${escapeHtml(p)}</p>`).join('');

/** The street and number of an address kept whole ("הרכב 13, מודיעין"): what
 *  stands before the first comma; the city is the locality's. */
const streetOf = (a: string | null | undefined) => (a ?? '').split(',')[0].trim() || undefined;

/** The job for Google's job listings (JobPosting): only what the business
 *  entered — no pay, no closing date, where it gave none. */
function jobPosting(j: Job, url: string) {
  const html = [
    j.description?.trim() && paragraphs(j.description),
    j.responsibilities?.trim() && `<h3>תחומי אחריות</h3>${paragraphs(j.responsibilities)}`,
    j.requirements?.trim() && `<h3>דרישות</h3>${paragraphs(j.requirements)}`,
  ].filter(Boolean).join('') || `<p>${escapeHtml(j.title)}</p>`;
  const pay = j.salary_min ?? j.salary_max;
  const image = j.image_url || j.images?.[0] || j.businesses?.logo_url;
  const street = streetOf(j.location || j.businesses?.address);
  return {
    '@context': 'https://schema.org', '@type': 'JobPosting', title: j.title, url,
    identifier: { '@type': 'PropertyValue', name: SITE_NAME, value: j.id },
    description: html,
    datePosted: (j.published_at || j.created_at || '').slice(0, 10) || undefined,
    ...(j.expires_at ? { validThrough: j.expires_at } : {}),
    ...(j.job_type && EMPLOYMENT[j.job_type] ? { employmentType: EMPLOYMENT[j.job_type] } : {}),
    // Applying is by a call or a message; the site has no form of its own.
    directApply: false,
    ...(image ? { image } : {}),
    ...(j.businesses ? {
      hiringOrganization: {
        '@type': 'Organization', name: j.businesses.name,
        sameAs: SITE_URL + href(`/business/${j.businesses.slug || j.businesses.id}/`),
        ...(j.businesses.logo_url ? { logo: j.businesses.logo_url } : {}),
      },
    } : {}),
    jobLocation: {
      '@type': 'Place',
      address: {
        '@type': 'PostalAddress', ...(street ? { streetAddress: street } : {}),
        addressLocality: 'מודיעין מכבים רעות', addressRegion: 'מחוז המרכז', addressCountry: 'IL',
      },
    },
    ...(pay != null && j.salary_period && UNIT[j.salary_period] ? {
      baseSalary: {
        '@type': 'MonetaryAmount', currency: 'ILS',
        value: {
          '@type': 'QuantitativeValue', unitText: UNIT[j.salary_period],
          ...(j.salary_min != null && j.salary_max != null ? { minValue: j.salary_min, maxValue: j.salary_max } : { value: pay }),
        },
      },
    } : {}),
  };
}

const shortDate = (iso: string, lang: 'he' | 'en') => new Date(iso).toLocaleDateString(lang === 'he' ? 'he-IL' : 'en-GB', { timeZone: 'Asia/Jerusalem', day: 'numeric', month: 'long', year: 'numeric' });

/** /jobs/<slug>/ — one job. A call, WhatsApp and e-mail work from here; the
 *  form (with a CV) is the app's. A job that has ended still opens and says
 *  so, out of the search results. */
export default async function JobPage({ params }: Props) {
  const key = slugParam((await params).id);
  const [lang, j] = await Promise.all([getLang(), jobByKey(key)]);
  const t = tr(lang);
  if (!j) {
    const ended = await jobEnded(key);
    if (!ended) notFound();
    const others = (await openJobs()).slice(0, 6).map((x) => jobCard(x, lang));
    return (
      <div className="wrap pb-[calc(var(--tabbar)+48px)] pt-2 desk:pb-[100px] desk:pt-12">
        <PhoneBar back="/jobs/" lang={lang}><span className="font-rubik text-lg font-bold text-navy" aria-hidden>{t('משרה', 'Job')}</span></PhoneBar>
        <div className="mx-auto max-w-[1200px]">
          <h1 dir="auto" className="font-nunito text-2xl font-semibold text-navy desk:text-4xl">{ended.title}</h1>
          <p role="status" className="mt-4 rounded-2xl bg-[#FDECEC] px-5 py-4 text-base font-semibold text-[#CB3E3C]">{t('המשרה אינה פעילה', 'This job is no longer open')}</p>
          <div className="mt-6 flex flex-col gap-3 sm:flex-row">
            <Link href="/jobs/" className="flex h-12 items-center justify-center rounded-full bg-midblue px-6 text-base font-semibold text-white">{t('לכל המשרות הפעילות', 'See the open jobs')}</Link>
            <a href={WHATSAPP_GROUP} target="_blank" rel="noopener" className="flex h-12 items-center justify-center rounded-full bg-[#25D366] px-6 text-base font-semibold text-white">{t('קבוצת דרושים בוואטסאפ', 'Jobs WhatsApp group')}</a>
          </div>
          {others.length > 0 && (
            <section className="mt-10">
              <h2 className="font-nunito text-xl font-semibold text-navy">{t('משרות פתוחות במודיעין', 'Open jobs in Modiin')}</h2>
              <ul className="mt-4 grid grid-cols-1 gap-4 md:grid-cols-2 desk:grid-cols-3">
                {others.map((c) => <li key={c.id} className="min-w-0"><JobCard j={c} words={{ isNew: t('חדש', 'New'), call: t('התקשרו', 'Call') }} /></li>)}
              </ul>
            </section>
          )}
        </div>
      </div>
    );
  }
  // The address it had before the slugs, or one it no longer has: on to the
  // one it has now.
  const path = jobPath(j);
  if (j.slug && key !== j.slug) permanentRedirect(href(path));

  const [stores, more] = await Promise.all([storeLinks(), moreJobs(j, 6)]);
  const biz = jobBusiness(j, lang);
  const facts: [React.ReactNode, string][] = ([
    [<Location aria-hidden key="l" size={18} color="#123A72" />, jobPlace(j, lang)],
    [<Briefcase aria-hidden key="b" size={18} color="#123A72" />, jobType(j, lang)],
    [<MoneySend aria-hidden key="m" size={18} color="#123A72" />, jobSalary(j, lang)],
    [<Teacher aria-hidden key="t" size={18} color="#123A72" />, jobExperience(j, lang)],
    [<Timer1 aria-hidden key="s" size={18} color="#123A72" />, jobSchedule(j, lang)],
    [<Clock aria-hidden key="h" size={18} color="#123A72" />, j.hours?.trim() || null],
    [<Calendar1 aria-hidden key="p" size={18} color="#123A72" />, (j.published_at || j.created_at) ? t(`פורסם ב-${shortDate((j.published_at || j.created_at)!, lang)}`, `Posted ${shortDate((j.published_at || j.created_at)!, lang)}`) : null],
    [<Calendar1 aria-hidden key="v" size={18} color="#123A72" />, j.expires_at ? t(`בתוקף עד ${shortDate(j.expires_at, lang)}`, `Valid until ${shortDate(j.expires_at, lang)}`) : null],
  ] as [React.ReactNode, string | null][]).filter((f): f is [React.ReactNode, string] => !!f[1]);
  const sections: [string, string | null][] = [
    [t('על המשרה', 'About the job'), j.description],
    [t('תחומי אחריות', 'Responsibilities'), j.responsibilities],
    [t('דרישות', 'Requirements'), j.requirements],
  ];
  const phone = telNumber(j.contact_phone);
  const whatsapp = waNumber(j.contact_whatsapp || j.contact_phone);
  const email = j.contact_email?.trim();
  const call: ApplyWay | null = j.apply_by_call && phone ? { kind: 'call', label: t('התקשרו', 'Call'), href: `tel:${phone}` } : null;
  const wa: ApplyWay | null = j.apply_by_whatsapp && whatsapp
    ? { kind: 'whatsapp', label: 'WhatsApp', href: `https://wa.me/${whatsapp}?text=${encodeURIComponent(t(`שלום, אני פונה לגבי המשרה ${j.title}`, `Hello, I'm writing about the job ${j.title}`))}` } : null;
  const mail: ApplyWay | null = j.apply_by_email && email ? { kind: 'email', label: t('אימייל', 'E-mail'), href: `mailto:${email}?subject=${encodeURIComponent(j.title)}` } : null;
  const ways = [call, wa, mail].filter((x): x is ApplyWay => !!x);
  const bar = [call, wa].filter((x): x is ApplyWay => !!x);
  const image = j.image_url || j.images?.[0];
  const icons = { call: <Call aria-hidden size={18} color="currentColor" />, whatsapp: <span aria-hidden>💬</span>, email: <Sms aria-hidden size={18} color="currentColor" /> };
  const cards = more.map((x) => jobCard(x, lang));

  return (
    <div className={`wrap pt-2 desk:pb-[100px] desk:pt-12 ${bar.length > 0 ? 'pb-[calc(var(--tabbar)+96px)]' : 'pb-[calc(var(--tabbar)+48px)]'}`}>
      <JsonLd data={[jobPosting(j, SITE_URL + href(path)), breadcrumb([[SITE_NAME, '/'], [t('דרושים', 'Jobs'), '/jobs/'], [j.title, path]])]} />
      <PhoneBar back="/jobs/" lang={lang}><span className="font-rubik text-lg font-bold text-navy" aria-hidden>{t('משרה', 'Job')}</span></PhoneBar>
      <div className="mx-auto min-w-0 max-w-[960px]">
        <BackLink href="/jobs/" label={t('כל המשרות', 'All jobs')} lang={lang} className="hidden desk:block" />
        <div className="mt-2 flex items-start gap-4 desk:mt-6">
          <span className="flex size-16 shrink-0 items-center justify-center overflow-hidden rounded-2xl bg-[#E7ECF7]">
            {j.businesses?.logo_url ? <img src={ownPhoto(j.businesses.logo_url, 200) ?? j.businesses.logo_url} alt="" className="size-full object-cover" /> : <Briefcase aria-hidden size={30} color="#123A72" />}
          </span>
          <span className="min-w-0">
            <h1 dir="auto" className="break-words font-nunito text-2xl font-semibold leading-tight text-navy desk:text-4xl">{j.title}</h1>
            {biz && j.businesses && (
              <Link href={href(`/business/${j.businesses.slug || j.businesses.id}/`)} dir="auto" className="mt-1.5 inline-block text-base font-medium text-midblue hover:underline">{biz}</Link>
            )}
          </span>
        </div>
        {facts.length > 0 && (
          <ul className="mt-6 grid gap-3 rounded-2xl border border-line p-4 desk:grid-cols-3">
            {facts.map(([icon, text], i) => <li key={i} className="flex items-center gap-2.5 text-sm text-[#3D3D3D]" dir="auto">{icon}<span>{text}</span></li>)}
          </ul>
        )}
        {jobFlags(j, lang).length > 0 && (
          <div className="mt-4 flex flex-wrap gap-2">
            {jobFlags(j, lang).map((f) => <span key={f} className="rounded-full bg-[#F1F6FD] px-3 py-1.5 text-xs font-medium text-midblue">{f}</span>)}
          </div>
        )}
        <div className="mt-8 grid gap-8 desk:grid-cols-[1fr_320px]">
          <div className="min-w-0">
            {image && <img src={ownPhoto(image, 1200) ?? image} alt={j.title} className="mb-6 w-full rounded-2xl object-cover" />}
            {sections.filter(([, body]) => body?.trim()).map(([title, body]) => (
              <section key={title} className="mb-6">
                <h2 className="font-nunito text-xl font-semibold text-navy">{title}</h2>
                <p dir="auto" className="mt-2 whitespace-pre-line break-words text-base leading-[1.7] text-[#3D3D3D]">{plain(body)}</p>
              </section>
            ))}
          </div>
          <aside className="h-fit rounded-2xl border border-line p-5">
            <h2 className="font-nunito text-lg font-semibold text-navy">{t('הגשת מועמדות', 'Apply')}</h2>
            {j.contact_name && <p className="mt-1 text-sm text-gray-text" dir="auto">{t('איש קשר: ', 'Contact: ')}{j.contact_name}</p>}
            {ways.length > 0 && (
              <ApplyLinks jobId={j.id} ways={ways} placement="job" icons={icons} className="mt-4 flex flex-col gap-2.5"
                itemClass="flex h-11 items-center justify-center gap-2 rounded-full bg-midblue text-sm font-medium text-white hover:bg-midblue/90" />
            )}
            {(j.apply_by_form || ways.length === 0) && (
              <div className={ways.length > 0 ? 'mt-5 border-t border-line pt-5' : 'mt-4'}>
                <p className="text-sm text-[#3D3D3D]">{t('הגשת מועמדות עם טופס וקורות חיים נעשית באפליקציה:', 'Applying with the form and a CV is done in the app:')}</p>
                <div className="mt-4"><AppStores ios={stores.ios} android={stores.android} /></div>
              </div>
            )}
            <div className="mt-5 flex flex-col gap-2 border-t border-line pt-5 text-sm">
              {j.businesses && <Link href={href(`/business/${j.businesses.slug || j.businesses.id}/`)} className="font-medium text-midblue hover:underline">{t('לעמוד העסק', 'The business page')}</Link>}
              <a href={WHATSAPP_GROUP} target="_blank" rel="noopener" className="font-medium text-midblue hover:underline">{t('קבוצת דרושים בוואטסאפ', 'Jobs WhatsApp group')}</a>
            </div>
          </aside>
        </div>
        {cards.length > 0 && (
          <section className="mt-12">
            <h2 className="font-nunito text-xl font-semibold text-navy desk:text-2xl">{t('משרות נוספות במודיעין', 'More jobs in Modiin')}</h2>
            <ul className="mt-4 grid grid-cols-1 gap-4 md:grid-cols-2 desk:grid-cols-3">
              {cards.map((c) => <li key={c.id} className="min-w-0"><JobCard j={c} words={{ isNew: t('חדש', 'New'), call: t('התקשרו', 'Call') }} /></li>)}
            </ul>
            <p className="mt-5"><Link href="/jobs/" className="font-medium text-midblue hover:underline">{t('לכל המשרות ←', 'All jobs →')}</Link></p>
          </section>
        )}
      </div>
      {bar.length > 0 && (
        <div className="fixed inset-x-3.5 bottom-[calc(var(--tabbar)+10px)] z-30 mx-auto max-w-[480px] rounded-full border border-line bg-white p-1.5 shadow-[0_8px_28px_rgba(15,22,30,0.14)] desk:hidden">
          <ApplyLinks jobId={j.id} ways={bar} placement="sticky" icons={icons} className="flex gap-2"
            itemClass="flex h-11 flex-1 items-center justify-center gap-2 rounded-full bg-midblue text-sm font-semibold text-white" />
        </div>
      )}
    </div>
  );
}
