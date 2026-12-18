import Link from 'next/link';
import type { Lang } from '@/lib/i18n';
import { formatDate } from '@/lib/params';
import { ownPhoto } from '@/lib/photos';
import type { Recommendation } from '@/lib/data/recommendations';
import { postPath } from './PostCard';

/** "מומלץ על ידי תושבים" on a business's page: how many, the newest few, and
 *  the way to the feed. The caller draws it only when there are some. */
export function BusinessRecommendations({ count, latest, lang, heading: H, headingClass, className = '' }: {
  count: number; latest: Recommendation[]; lang: Lang; heading: 'h2' | 'p'; headingClass: string; className?: string;
}) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  return (
    <section className={className}>
      <H {...(H === 'p' ? { role: 'heading', 'aria-level': 2 } : {})} className={headingClass}>
        {t('מומלץ על ידי תושבים', 'Recommended by residents')} <span className="font-normal text-gray-meta">({count})</span>
      </H>
      <ul className="mt-4 flex flex-col gap-3">
        {latest.map((p) => (
          <li key={p.id}>
            <Link prefetch={false} href={postPath(p.id)} className="flex items-start gap-3 rounded-xl border border-line bg-white p-3.5">
              <span className="min-w-0 flex-1">
                <span className="flex flex-wrap items-baseline gap-x-2">
                  <span dir="auto" className="text-sm font-semibold text-ink">{p.author_name?.trim() || t('תושב', 'Resident')}</span>
                  {p.approved_at && <time dateTime={p.approved_at} className="text-xs text-gray-meta">{formatDate(p.approved_at, lang)}</time>}
                </span>
                <span dir="auto" className="mt-1 line-clamp-3 break-words text-sm leading-[1.6] text-[#3D3D3D]">{p.body}</span>
              </span>
              {p.photos?.[0] && <img src={ownPhoto(p.photos[0], 200) ?? p.photos[0]} alt="" loading="lazy" className="size-20 shrink-0 rounded-lg object-cover" />}
            </Link>
          </li>
        ))}
      </ul>
      <Link href="/recommendations/" className="mt-2 inline-flex min-h-11 items-center text-sm font-medium text-midblue hover:underline">
        {t('לכל ההמלצות', 'All recommendations')}
      </Link>
    </section>
  );
}
