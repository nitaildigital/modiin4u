import Link from 'next/link';
import { Briefcase } from 'iconsax-react';
import type { Lang } from '@/lib/i18n';
import { href } from '@/lib/seo';
import type { BusinessDeal } from '@/lib/data/deals';
import { jobPath, jobPlace, jobType, type Job } from '@/lib/data/jobs';
import { dirOf } from './format';
import { TrackedLink } from './ui';

// The blocks a business page draws only with something in them (the client's
// spec, 15 Dec): its deal and its open jobs.

const DAY = 86_400_000;

/** The deal running now, as a ticket: whose it is for, its headline, its
 *  terms and last day, and the way to take it — the deal's own page, where
 *  the app gives the code. */
export function DealTicket({ deal, lang, className = '' }: { deal: BusinessDeal; lang: Lang; className?: string }) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  const until = deal.end_at ? new Intl.DateTimeFormat(lang === 'he' ? 'he-IL' : 'en-GB', { timeZone: 'Asia/Jerusalem', day: 'numeric', month: 'numeric', year: 'numeric' }).format(new Date(deal.end_at)) : null;
  // The card has room for the first line of the terms; the deal's page has
  // them all.
  const terms = deal.terms?.split('\n').map((l) => l.replace(/^\s*[-•*·]\s*/, '').trim()).find(Boolean) ?? null;
  return (
    <TrackedLink stat="deal" href={href(`/deal/${deal.id}/`)} newTab={false}
      className={`relative flex items-stretch overflow-hidden rounded-xl bg-midblue text-white ${className}`}>
      <span className="min-w-0 flex-1 px-4 py-3.5">
        <span className="block text-xs font-medium text-white/80">{deal.audience === 'verified' ? t('הטבה לתושבי מודיעין', 'For Modiin residents') : t('הטבה', 'Deal')}</span>
        <span dir={dirOf(deal.name)} className={`mt-1 line-clamp-2 block text-lg font-semibold leading-snug ${lang === 'he' ? 'text-right' : 'text-left'}`}>{deal.name}</span>
        {(terms || until) && (
          <span className="mt-1 block text-[13px] leading-snug text-white/85">
            {terms && <span dir={dirOf(terms)}>{terms}</span>}{terms && until && ' · '}{until && t(`בתוקף עד ${until}`, `Until ${until}`)}
          </span>
        )}
      </span>
      {/* The tear line, with a notch at each end. */}
      <span aria-hidden className="relative my-3 w-0 border-s border-dashed border-white/50 before:absolute before:-top-[19px] before:start-[-7px] before:size-3.5 before:rounded-full before:bg-white after:absolute after:-bottom-[19px] after:start-[-7px] after:size-3.5 after:rounded-full after:bg-white" />
      <span className="flex min-h-11 shrink-0 items-center px-5 text-sm font-semibold">{t('למימוש', 'Get it')}</span>
    </TrackedLink>
  );
}

/** "Today", "3 days ago": the page is drawn again every couple of minutes,
 *  so the server's day is the reader's. */
function posted(iso: string | null, lang: Lang): string | null {
  if (!iso) return null;
  const days = Math.max(0, Math.floor((Date.now() - Date.parse(iso)) / DAY));
  if (lang === 'en') return days === 0 ? 'Posted today' : days === 1 ? 'Posted yesterday' : `Posted ${days} days ago`;
  return days === 0 ? 'פורסם היום' : days === 1 ? 'פורסם אתמול' : days === 2 ? 'פורסם לפני יומיים' : `פורסם לפני ${days} ימים`;
}

/** Its open jobs, from the jobs module; applying is on the job's page. */
export function JobRows({ jobs, lang }: { jobs: Job[]; lang: Lang }) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  return (
    <ul className="flex flex-col gap-3">
      {jobs.map((j) => (
        <li key={j.id} className="relative flex items-center gap-3 rounded-xl border border-line bg-white p-3.5">
          <span className="grid size-11 shrink-0 place-items-center rounded-lg bg-[#E8EEF7]"><Briefcase aria-hidden size={22} color="#123A72" /></span>
          <span className={`min-w-0 flex-1 ${lang === 'he' ? 'text-right' : 'text-left'}`}>
            <Link prefetch={false} href={href(jobPath(j))} dir="auto" className="line-clamp-2 block text-base font-semibold text-ink after:absolute after:inset-0">{j.title}</Link>
            <span className="mt-0.5 block text-[13px] leading-snug text-gray-text">{[j.scope?.trim() || jobType(j, lang), jobPlace(j, lang), posted(j.published_at ?? j.created_at, lang)].filter(Boolean).join(' · ')}</span>
          </span>
          <span aria-hidden className="flex h-11 shrink-0 items-center rounded-full bg-midblue px-5 text-sm font-medium text-white">{t('הגשה', 'Apply')}</span>
        </li>
      ))}
    </ul>
  );
}
