'use client';
import Link from 'next/link';
import { Category, SearchNormal1 } from 'iconsax-react';
import type { CategoryHit, Hit, Suggestions } from '@/lib/data/search';
import { highlight } from '@/lib/search-match';
import { HitImage, kindLabel } from './SearchResults';
import { SponsoredPill } from '@/components/businesses/BizPills';
import { asked, type Found } from './useSuggestions';

type Lang = 'he' | 'en';

/** One thing in the list that can be chosen, by pointer, finger or keyboard. */
export type Option =
  | { type: 'category'; key: string; href: string; c: CategoryHit }
  | { type: 'hit'; key: string; href: string; hit: Hit }
  | { type: 'all'; key: string; href: string; total: number | null }
  | { type: 'ask'; key: string };

export type Model = {
  /** The answer being drawn; null while there is none for what is typed. */
  data: Suggestions | null;
  /** Whether that answer is the one for the words now in the box. */
  current: boolean;
  nothing: boolean;
  categories: Option[];
  groups: { kind: Hit['kind']; options: Option[] }[];
  browse: Option[];
  all: Option | null;
  ask: Option | null;
  /** Every option in the order drawn, which the arrow keys walk. */
  options: Option[];
};

export const resultsPath = (query: string) => `/search/?q=${encodeURIComponent(query.trim())}`;

/** [alwaysAsk] offers the chat before anything is typed too: on a phone the
 *  search covers the bar's own Ask button, on a desktop it does not. */
export function panelModel(found: Found, query: string, alwaysAsk = false): Model {
  const q = asked(query);
  // An answer about a shorter word is better than a blank while the next one
  // arrives; the categories offered before typing are not.
  const data = found.data && !!found.data.q === !!q ? found.data : null;
  const current = !!data && data.q === q;
  const categories: Option[] = (data?.categories ?? []).map((c) => ({ type: 'category', key: `c:${c.href}`, href: c.href, c }));
  const groups = (data?.groups ?? []).map((g) => ({
    kind: g.kind,
    options: g.hits.map((hit): Option => ({ type: 'hit', key: `h:${hit.kind}:${hit.href}`, href: hit.href, hit })),
  }));
  const browse: Option[] = (data?.browse ?? []).map((c) => ({ type: 'category', key: `b:${c.href}`, href: c.href, c }));
  const nothing = !!q && current && !groups.length && !categories.length;
  const total = current ? data!.total : null;
  const all: Option | null = q && total !== 0 ? { type: 'all', key: 'all', href: resultsPath(query), total } : null;
  const ask: Option | null = q || alwaysAsk || found.failed ? { type: 'ask', key: 'ask' } : null;
  return {
    data, current, nothing, categories, groups, browse, all, ask,
    options: [...categories, ...groups.flatMap((g) => g.options), ...browse, ...(all ? [all] : []), ...(ask ? [ask] : [])],
  };
}

/** What a screen reader is told as the answers change. */
export function announce(found: Found, model: Model, lang: Lang): string {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  if (found.failed) return t('החיפוש אינו זמין כרגע', 'Search isn’t available right now');
  if (!model.current || !model.data?.q) return '';
  if (model.nothing) return t('לא נמצאו תוצאות', 'No results found');
  const n = model.data.total;
  return n === 1 ? t('תוצאה אחת', '1 result') : t(`${n} תוצאות`, `${n} results`);
}

export function Spinner({ className = '' }: { className?: string }) {
  return <span aria-hidden className={`block size-[18px] shrink-0 rounded-full border-2 border-current border-t-transparent opacity-60 motion-safe:animate-spin ${className}`} />;
}

/** A name with the typed letters picked out. */
function Marked({ text, query }: { text: string; query: string }) {
  if (!query) return <>{text}</>;
  return <>{highlight(text, query).map((p, i) => (p.hit ? <mark key={i} className="bg-transparent font-bold text-midblue">{p.text}</mark> : p.text))}</>;
}

type PickProps = {
  listId: string;
  active: number;
  setActive: (i: number) => void;
  onPick: (e: React.MouseEvent, o: Option) => void;
  /** The option whose page is on its way. */
  pending: string | null;
};

/** The id of the option at [i], which the box names as the active one. */
export const optionId = (listId: string, i: number) => `${listId}-${i}`;

