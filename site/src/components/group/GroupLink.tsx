'use client';
import type { ReactNode } from 'react';

/** The strip's link. It is in the page as the server sends it; the script
 *  only adds the count of taps (GA4's `join_fb_group`), and the link works
 *  without it. */
export function GroupLink({ url, placement, label, children }: {
  url: string; placement: 'article' | 'business'; label: string; children: ReactNode;
}) {
  return (
    <a href={url} target="_blank" rel="noopener" aria-label={label} data-placement={placement} className="m4u-gstrip"
      onClick={() => {
        const gtag = (window as unknown as { gtag?: (...a: unknown[]) => void }).gtag;
        gtag?.('event', 'join_fb_group', { placement, page_path: location.pathname });
      }}>
      {children}
    </a>
  );
}
