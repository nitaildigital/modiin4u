'use client';
import { useEffect, useRef, type RefObject } from 'react';
import { trackImpressions } from '@/components/business/stats';

/** Counts the cards under [box] as they are seen: each `data-biz` once per
 *  visit to the page, when half of it is on the screen. Sent together, a few
 *  seconds apart and as the page is left, not one request per card.
 *  [drawn] turns false while the box is off the page (a filter that matches
 *  nothing), so that it is watched again once back. */
export function useImpressions(box: RefObject<HTMLElement | null>, drawn: boolean) {
  const counted = useRef(new Set<string>());
  useEffect(() => {
    const el = box.current;
    if (!el || typeof IntersectionObserver === 'undefined') return;
    let waiting: string[] = [];
    const send = () => { if (waiting.length) trackImpressions(waiting.splice(0, 100)); };
    const watch = new IntersectionObserver((seen) => {
      for (const e of seen) {
        if (!e.isIntersecting) continue;
        watch.unobserve(e.target);
        const id = (e.target as HTMLElement).dataset.biz;
        if (!id || counted.current.has(id)) continue;
        counted.current.add(id);
        waiting.push(id);
      }
    }, { threshold: 0.5 });
    // The cards a filter hides are watched too: they count once shown.
    el.querySelectorAll('[data-biz]').forEach((card) => watch.observe(card));
    const timer = setInterval(send, 4000);
    const left = () => { if (document.hidden) send(); };
    document.addEventListener('visibilitychange', left);
    return () => {
      watch.disconnect();
      clearInterval(timer);
      document.removeEventListener('visibilitychange', left);
      send();
      waiting = [];
    };
  }, [box, drawn]);
}
