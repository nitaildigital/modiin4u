'use client';
import { useEffect, useState } from 'react';
import Link from 'next/link';
import { CloseCircle, Shop } from 'iconsax-react';
import type { Lang } from '@/lib/i18n';
import { toggleSaved, useSaved } from '@/lib/saved';
import { ownPhoto } from '@/lib/photos';

/** What was saved, businesses and stories, the last one saved first. */
export function SavedView({ lang }: { lang: Lang }) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  const list = useSaved();
  // The server does not know the list: no "nothing saved" before it is read.
  const [ready, setReady] = useState(false);
  useEffect(() => setReady(true), []);
  if (!ready) return <div className="h-40" />;
  if (!list.length) {
    return (
      <div className="mt-6">
        <p className="text-base text-gray-text">{t('עדיין לא שמרתם כלום. לחיצה על „שמירה” בעמוד של עסק או של כתבה שומרת אותם כאן, במכשיר הזה.', 'Nothing saved yet. “Save” on the page of a business or a story keeps it here, on this device.')}</p>
        <Link href="/business/" className="mt-5 inline-flex h-11 items-center rounded-full bg-midblue px-6 text-sm font-medium text-white">{t('לכל העסקים', 'All businesses')}</Link>
      </div>
    );
  }
  return (
    <>
      <p className="mt-2 text-sm text-gray-text">{t('נשמרו במכשיר הזה בלבד.', 'Kept on this device only.')}</p>
      <ul className="mt-5 flex flex-col gap-3">
        {list.map((s) => (
          <li key={s.id} className="relative flex items-center gap-3 rounded-xl border border-line bg-white p-3">
            <span className="grid size-14 shrink-0 place-items-center overflow-hidden rounded-lg border border-line bg-section">
              {s.image ? <img src={ownPhoto(s.image, 200) ?? s.image} alt="" loading="lazy" className={`size-full bg-white ${s.photo ? 'object-cover' : 'object-contain'}`} /> : <Shop aria-hidden size={24} color="#123A72" />}
            </span>
            <span className={`min-w-0 flex-1 ${lang === 'he' ? 'text-right' : 'text-left'}`}>
              <Link prefetch={false} href={s.href} dir="auto" className="line-clamp-2 text-base font-semibold text-navy after:absolute after:inset-0">{s.name}</Link>
              {s.kind && <span className="mt-0.5 block truncate text-sm text-gray-text">{s.kind}</span>}
            </span>
            <button type="button" onClick={() => toggleSaved(s)} aria-label={t(`הסרת ${s.name}`, `Remove ${s.name}`)} className="relative z-10 grid size-11 shrink-0 place-items-center text-[#6D6D6D]">
              <CloseCircle aria-hidden size={22} color="currentColor" />
            </button>
          </li>
        ))}
      </ul>
    </>
  );
}
