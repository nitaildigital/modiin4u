'use client';
import { useEffect, useState } from 'react';
import dynamic from 'next/dynamic';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { Clipboard, Home2, SearchNormal1, Shop } from 'iconsax-react';
import type { Lang } from '@/lib/i18n';
import { ProfileTab } from './ProfileTab';

const CELL = 'grid h-14 w-full place-items-center rounded-full';

/** The glass: a link to the search page until the search itself is in, so
 *  its code does not hold up the page. */
const SearchTab = dynamic(() => import('./SearchTab').then((m) => m.SearchTab), {
  ssr: false,
  loading: () => <Link prefetch={false} href="/search/" aria-label="חיפוש" className={`${CELL} text-ink`}><SearchNormal1 aria-hidden size={26} color="currentColor" /></Link>,
});

/** The phone layout's bottom menu (the client's spec, 15 Dec): a white pill
 *  floating over the page, icons only — home, businesses, news, search,
 *  profile — the current one on light grey and bolder. Map and Municipal,
 *  which stood here before, are in the menu at the top. Its place and the
 *  room it needs are `--tabbar` and `--bars` in globals.css. */
export function MobileTabBar({ lang }: { lang: Lang }) {
  const path = decodeURIComponent(usePathname() || '/');
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  // The tapped tab lights up at once, before its page arrives; the page,
  // when it comes, decides again.
  const [tapped, setTapped] = useState<string | null>(null);
  useEffect(() => setTapped(null), [path]);
  const tabs = [
    { href: '/', label: t('בית', 'Home'), Icon: Home2, on: path === '/' },
    { href: '/business/', label: t('עסקים', 'Businesses'), Icon: Shop, on: path.startsWith('/business') || path.startsWith('/professionals') },
    { href: '/news/', label: t('חדשות', 'News'), Icon: Clipboard, on: path.startsWith('/news') || path.startsWith('/new/') },
  ];
  return (
    <>
      <div className="h-[var(--bars)] desk:hidden" aria-hidden />
      <nav className="m4u-float fixed inset-x-3.5 bottom-[max(14px,env(safe-area-inset-bottom))] z-40 mx-auto flex h-[70px] max-w-[480px] items-center gap-1 rounded-full border border-line bg-white px-2 shadow-[0_8px_28px_rgba(15,22,30,0.14)] desk:hidden" aria-label={t('תפריט תחתון', 'Bottom menu')}>
        {tabs.map(({ href, label, Icon, on: here }) => {
          const on = tapped ? tapped === href : here;
          return (
            <Link key={href} href={href} aria-label={label} aria-current={here ? 'page' : undefined} onClick={() => setTapped(href)}
              className={`${CELL} text-ink ${on ? 'bg-[#EEEFF2] [&_path]:[stroke-width:2.1]' : ''}`}>
              <Icon size={26} color="currentColor" />
            </Link>
          );
        })}
        <div className="w-full"><SearchTab lang={lang} className={`${CELL} text-ink ${!tapped && path.startsWith('/search') && !path.startsWith('/search-') ? 'bg-[#EEEFF2] [&_path]:[stroke-width:2.1]' : ''}`} /></div>
        <ProfileTab lang={lang} path={path} className={CELL} tapped={tapped} onTap={setTapped} />
      </nav>
    </>
  );
}
