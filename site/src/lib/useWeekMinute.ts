'use client';
import { useSyncExternalStore } from 'react';
import { weekMinute } from './hours';

// The minute of the week in Modi'in, one clock for every card on the page.
// Worked out in the browser: the server's page is cached, and nginx may
// serve a copy made hours earlier, so "open now" written into it went stale.

let now: number | null = null;
let timer: ReturnType<typeof setInterval> | null = null;
const listeners = new Set<() => void>();

const tick = () => {
  const next = weekMinute();
  if (next === now) return;
  now = next;
  listeners.forEach((l) => l());
};
// A phone stops the timers of a page in the background.
const shown = () => { if (!document.hidden) tick(); };

function subscribe(listener: () => void) {
  listeners.add(listener);
  if (!timer) {
    now = weekMinute();
    timer = setInterval(tick, 20_000);
    document.addEventListener('visibilitychange', shown);
  }
  return () => {
    listeners.delete(listener);
    if (listeners.size || !timer) return;
    clearInterval(timer);
    timer = null;
    document.removeEventListener('visibilitychange', shown);
  };
}

/** Null on the server and until the page is live. */
export const useWeekMinute = () => useSyncExternalStore(subscribe, () => now, () => null);