/** The list under the bar (and on a phone's search screen): the categories
 *  that answer, a few results of each kind, and at its foot — always in
 *  reach — every result and the AI chat. */
export function SearchPanel({ found, model, lang, listId, active, setActive, onPick, pending, scrollRef, onScrolled }: PickProps & {
  found: Found; model: Model; lang: Lang;
  scrollRef?: React.RefObject<HTMLDivElement | null>; onScrolled?: () => void;
}) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  // A name reads in its own direction but lines up with the page's.
  const align = lang === 'he' ? 'text-right' : 'text-left';
  const shown = model.data;

  /** What every option carries: its place, and how it is chosen. */
  const option = (o: Option) => {
    const i = model.options.indexOf(o);
    return {
      id: optionId(listId, i),
      role: 'option',
      'aria-selected': active === i,
      tabIndex: -1,
      // On movement only: a list scrolled by the arrow keys under a resting
      // pointer would otherwise take the choice back.
      onMouseMove: () => { if (active !== i) setActive(i); },
      onClick: (e: React.MouseEvent) => onPick(e, o),
    } as const;
  };
  const lit = (o: Option) => (active === model.options.indexOf(o) ? 'bg-midblue/[.07]' : '');

  const count = (n: number) => (n === 1 ? t('עסק אחד', '1 business') : t(`${n} עסקים`, `${n} businesses`));
  const heading = (id: string, text: string) => (
    <div id={id} role="presentation" className="px-4 pb-1 pt-3 text-xs font-semibold text-gray-text">{text}</div>
  );

  const row = (o: Option) => {
    if (o.type === 'category') {
      return (
        <Link key={o.key} href={o.href} prefetch={false} {...option(o)} className={`flex min-h-14 items-center gap-3 px-4 py-2 desk:min-h-[50px] desk:py-1 ${lit(o)}`}>
          <span className="flex size-10 shrink-0 items-center justify-center rounded-[10px] bg-midblue/[.08] text-midblue"><Category aria-hidden size={20} color="currentColor" /></span>
          <span dir="auto" className={`min-w-0 flex-1 truncate ${align} text-[15px] font-medium text-ink`}><Marked text={o.c.name} query={shown!.q} /></span>
          {pending === o.key ? <Spinner className="text-midblue" /> : <span className="shrink-0 text-xs text-gray-meta">{count(o.c.count)}</span>}
        </Link>
      );
    }
    if (o.type !== 'hit') return null;
    return (
      <Link key={o.key} href={o.href} prefetch={false} {...option(o)} className={`flex min-h-14 items-center gap-3 px-4 py-2 desk:min-h-[50px] desk:py-1 ${lit(o)}`}>
        <HitImage hit={o.hit} size={40} radius={10} iconSize={20} />
        <span className="min-w-0 flex-1">
          <span dir="auto" className={`block truncate ${align} text-[15px] font-medium leading-5 text-ink`}><Marked text={o.hit.title} query={shown!.q} /></span>
          {o.hit.subtitle && <span dir="auto" className={`block truncate ${align} text-[13px] leading-[18px] text-gray-meta`}>{o.hit.subtitle}</span>}
        </span>
        {o.hit.sponsored && <SponsoredPill lang={lang} size="sm" className="shrink-0" />}
        {pending === o.key && <Spinner className="text-midblue" />}
      </Link>
    );
  };

  const { all, ask } = model;

  return (
    <div id={listId} role="listbox" aria-label={t('תוצאות חיפוש', 'Search results')} className="flex min-h-0 flex-1 flex-col">
      <div ref={scrollRef} onTouchMove={onScrolled} className="min-h-0 flex-1 overflow-y-auto overscroll-contain pb-2 [scrollbar-width:thin]">
        {found.failed ? (
          <div role="presentation" className="flex flex-col items-center px-6 py-8 text-center">
            <p className="text-[15px] font-semibold text-ink">{t('החיפוש אינו זמין כרגע', 'Search isn’t available right now')}</p>
            <button type="button" onClick={found.retry} className="mt-3 h-11 rounded-full border border-midblue px-6 text-sm font-medium text-midblue hover:bg-midblue/5">
              {t('נסו שוב', 'Try again')}
            </button>
          </div>
        ) : !shown ? (
          // The first answer on its way: rows of the shape they will take.
          <div role="presentation" aria-hidden className="py-2">
            {[0, 1, 2, 3].map((n) => (
              <div key={n} className="flex min-h-14 items-center gap-3 px-4 py-2 motion-safe:animate-pulse">
                <span className="size-10 shrink-0 rounded-[10px] bg-section" />
                <span className="flex-1">
                  <span className="block h-3.5 w-2/5 rounded bg-section" />
                  <span className="mt-2 block h-3 w-3/5 rounded bg-section" />
                </span>
              </div>
            ))}
          </div>
        ) : (
          // Dimmed while a newer answer is on its way.
          <div role="presentation" className={model.current ? '' : 'opacity-60 transition-opacity delay-200'}>
            {model.nothing && (
              <div role="presentation" className="px-6 pb-2 pt-6 text-center">
                <p className="text-[15px] font-semibold text-ink">{t(`לא נמצאו תוצאות עבור „${shown.q}”`, `Nothing found for “${shown.q}”`)}</p>
                <p className="mt-1.5 text-[13px] leading-5 text-gray-text">{t('בדקו את האיות, נסו מילה קצרה יותר, או שאלו את ה-AI.', 'Check the spelling, try a shorter word, or ask the AI.')}</p>
              </div>
            )}
            {model.categories.length > 0 && (
              <div role="group" aria-labelledby={`${listId}-cats`}>
                {heading(`${listId}-cats`, t('קטגוריות', 'Categories'))}
                {model.categories.map(row)}
              </div>
            )}
            {model.groups.map((g) => (
              <div key={g.kind} role="group" aria-labelledby={`${listId}-${g.kind}`}>
                {heading(`${listId}-${g.kind}`, kindLabel(g.kind, lang, true))}
                {g.options.map(row)}
              </div>
            ))}
            {model.browse.length > 0 && (
              <div role="group" aria-labelledby={`${listId}-browse`}>
                {heading(`${listId}-browse`, t('קטגוריות', 'Categories'))}
                <div role="presentation" className="flex flex-wrap gap-2 px-4 py-2">
                  {model.browse.map((o) => o.type === 'category' && (
                    <Link key={o.key} href={o.href} prefetch={false} {...option(o)}
                      className={`flex min-h-11 items-center gap-2 rounded-full border px-4 text-sm text-ink ${active === model.options.indexOf(o) ? 'border-midblue bg-midblue/[.07]' : 'border-line'}`}>
                      <span dir="auto">{o.c.name}</span>
                      {pending === o.key ? <Spinner className="text-midblue" /> : <span className="text-xs text-gray-meta">{o.c.count}</span>}
                    </Link>
                  ))}
                </div>
              </div>
            )}
          </div>
        )}
      </div>

      {(all || ask) && <div role="presentation" className="flex shrink-0 gap-2 border-t border-line bg-white p-3">
        {all && all.type === 'all' && (
          <Link href={all.href} prefetch={false} {...option(all)}
            className={`flex h-12 min-w-0 flex-1 items-center justify-center gap-2 rounded-full bg-midblue px-4 text-sm font-medium text-white ${active === model.options.indexOf(all) ? 'ring-4 ring-turquoise/60' : ''}`}>
            {pending === all.key ? <Spinner /> : <SearchNormal1 aria-hidden size={18} color="currentColor" className="shrink-0" />}
            <span className="truncate">
              {all.total === null ? t('חיפוש', 'Search') : all.total === 1 ? t('לתוצאה', 'See 1 result') : t(`לכל ${all.total} התוצאות`, `All ${all.total} results`)}
            </span>
          </Link>
        )}
        {ask && (
          <button type="button" {...option(ask)}
            className={`flex h-12 shrink-0 items-center justify-center gap-2 rounded-full bg-[linear-gradient(135deg,#010928_20%,#00C4DC_130%)] px-5 text-sm font-semibold text-white ${all ? '' : 'flex-1'} ${active === model.options.indexOf(ask) ? 'ring-4 ring-turquoise/60' : ''}`}>
            <img src="/web/home/ai.svg" alt="" width={15} height={18} className="h-[18px] w-[15px] shrink-0" />
            {t('שאלו את ה-AI', 'Ask the AI')}
          </button>
        )}
      </div>}
    </div>
  );
}
