'use client';
import { useRouter } from 'next/navigation';
import { Setting4, CloseCircle } from 'iconsax-react';
import { useBackToClose } from '@/lib/useBackToClose';
import { searchHref, type Floor, type Search, type Sort } from './search';

/** The phone's filter button and the sheet it opens: everything the desktop
 *  side bar has, except the types, which are the chips beside the button.
 *  Nothing is applied until "Show", so the page does not reload at each tap. */
export function PhoneFilters({ s, hoods, lang }: { s: Search; hoods: { id: string; name: string }[]; lang: 'he' | 'en' }) {
  const router = useRouter();
  const { open, show, close } = useBackToClose('m4uFilters');
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  const count = (s.rooms.length ? 1 : 0) + (s.min != null || s.max != null ? 1 : 0) + (s.floor ? 1 : 0)
    + (s.neighborhood ? 1 : 0) + (s.sort !== 'newest' ? 1 : 0);
  // Replaces the sheet's own history entry, so Back returns to the list as it was.
  // The page is keyed to the search, so the new one arrives with the sheet shut.
  const go = (next: Search) => router.replace(searchHref(next));
  const field = 'h-11 w-full min-w-0 rounded-lg border border-line bg-white px-3 text-base text-black';
  const legend = 'mb-2 text-sm font-semibold text-navy';
  const chip = 'flex h-11 min-w-11 cursor-pointer items-center justify-center rounded-full border border-line px-4 text-sm text-black has-checked:border-midblue has-checked:bg-midblue has-checked:text-white has-focus-visible:outline-2';

  const submit = (e: React.FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const f = new FormData(e.currentTarget);
    const digits = (k: string) => { const v = String(f.get(k) ?? '').replace(/\D/g, ''); return v ? Number(v) : null; };
    go({
      ...s,
      rooms: f.getAll('rooms').map(Number),
      min: digits('min'), max: digits('max'),
      floor: (String(f.get('floor') ?? '') || null) as Floor | null,
      neighborhood: String(f.get('neighborhood') ?? '') || null,
      sort: String(f.get('sort') ?? 'newest') as Sort,
    });
  };

  return (
    <>
      <button type="button" onClick={show} aria-haspopup="dialog"
        className={`flex h-11 shrink-0 items-center gap-1.5 rounded-full border px-4 text-sm font-medium ${count ? 'border-midblue bg-[#E8EEF7] text-midblue' : 'border-line bg-white text-black'}`}>
        <Setting4 aria-hidden size={18} color="currentColor" />{t('סינון', 'Filter')}{count > 0 && ` (${count})`}
      </button>
      {open && (
        <div className="fixed inset-0 z-50 bg-black/40" onClick={close}>
          <form role="dialog" aria-modal="true" aria-label={t('סינון', 'Filter')} onSubmit={submit} onClick={(e) => e.stopPropagation()}
            className="absolute inset-x-0 bottom-0 flex max-h-[85vh] flex-col rounded-t-[20px] bg-white">
            <div className="flex items-center justify-between px-4 pt-3">
              <p className="text-base font-semibold text-black">{t('סינון ומיון', 'Filter and sort')}</p>
              <button type="button" onClick={close} aria-label={t('סגירה', 'Close')} className="grid size-11 place-items-center text-[#6D6D6D]"><CloseCircle aria-hidden size={24} color="currentColor" /></button>
            </div>
            <div className="flex min-h-0 flex-col gap-5 overflow-y-auto px-4 pb-4 pt-2">
              <fieldset>
                <legend className={legend}>{t('חדרים', 'Rooms')}</legend>
                <div className="flex flex-wrap gap-2">
                  {[1, 2, 3, 4, 5].map((r) => (
                    <label key={r} className={chip}>
                      <input type="checkbox" name="rooms" value={r} defaultChecked={s.rooms.includes(r)} className="sr-only" />{r === 5 ? '5+' : r}
                    </label>
                  ))}
                </div>
              </fieldset>
              <fieldset>
                <legend className={legend}>{t('מחיר (₪)', 'Price (₪)')}</legend>
                <div className="flex gap-3">
                  <input name="min" inputMode="numeric" defaultValue={s.min ?? ''} placeholder={t('מ־', 'From')} aria-label={t('מחיר מינימלי', 'Lowest price')} className={field} />
                  <input name="max" inputMode="numeric" defaultValue={s.max ?? ''} placeholder={t('עד', 'To')} aria-label={t('מחיר מקסימלי', 'Highest price')} className={field} />
                </div>
              </fieldset>
              <label className="block"><span className={`${legend} block`}>{t('שכונה', 'Neighborhood')}</span>
                <select name="neighborhood" defaultValue={s.neighborhood ?? ''} className={field}>
                  <option value="">{t('הכל', 'Any')}</option>
                  {hoods.map((h) => <option key={h.id} value={h.id}>{h.name}</option>)}
                </select>
              </label>
              <label className="block"><span className={`${legend} block`}>{t('קומה', 'Floor')}</span>
                <select name="floor" defaultValue={s.floor ?? ''} className={field}>
                  <option value="">{t('הכל', 'Any')}</option>
                  <option value="low">1-3</option><option value="mid">4-7</option><option value="high">8+</option>
                </select>
              </label>
              <label className="block"><span className={`${legend} block`}>{t('מיון', 'Sort')}</span>
                <select name="sort" defaultValue={s.sort} className={field}>
                  <option value="newest">{t('החדשים ביותר', 'Newest')}</option>
                  <option value="price-low">{t('המחיר הנמוך', 'Lowest price')}</option>
                  <option value="price-high">{t('המחיר הגבוה', 'Highest price')}</option>
                </select>
              </label>
            </div>
            <div className="flex items-center gap-4 border-t border-line px-4 pb-[max(16px,env(safe-area-inset-bottom))] pt-3">
              <button type="button" className="h-11 px-2 text-sm text-midblue underline"
                onClick={() => go({ ...s, rooms: [], min: null, max: null, floor: null, neighborhood: null, sort: 'newest' })}>{t('נקו סינון', 'Clear filter')}</button>
              <button type="submit" className="h-12 flex-1 rounded-full bg-midblue text-sm font-medium text-white">{t('הציגו תוצאות', 'Show results')}</button>
            </div>
          </form>
        </div>
      )}
    </>
  );
}
