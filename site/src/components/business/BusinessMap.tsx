'use client';
import { useEffect, useState } from 'react';
import { MapView } from '@/components/map/MapView';
import { track } from './stats';

/** The business's pin on a still map; a click opens it on Google Maps. The
 *  page holds a copy for each layout: only the one shown at this width draws
 *  its map, and only once scrolled to (MapView) — every tile is billed.
 *  [phone] marks the phone's copy. */
export function BusinessMap({ businessId, lat, lng, lang, label, phone = false, className = 'mt-4 h-[231px]' }: {
  businessId: string; lat: number; lng: number; lang: 'he' | 'en'; label: string; phone?: boolean; className?: string;
}) {
  const [on, setOn] = useState(false);
  useEffect(() => {
    const mq = window.matchMedia('(min-width: 1100px)');
    const check = () => setOn(mq.matches !== phone);
    check();
    mq.addEventListener('change', check);
    return () => mq.removeEventListener('change', check);
  }, [phone]);
  const open = () => {
    track(businessId, 'directions');
    window.open(`https://www.google.com/maps/search/?api=1&query=${lat},${lng}`, '_blank', 'noopener');
  };
  return (
    <div role="link" tabIndex={0} aria-label={label} onClick={open} onKeyDown={(e) => { if (e.key === 'Enter') open(); }}
      className={`relative cursor-pointer overflow-hidden bg-[#E8EAED] [&_.leaflet-container]:cursor-pointer ${className}`}>
      {on && (
        <MapView pins={[{ id: businessId, lat, lng, icon: '/web/business/map_marker.svg', size: [48, 52] }]}
          center={[lat, lng]} zoom={15} interactive={false} fit={false} lang={lang} />
      )}
    </div>
  );
}
