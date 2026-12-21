'use client';
import { SearchNormal1 } from 'iconsax-react';
import { SearchOverlay } from '@/components/search/SearchOverlay';
import type { Lang } from '@/lib/i18n';

/** The bottom menu's glass: the same full-screen search as the home page's. */
export function SearchTab({ lang, className }: { lang: Lang; className: string }) {
  return (
    <SearchOverlay lang={lang} placeholder={lang === 'he' ? 'חיפוש במודיעין...' : 'Search in Modiin…'}
      triggerClassName={className} triggerLabel={lang === 'he' ? 'חיפוש' : 'Search'}>
      <SearchNormal1 aria-hidden size={26} color="currentColor" />
    </SearchOverlay>
  );
}
