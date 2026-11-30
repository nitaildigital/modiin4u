'use client';
import { useCallback, useEffect, useRef, useState } from 'react';
import type { Suggestions } from '@/lib/data/search';
import { longEnough } from '@/lib/search-match';

/** How long after the last letter the search is asked. */
const WAIT = 150;
/** An answer is reused this long, so that rubbing out a letter is instant. */
const KEPT = 60_000;
const GIVE_UP = 10_000;

export type Found = {
  /** The newest answer, which may still be the one before the last letter. */
  data: Suggestions | null;
  loading: boolean;
  failed: boolean;
  retry: () => void;
};

/** What is asked for [query]: nothing narrower than two letters. */
export const asked = (query: string) => (longEnough(query.trim()) ? query.trim() : '');

/** The suggestions for what is typed, while [on]. Each new letter drops the
 *  request before it, so an old answer never lands over a newer one. */
export function useSuggestions(query: string, lang: 'he' | 'en', on: boolean): Found {
  const [state, setState] = useState<Omit<Found, 'retry'>>({ data: null, loading: false, failed: false });
  const [again, setAgain] = useState(0);
  const held = useRef(new Map<string, { data: Suggestions; at: number }>());
  const q = asked(query);

  useEffect(() => {
    if (!on) return;
    const key = `${lang}:${q}`;
    const have = held.current.get(key);
    if (have && Date.now() - have.at < KEPT) {
      setState({ data: have.data, loading: false, failed: false });
      return;
    }
    const stop = new AbortController();
    let giveUp: number | undefined;
    setState((s) => ({ data: s.data, loading: true, failed: false }));
    const wait = window.setTimeout(async () => {
      let late = false;
      giveUp = window.setTimeout(() => { late = true; stop.abort(); }, GIVE_UP);
      try {
        const res = await fetch(`/api/search/?q=${encodeURIComponent(q)}&lang=${lang}`, { signal: stop.signal });
        if (!res.ok) throw new Error(String(res.status));
        const data = (await res.json()) as Suggestions;
        held.current.set(key, { data, at: Date.now() });
        setState({ data, loading: false, failed: false });
      } catch {
        if (!stop.signal.aborted || late) setState({ data: null, loading: false, failed: true });
      } finally {
        window.clearTimeout(giveUp);
      }
    }, q ? WAIT : 0);
    return () => {
      window.clearTimeout(wait);
      window.clearTimeout(giveUp);
      stop.abort();
    };
  }, [q, lang, on, again]);

  const retry = useCallback(() => setAgain((n) => n + 1), []);
  return { ...state, retry };
}
