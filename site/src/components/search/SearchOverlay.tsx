'use client';
import { useCallback, useEffect, useId, useRef, useState, useTransition } from 'react';
import { usePathname, useRouter } from 'next/navigation';
import { ArrowLeft, ArrowRight, CloseCircle } from 'iconsax-react';
import { openChat } from '@/components/home/AskButton';
import { announce, optionId, panelModel, resultsPath, SearchPanel, Spinner, type Option } from './SearchPanel';
import { useSuggestions } from './useSuggestions';

/** Where the open search is noted in the browser's history, with its words:
 *  Back then closes it, and Back from a result opens it again as it was. */
const MARK = 'm4uSearch';
const saved = (): string | null => {
  const q = (window.history.state as Record<string, unknown> | null)?.[MARK];
  return typeof q === 'string' ? q : null;
};
const PHONE = '(max-width: 1099.98px)';

/** The phone's search: tapping [children] fills the screen with a box and
 *  its results, the keyboard already up. A modal <dialog>, so the page behind
 *  cannot be reached until it is closed. */
export function SearchOverlay({ lang, placeholder, initial = '', triggerClassName, triggerLabel, children }: {
  lang: 'he' | 'en'; placeholder: string; initial?: string;
  triggerClassName: string; triggerLabel?: string; children: React.ReactNode;
}) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  const router = useRouter();
  const path = usePathname();
  const listId = useId();
  const dialog = useRef<HTMLDialogElement>(null);
  const input = useRef<HTMLInputElement>(null);
  const list = useRef<HTMLDivElement>(null);
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState(initial);
  const [active, setActive] = useState(-1);
  const [picked, setPicked] = useState<string | null>(null);
  const [going, start] = useTransition();
  const found = useSuggestions(query, lang, open);
  const model = panelModel(found, query, true);

  const reveal = useCallback((words: string) => {
    const d = dialog.current;
    // One at a time: the page's own box and the bottom menu's both hear Back.
    if (!d || d.open || document.querySelector('dialog[data-search][open]')) return;
    setQuery(words);
    setOpen(true);
    d.showModal();
  }, []);
  const hide = useCallback(() => {
    if (dialog.current?.open) dialog.current.close();
    setOpen(false);
    setPicked(null);
  }, []);

  const show = () => {
    reveal(query);
    // In the same tap, or an iPhone does not bring the keyboard up.
    input.current?.focus();
    window.history.pushState({ [MARK]: query }, '');
  };
  /** Closes it the way Back does, leaving no entry behind. */
  const dismiss = useCallback(() => { if (saved() !== null) window.history.back(); else hide(); }, [hide]);

  useEffect(() => {
    const moved = () => {
      const words = saved();
      if (words === null) hide();
      else if (window.matchMedia(PHONE).matches) reveal(words);
    };
    // Come back to with Back: the results as they were, the keyboard down
    // so that they can be read.
    const words = saved();
    if (words !== null && window.matchMedia(PHONE).matches) {
      reveal(words);
      (document.activeElement as HTMLElement | null)?.blur();
    }
    window.addEventListener('popstate', moved);
    return () => window.removeEventListener('popstate', moved);
  }, [reveal, hide]);

  // The page behind stays where it is, and the screen shrinks with the
  // keyboard: the results and the buttons under them stay above it.
  useEffect(() => {
    const d = dialog.current;
    if (!open || !d) return;
    const root = document.documentElement;
    const before = root.style.overflow;
    root.style.overflow = 'hidden';
    const view = window.visualViewport;
    const fit = () => {
      if (!view) return;
      d.style.height = `${view.height}px`;
      d.style.top = `${view.offsetTop}px`;
    };
    fit();
    view?.addEventListener('resize', fit);
    view?.addEventListener('scroll', fit);
    // A tablet turned to the desktop layout has the dropdown instead.
    const phone = window.matchMedia(PHONE);
    const widened = () => { if (!phone.matches) dismiss(); };
    phone.addEventListener('change', widened);
    return () => {
      root.style.overflow = before;
      view?.removeEventListener('resize', fit);
      view?.removeEventListener('scroll', fit);
      phone.removeEventListener('change', widened);
      d.style.height = '';
      d.style.top = '';
    };
  }, [open, dismiss]);

  useEffect(() => {
    setActive(-1);
    if (list.current) list.current.scrollTop = 0;
  }, [model.data]);

  // The words noted with the history entry once the typing rests, so that a
  // reload brings them back too. Not on every letter: Safari refuses more
  // than a hundred of these in half a minute.
  useEffect(() => {
    if (!open) return;
    const rest = window.setTimeout(() => {
      const noted = saved();
      if (noted !== null && noted !== query) window.history.replaceState({ [MARK]: query }, '');
    }, 600);
    return () => window.clearTimeout(rest);
  }, [open, query]);

  useEffect(() => {
    if (active >= 0) document.getElementById(optionId(listId, active))?.scrollIntoView({ block: 'nearest' });
  }, [active, listId]);

  // It stays, a spinner on what was tapped, until the page has arrived (the
  // dialog covers the site's own progress bar).
  const wasGoing = useRef(false);
  useEffect(() => {
    if (wasGoing.current && !going) hide();
    wasGoing.current = going;
  }, [going, hide]);

  const go = (href: string, key: string) => {
    setPicked(key);
    input.current?.blur();
    // The words go with this entry, for Back to return to.
    window.history.replaceState({ [MARK]: query }, '');
    // From the results page, new results take the open search's place in the
    // history, so Back goes to the results before.
    const again = key === 'all' && path.startsWith('/search');
    start(() => (again ? router.replace(href) : router.push(href)));
  };
  const choose = (o: Option) => {
    if (o.type === 'ask') { dismiss(); void openChat(); return; }
    go(o.href, o.key);
  };
  const onPick = (e: React.MouseEvent, o: Option) => {
    if (e.metaKey || e.ctrlKey || e.shiftKey || e.altKey || e.button !== 0) return;
    e.preventDefault();
    choose(o);
  };

  const onKeyDown = (e: React.KeyboardEvent<HTMLInputElement>) => {
    if (e.nativeEvent.isComposing) return;
    const n = model.options.length;
    if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
      e.preventDefault();
      const step = e.key === 'ArrowDown' ? 1 : -1;
      setActive((i) => ((i + 1 + step + n + 1) % (n + 1)) - 1);
    } else if (e.key === 'Enter' && active >= 0 && model.options[active]) {
      e.preventDefault();
      choose(model.options[active]);
    }
  };

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    if (query.trim()) go(resultsPath(query), 'all');
  };

  const Back = lang === 'he' ? ArrowRight : ArrowLeft;

  return (
    <>
      <button type="button" onClick={show} aria-label={triggerLabel} aria-haspopup="dialog" className={triggerClassName}>
        {children}
      </button>
      <dialog ref={dialog} data-search aria-label={t('חיפוש', 'Search')}
        onCancel={(e) => { e.preventDefault(); dismiss(); }}
        // Closed by the browser itself (a second Escape or back gesture).
        onClose={() => { if (open) { hide(); if (saved() !== null) window.history.back(); } }}
        className="fixed inset-x-0 top-0 h-dvh max-h-none w-full max-w-none bg-white text-ink desk:hidden">
        <div className="flex h-full flex-col">
          <form action="/search/" method="get" role="search" onSubmit={submit}
            className="flex shrink-0 items-center gap-1 border-b border-line py-2 pe-3 ps-1 pt-[calc(8px+env(safe-area-inset-top))]">
            <button type="button" onClick={dismiss} aria-label={t('חזרה', 'Back')} className="flex size-11 shrink-0 items-center justify-center text-midblue">
              <Back size={24} color="currentColor" />
            </button>
            <div className="flex h-12 min-w-0 flex-1 items-center rounded-full bg-section ps-4 focus-within:ring-2 focus-within:ring-turquoise">
              {/* 16px: anything smaller and an iPhone zooms into the box. */}
              <input ref={input} name="q" type="search" value={query} maxLength={100} placeholder={placeholder} aria-label={placeholder}
                role="combobox" aria-expanded={open} aria-controls={open ? listId : undefined} aria-autocomplete="list"
                aria-activedescendant={open && active >= 0 ? optionId(listId, active) : undefined}
                autoComplete="off" spellCheck={false} enterKeyHint="search"
                onChange={(e) => { setQuery(e.target.value); setActive(-1); }} onKeyDown={onKeyDown}
                className="h-full min-w-0 flex-1 bg-transparent text-base outline-none placeholder:text-gray-meta [&::-webkit-search-cancel-button]:hidden" />
              <span className="flex w-5 shrink-0 justify-center text-midblue">{open && (going || (found.loading && !!query.trim())) && <Spinner />}</span>
              {query ? (
                <button type="button" aria-label={t('ניקוי', 'Clear')} className="flex size-11 shrink-0 items-center justify-center text-[#6D6D6D]"
                  onClick={() => { setQuery(''); input.current?.focus(); }}>
                  <CloseCircle aria-hidden size={20} color="currentColor" />
                </button>
              ) : <span className="w-3 shrink-0" />}
            </div>
          </form>
          {open && (
            <div className="flex min-h-0 flex-1 flex-col pb-[env(safe-area-inset-bottom)]">
              <SearchPanel found={found} model={model} lang={lang} listId={listId}
                active={active} setActive={setActive} onPick={onPick} pending={going ? picked : null}
                // Reading the results: the keyboard goes down out of the way.
                scrollRef={list} onScrolled={() => input.current?.blur()} />
            </div>
          )}
          <p role="status" className="sr-only">{open ? announce(found, model, lang) : ''}</p>
        </div>
      </dialog>
    </>
  );
}
