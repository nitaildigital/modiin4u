'use client';
import { useEffect, useId, useLayoutEffect, useRef, useState, useTransition } from 'react';
import { useRouter } from 'next/navigation';
import { CloseCircle } from 'iconsax-react';
import { openChat } from '@/components/home/AskButton';
import { announce, optionId, panelModel, resultsPath, SearchPanel, Spinner, type Option } from './SearchPanel';
import { useSuggestions } from './useSuggestions';

/** The desktop search bar: results drop down under it while someone types.
 *  Arrow keys walk them, Enter opens the one chosen — or, with none chosen,
 *  the results page — and Escape closes the list, then empties the box. A
 *  plain GET form underneath, so it searches before the script has loaded.
 *
 *  [before] and [after] are what the bar draws either side of the box: the
 *  magnifier, and its button. */
export function SearchCombobox({ lang, placeholder, initial = '', className, barClassName, inputClassName, before, after }: {
  lang: 'he' | 'en'; placeholder: string; initial?: string;
  className: string; barClassName: string; inputClassName: string; before: React.ReactNode; after?: React.ReactNode;
}) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  const router = useRouter();
  const listId = useId();
  const box = useRef<HTMLDivElement>(null);
  const input = useRef<HTMLInputElement>(null);
  const [query, setQuery] = useState(initial);
  const [open, setOpen] = useState(false);
  const [active, setActive] = useState(-1);
  const [picked, setPicked] = useState<string | null>(null);
  const [going, start] = useTransition();
  const [height, setHeight] = useState(520);
  const found = useSuggestions(query, lang, open);
  const model = panelModel(found, query);

  // A new answer starts with nothing chosen, so Enter still searches.
  useEffect(() => setActive(-1), [model.data]);

  // The list stays while the chosen page is on its way, then closes (on the
  // results page the bar itself stays on screen).
  const wasGoing = useRef(false);
  useEffect(() => {
    if (wasGoing.current && !going) { setOpen(false); setPicked(null); }
    wasGoing.current = going;
  }, [going]);

  useEffect(() => {
    if (!open) return;
    const outside = (e: MouseEvent) => { if (!box.current?.contains(e.target as Node)) setOpen(false); };
    document.addEventListener('mousedown', outside);
    return () => document.removeEventListener('mousedown', outside);
  }, [open]);

  // As tall as the window has room for under the bar.
  useLayoutEffect(() => {
    if (!open) return;
    const fit = () => {
      const bottom = box.current?.getBoundingClientRect().bottom ?? 0;
      setHeight(Math.max(340, Math.min(560, window.innerHeight - bottom - 28)));
    };
    fit();
    window.addEventListener('resize', fit);
    window.addEventListener('scroll', fit, { passive: true });
    return () => { window.removeEventListener('resize', fit); window.removeEventListener('scroll', fit); };
  }, [open]);

  // On a short window the bar moves up as the typing starts, so that the
  // results are not cut off under it.
  const typing = open && !!query.trim();
  useEffect(() => {
    const r = box.current?.getBoundingClientRect();
    if (!typing || !r) return;
    const short = 560 - (window.innerHeight - r.bottom - 28);
    // Never so far that the bar goes under the header.
    const by = Math.min(short, r.top - 120);
    if (by <= 40) return;
    const still = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    window.scrollBy({ top: by, behavior: still ? 'auto' : 'smooth' });
  }, [typing]);

  useEffect(() => {
    if (active >= 0) document.getElementById(optionId(listId, active))?.scrollIntoView({ block: 'nearest' });
  }, [active, listId]);

  const go = (href: string, key: string) => {
    setPicked(key);
    start(() => router.push(href));
  };
  const choose = (o: Option) => {
    if (o.type === 'ask') { setOpen(false); void openChat(); return; }
    go(o.href, o.key);
  };
  const onPick = (e: React.MouseEvent, o: Option) => {
    // A click meant for a new tab is the browser's.
    if (e.metaKey || e.ctrlKey || e.shiftKey || e.altKey || e.button !== 0) return;
    e.preventDefault();
    choose(o);
  };

  const onKeyDown = (e: React.KeyboardEvent<HTMLInputElement>) => {
    // Enter that only finishes a word being composed is not a search.
    if (e.nativeEvent.isComposing) return;
    const n = model.options.length;
    if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
      e.preventDefault();
      if (!open) { setOpen(true); return; }
      // Past either end is the box itself again.
      const step = e.key === 'ArrowDown' ? 1 : -1;
      setActive((i) => ((i + 1 + step + n + 1) % (n + 1)) - 1);
    } else if (e.key === 'Escape') {
      e.preventDefault();
      if (open) { setOpen(false); setActive(-1); } else setQuery('');
    } else if (e.key === 'Enter' && open && active >= 0 && model.options[active]) {
      e.preventDefault();
      choose(model.options[active]);
    }
  };

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!query.trim()) { input.current?.focus(); return; }
    setOpen(false);
    go(resultsPath(query), 'all');
  };

  const busy = going || (open && found.loading && !!query.trim());

  return (
    <div ref={box} className={`relative text-start ${className}`}
      // Tabbing on to something else closes the list.
      onBlur={(e) => { if (e.relatedTarget && !box.current?.contains(e.relatedTarget as Node)) setOpen(false); }}>
      <form action="/search/" method="get" role="search" onSubmit={submit}
        className={`flex items-center focus-within:ring-4 focus-within:ring-turquoise/40 ${barClassName}`}>
        {before}
        <input ref={input} name="q" type="search" value={query} maxLength={100} placeholder={placeholder} aria-label={placeholder}
          role="combobox" aria-expanded={open} aria-controls={open ? listId : undefined} aria-autocomplete="list"
          aria-activedescendant={open && active >= 0 ? optionId(listId, active) : undefined}
          autoComplete="off" spellCheck={false} enterKeyHint="search"
          onChange={(e) => { setQuery(e.target.value); setOpen(true); setActive(-1); }}
          onFocus={() => setOpen(true)} onClick={() => setOpen(true)} onKeyDown={onKeyDown}
          className={`min-w-0 flex-1 bg-transparent outline-none [&::-webkit-search-cancel-button]:hidden ${inputClassName}`} />
        <span className="flex w-5 shrink-0 justify-center text-midblue">{busy && <Spinner />}</span>
        {query && (
          <button type="button" aria-label={t('ניקוי', 'Clear')} className="me-1 flex size-10 shrink-0 items-center justify-center text-[#6D6D6D] hover:text-ink"
            onClick={() => { setQuery(''); setOpen(true); input.current?.focus(); }}>
            <CloseCircle aria-hidden size={20} color="currentColor" />
          </button>
        )}
        {/* The bar's own button has its own work: the list gets out of its way. */}
        {after && <span className="contents" onClick={() => setOpen(false)}>{after}</span>}
      </form>
      {open && (
        <div style={{ maxHeight: height }}
          className="absolute inset-x-0 top-full z-40 mt-3 flex flex-col overflow-hidden rounded-3xl border border-line bg-white shadow-[0_18px_48px_rgba(1,10,54,0.22)]">
          <SearchPanel found={found} model={model} lang={lang} listId={listId}
            active={active} setActive={setActive} onPick={onPick} pending={going ? picked : null} />
        </div>
      )}
      <p role="status" className="sr-only">{open ? announce(found, model, lang) : ''}</p>
    </div>
  );
}
