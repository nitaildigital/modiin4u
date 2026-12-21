import Link from 'next/link';
import { Shop } from 'iconsax-react';
import type { Lang } from '@/lib/i18n';
import type { Mentioned } from '@/lib/data/articles';
import { href } from '@/lib/seo';
import { spansOf } from '@/lib/hours';
import { ownPhoto } from '@/lib/photos';
import { LiveStatus } from '@/components/business/OpenStatus';

/** A business the story mentions, as the editor chose it: its logo, its
 *  name, whether it is open, and its page (the client's spec, 15 Dec). */
export function Mention({ b, lang }: { b: Mentioned; lang: Lang }) {
  const he = lang === 'he';
  const image = b.logo_url || b.cover_url;
  return (
    <Link prefetch={false} href={href(`/business/${b.slug || b.id}/`)} className="my-6 flex max-w-[640px] items-center gap-3 rounded-xl border border-line bg-white p-3 hover:border-midblue">
      <span className="grid size-14 shrink-0 place-items-center overflow-hidden rounded-lg border border-line bg-white">
        {image ? <img src={ownPhoto(image, 200) ?? image} alt="" loading="lazy" className={`size-full ${b.logo_url ? 'object-contain' : 'object-cover'}`} /> : <Shop aria-hidden size={24} color="#123A72" />}
      </span>
      <span className={`min-w-0 flex-1 ${he ? 'text-right' : 'text-left'}`}>
        <span className="block text-xs text-[#5F5E5A]">{he ? 'מוזכר בכתבה' : 'Mentioned in this story'}</span>
        <span dir="auto" className={`mt-0.5 block truncate text-base font-semibold text-ink ${he ? 'text-right' : 'text-left'}`}>{(!he && b.name_en) || b.name}</span>
        <LiveStatus hours={spansOf(b)} lang={lang} className="max-w-full text-[13px]" />
      </span>
      <span className="shrink-0 text-sm font-medium text-midblue underline">{he ? 'לעמוד' : 'View'}</span>
    </Link>
  );
}
