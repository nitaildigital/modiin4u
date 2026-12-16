'use client';
import { useCallback, useEffect, useState } from 'react';

/** Something that covers a phone's screen, which Back closes instead of
 *  leaving the page. [mark] names its entry in the history; "Close" goes
 *  back through it, so that none is left behind. */
export function useBackToClose(mark: string): { open: boolean; show: () => void; close: () => void } {
  const [open, setOpen] = useState(false);
  const here = useCallback(() => !!(window.history.state as Record<string, unknown> | null)?.[mark], [mark]);
  useEffect(() => {
    const moved = () => setOpen(here());
    window.addEventListener('popstate', moved);
    return () => window.removeEventListener('popstate', moved);
  }, [here]);
  const show = useCallback(() => { window.history.pushState({ [mark]: true }, ''); setOpen(true); }, [mark]);
  const close = useCallback(() => { if (here()) window.history.back(); else setOpen(false); }, [here]);
  return { open, show, close };
}
