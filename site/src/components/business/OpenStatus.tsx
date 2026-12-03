'use client';
import { useEffect, useState } from 'react';
import { Clock } from 'iconsax-react';
import type { Lang } from '@/lib/i18n';
import { clock, closing, openNow, type Hours } from './format';

/** Worked out in the browser, every minute: the server's page is cached, and
 *  nginx may serve a copy made hours earlier, so "open now" written into it
 *  went stale. Null until the page is on screen. */
function useOpenNow(hours: Hours[]) {
  const [now, setNow] = useState<ReturnType<typeof openNow> | null>(null);
  useEffect(() => {
    const tick = () => setNow(openNow(hours));
    tick();
    const timer = setInterval(tick, 60_000);
    return () => clearInterval(timer);
  }, [hours]);
  return now;
}

/** The desktop's line over the cover: the status and the way to the hours. */
export function HeroOpenStatus({ hours, lang }: { hours: Hours[]; lang: Lang }) {
  const now = useOpenNow(hours);
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  return (
    <p className="mb-4 flex min-h-5 items-center gap-2 text-sm font-medium">
      {now && (now.open
        ? <><img src="/web/business/clock_open.svg" alt="" width={16} height={16} /><span className="text-[#00BA00]">{t('פתוח עכשיו', 'Open now')}</span></>
        : <><Clock size={16} color="#F21C1C" /><span className="text-[#F21C1C]">{t('סגור עכשיו', 'Closed now')}</span></>)}
      <span className="ms-1 text-white">
        {now?.closes && `${t('נסגר ב-', 'Closes')} ${clock(closing(now.closes), lang)} · `}
        <a href="#hours" className="underline">{t('כל שעות הפעילות', 'See all hours')}</a>
      </span>
    </p>
  );
}

/** The phone's mark beside the rating. */
export function PhoneOpenStatus({ hours, lang }: { hours: Hours[]; lang: Lang }) {
  const now = useOpenNow(hours);
  if (!now) return null;
  const color = now.open ? '#00BA00' : '#E74C3C';
  return (
    <span className="ms-4 flex items-center gap-2 font-medium" style={{ color }}>
      <span className="flex size-4 items-center justify-center rounded-full text-[10px] leading-none text-white" style={{ background: color }}>{now.open ? '✓' : '✕'}</span>
      {now.open ? (lang === 'he' ? 'פתוח עכשיו' : 'Open now') : (lang === 'he' ? 'סגור' : 'Closed')}
    </span>
  );
}
