'use client';
import { useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import { CloseCircle, Map1, Shop } from 'iconsax-react';
import { MapView, type MapPin } from '@/components/map/MapView';
import { LiveStatus } from '@/components/business/OpenStatus';
import { useBackToClose } from '@/lib/useBackToClose';
import { DealPill } from './BizPills';
import { Rating, type BizCard } from './BusinessCard';

/** "Map" over the category's list on a phone (the client's spec, 15 Dec):
 *  the businesses the list shows now, its filters included, on a map across
 *  the screen; a pin opens a small card, the card the business. Only where
 *  at least one of them has a point on the map. */
export function CategoryMap({ cards, title, lang }: { cards: BizCard[]; title: string; lang: 'he' | 'en' }) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  const { open, show, close } = useBackToClose('m4uCategoryMap');
  const [picked, setPicked] = useState<string | null>(null);
  const pins = useMemo<MapPin[]>(() => cards.filter((c) => c.point)
    .map((c) => ({ id: c.id, lat: c.point![0], lng: c.point![1], label: c.name, icon: '/web/home/map_pin_businesses.svg', size: [40, 43.24] })), [cards]);
  const card = picked ? cards.find((c) => c.id === picked) : undefined;

  useEffect(() => {
    if (!open) { setPicked(null); return; }
    const root = document.documentElement;
    const before = root.style.overflow;
    root.style.overflow = 'hidden';
    const key = (e: KeyboardEvent) => { if (e.key === 'Escape') close(); };
    document.addEventListener('keydown', key);
    return () => { root.style.overflow = before; document.removeEventListener('keydown', key); };
  }, [open, close]);

  if (!pins.length) return null;
  return (
    <>
      <button type="button" onClick={show}
        className="m4u-float fixed bottom-[calc(var(--tabbar)+12px)] left-1/2 z-30 flex h-12 -translate-x-1/2 items-center gap-2 rounded-full bg-[#1C1C1E] px-6 text-sm font-semibold text-white shadow-[0_8px_28px_rgba(15,22,30,0.24)] desk:hidden">
        <Map1 aria-hidden size={18} color="currentColor" />{t('מפה', 'Map')}
      </button>
      {open && (
        <div role="dialog" aria-modal="true" aria-label={t(`${title} על המפה`, `${title} on the map`)} className="fixed inset-0 z-50 flex flex-col bg-white desk:hidden">
          <div className="flex h-14 shrink-0 items-center gap-2 border-b border-line ps-4 pe-1.5 pt-[env(safe-area-inset-top)] box-content">
            <p className="min-w-0 flex-1 truncate text-base font-semibold text-ink">{title}</p>
            <span className="text-sm text-gray-text">{pins.length}</span>
            <button type="button" onClick={close} autoFocus aria-label={t('סגירת המפה', 'Close the map')} className="grid size-11 place-items-center text-[#3D3D3D]"><CloseCircle aria-hidden size={24} color="currentColor" /></button>
          </div>
          <div className="relative min-h-0 flex-1">
            <MapView pins={pins} lang={lang} zoom={13} zoomButtons={false} selectedId={picked} onPick={(p) => setPicked(p.id)} onMapClick={() => setPicked(null)} />
            {card && (
              <Link href={card.href} className="absolute inset-x-4 bottom-[calc(16px+env(safe-area-inset-bottom))] z-10 mx-auto flex max-w-[430px] items-center gap-3 rounded-xl border border-line bg-white p-3 shadow-[0_8px_28px_rgba(15,22,30,0.18)]">
                <span className="grid size-16 shrink-0 place-items-center overflow-hidden rounded-lg bg-section">
                  {card.photo ? <img src={card.photo} alt="" className="size-full object-cover" /> : <Shop aria-hidden size={26} color="#123A72" />}
                </span>
                <span className={`min-w-0 flex-1 ${lang === 'he' ? 'text-right' : 'text-left'}`}>
                  <span dir="auto" className="block truncate text-base font-semibold text-navy">{card.name}</span>
                  {card.address && <span dir="auto" className="mt-0.5 block truncate text-sm text-gray-text">{card.address}</span>}
                  <span className="mt-1 flex flex-wrap items-center gap-2 text-sm">
                    <LiveStatus hours={card.hours} lang={lang} />
                    <Rating rating={card.rating} reviews={card.reviews} lang={lang} />
                    {card.deal && <DealPill label={card.deal} size="sm" />}
                  </span>
                </span>
              </Link>
            )}
          </div>
        </div>
      )}
    </>
  );
}
