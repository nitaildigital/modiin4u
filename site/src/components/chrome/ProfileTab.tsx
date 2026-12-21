'use client';
import { useEffect, useState } from 'react';
import Link from 'next/link';
import { Profile } from 'iconsax-react';
import type { Lang } from '@/lib/i18n';
import { useHeaderSession } from '@/lib/header-session';
import { ownPhoto } from '@/lib/photos';

const PAGES = ['/my-activity', '/signin', '/messages', '/urban-profile', '/saved', '/notifications'];

/** The bottom menu's last tab: the signed-in resident's photo and their
 *  activity; a plain figure and the sign-in page for everyone else. */
export function ProfileTab({ lang, path, className, tapped, onTap }: {
  lang: Lang; path: string; className: string; tapped: string | null; onTap: (href: string) => void;
}) {
  const { session } = useHeaderSession();
  const uid = session?.user.id ?? null;
  const [photo, setPhoto] = useState<string | null>(null);
  useEffect(() => {
    if (!uid) { setPhoto(null); return; }
    let alive = true;
    // Read once per browser tab: this bar is on every page.
    const key = `modiin4u-avatar:${uid}`;
    void (async () => {
      try {
        const kept = sessionStorage.getItem(key);
        if (kept !== null) { setPhoto(kept || null); return; }
      } catch {}
      const { sessionDb } = await import('@/lib/session');
      const { data, error } = await sessionDb().from('profiles').select('avatar_url').eq('id', uid).maybeSingle();
      if (error) return;
      const url = (data?.avatar_url as string | null)?.trim() || '';
      try { sessionStorage.setItem(key, url); } catch {}
      if (alive) setPhoto(url || null);
    })();
    return () => { alive = false; };
  }, [uid]);
  const href = uid ? '/my-activity/' : '/signin/';
  const here = PAGES.some((p) => path.startsWith(p));
  const on = tapped ? tapped === href : here;
  return (
    <Link prefetch={false} href={href} aria-label={uid ? (lang === 'he' ? 'הפרופיל שלי' : 'My profile') : (lang === 'he' ? 'התחברות' : 'Sign in')}
      aria-current={here ? 'page' : undefined} onClick={() => onTap(href)}
      className={`${className} text-ink ${on ? 'bg-[#EEEFF2] [&_path]:[stroke-width:2.1]' : ''}`}>
      {photo
        ? <img src={ownPhoto(photo, 64) ?? photo} alt="" width={32} height={32} className="size-8 rounded-full border border-line object-cover" onError={() => setPhoto(null)} />
        : <Profile aria-hidden size={26} color="currentColor" />}
    </Link>
  );
}
