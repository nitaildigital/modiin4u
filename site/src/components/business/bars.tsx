'use client';
import { useEffect, useState } from 'react';
import { Call, Heart } from 'iconsax-react';
import type { Lang } from '@/lib/i18n';
import { type Spans } from '@/lib/hours';
import { useWeekMinute } from '@/lib/useWeekMinute';
import { toggleSaved, useSaved, type Saved } from '@/lib/saved';
import { ownPhoto } from '@/lib/photos';
import { LiveStatus } from './OpenStatus';
import { DirectionMark, WhatsAppMark } from './icons';
import { TrackedLink, useToast } from './ui';

// The business page's moving parts on a phone (the client's spec, 15 Dec):
// the bar with the ways to reach it, the header it turns into while
// scrolling, the tabs, Save, and today in the hours.

/** Call, WhatsApp and Navigate, floating just above the bottom menu; each
 *  only where the business has it, and no bar where it has none. */
export function ActionBar({ tel, wa, directions, lang }: { tel: string | null; wa: string | null; directions: string | null; lang: Lang }) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  if (!tel && !wa && !directions) return null;
  const wide = 'flex h-12 min-w-0 flex-1 items-center justify-center gap-2 rounded-full px-3 text-base font-semibold';
  return (
    <div className="m4u-actionbar m4u-float fixed inset-x-3.5 bottom-[calc(var(--tabbar)+10px)] z-30 mx-auto flex max-w-[480px] items-center gap-2 rounded-full border border-line bg-white p-1.5 shadow-[0_8px_28px_rgba(15,22,30,0.14)] desk:hidden"
      role="group" aria-label={t('יצירת קשר עם העסק', 'Contact the business')}>
      {tel && (
        <TrackedLink stat="call" href={`tel:${tel}`} newTab={false} className={`${wide} bg-midblue text-white`}>
          <Call aria-hidden size={20} color="currentColor" />{t('התקשרו', 'Call')}
        </TrackedLink>
      )}
      {wa && (
        <TrackedLink stat="whatsapp" href={`https://wa.me/${wa}`} className={`${wide} bg-[#15803D] text-white`}>
          <WhatsAppMark size={22} />{t('וואטסאפ', 'WhatsApp')}
        </TrackedLink>
      )}
      {directions && (tel || wa ? (
        <TrackedLink stat="directions" href={directions} label={t('ניווט', 'Navigate')} className="grid size-12 shrink-0 place-items-center rounded-full bg-[#EEEFF2] text-midblue">
          <DirectionMark size={20} />
        </TrackedLink>
      ) : (
        <TrackedLink stat="directions" href={directions} className={`${wide} bg-midblue text-white`}>
          <DirectionMark size={18} />{t('ניווט', 'Navigate')}
        </TrackedLink>
      ))}
    </div>
  );
}

/** The logo, the name and the status over the site's top bar, once the
 *  cover ([hero], an element's id) has been scrolled past. */
export function CompactBar({ hero, name, logo, hours, lang }: { hero: string; name: string; logo: string | null; hours: Spans | null; lang: Lang }) {
  const past = usePast(hero);
  return (
    <div aria-hidden={!past} className={`m4u-float fixed inset-x-0 top-0 z-40 flex h-14 items-center gap-3 border-b border-line bg-white px-4 transition-[transform,visibility] duration-200 motion-reduce:transition-none desk:hidden ${past ? '' : 'invisible -translate-y-full'}`}>
      {logo && (
        <span className="grid size-10 shrink-0 place-items-center overflow-hidden rounded-full border border-line bg-white">
          <img src={ownPhoto(logo, 200) ?? logo} alt="" className="size-full object-contain" />
        </span>
      )}
      <span dir="auto" className={`min-w-0 flex-1 truncate text-base font-semibold text-ink ${lang === 'he' ? 'text-right' : 'text-left'}`}>{name}</span>
      <LiveStatus hours={hours} lang={lang} short className="shrink-0 text-sm" />
    </div>
  );
}

/** Whether the element has gone up behind the top bar. Never for one that is
 *  not drawn at this width. */
function usePast(id: string): boolean {
  const [past, setPast] = useState(false);
  useEffect(() => {
    const el = document.getElementById(id);
    if (!el || typeof IntersectionObserver === 'undefined') return;
    const watch = new IntersectionObserver(([e]) => setPast(!e.isIntersecting && e.boundingClientRect.height > 0 && e.boundingClientRect.top < 0), { rootMargin: '-56px 0px 0px' });
    watch.observe(el);
    return () => watch.disconnect();
  }, [id]);
  return past;
}

/** The page's sections as pills; a tap scrolls to one. Buttons, not `#`
 *  links: those would each be an entry for Back to go through. */
export function SectionTabs({ tabs, hero, label }: { tabs: { id: string; label: string }[]; hero: string; label: string }) {
  const [at, setAt] = useState(tabs[0]?.id);
  const past = usePast(hero);
  // Back at the top, the first again.
  useEffect(() => { if (!past) setAt(tabs[0]?.id); }, [past]); // eslint-disable-line react-hooks/exhaustive-deps
  return (
    <nav aria-label={label} className="flex gap-2 overflow-x-auto px-4 [scrollbar-width:none]">
      {tabs.map((s) => (
        <button key={s.id} type="button" aria-current={at === s.id ? 'true' : undefined}
          onClick={() => { setAt(s.id); document.getElementById(s.id)?.scrollIntoView({ behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' }); }}
          className={`h-11 shrink-0 rounded-full px-5 text-sm font-medium ${at === s.id ? 'bg-midblue text-white' : 'bg-section text-ink'}`}>
          {s.label}
        </button>
      ))}
    </nav>
  );
}

/** Keeps the business in this browser (lib/saved.ts), without an account. */
export function SaveButton({ item, lang, className = '' }: { item: Saved; lang: Lang; className?: string }) {
  const on = useSaved().some((s) => s.id === item.id);
  const toast = useToast();
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  return (
    <button type="button" aria-pressed={on} aria-label={t('שמירה', 'Save')} className={className}
      onClick={() => {
        const now = toggleSaved(item);
        toast(now == null ? t('הדפדפן הזה לא מאפשר לשמור', 'This browser does not allow saving')
          : now ? t('נשמר במכשיר הזה. הרשימה בתפריט, תחת „שמורים”', 'Saved on this device. Find it in the menu, under “Saved”')
            : t('הוסר מהשמורים', 'Removed from Saved'));
      }}>
      <Heart aria-hidden size={20} color={on ? '#E74C3C' : 'currentColor'} variant={on ? 'Bold' : 'Linear'} />
    </button>
  );
}

export type DayRow = { day: number; label: string; hours: string | null };

/** The week, Sunday first, today's row standing out — marked in the browser,
 *  since the page is cached. */
export function HoursList({ rows, closed }: { rows: DayRow[]; closed: string }) {
  const now = useWeekMinute();
  const today = now == null ? null : Math.floor(now / 1440);
  return (
    <ul className="flex flex-col gap-0.5">
      {rows.map((r) => (
        <li key={r.day} aria-current={r.day === today ? 'date' : undefined}
          className={`flex justify-between gap-4 rounded-lg px-3 py-2 text-sm ${r.day === today ? 'bg-[#E8EEF7] font-semibold text-midblue' : 'font-medium text-[#3D3D3D]'}`}>
          <span>{r.label}</span>
          {r.hours ? <span dir="ltr" className="text-end">{r.hours}</span> : <span className="text-[#C81E1E]">{closed}</span>}
        </li>
      ))}
    </ul>
  );
}
