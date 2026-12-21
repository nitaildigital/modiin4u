import Link from 'next/link';
import { ArrowLeft2, Export, Location } from 'iconsax-react';
import type { Lang } from '@/lib/i18n';
import { href } from '@/lib/seo';
import { SITE_URL } from '@/lib/config';
import { formatDate } from '@/lib/params';
import { ownPhoto } from '@/lib/photos';
import { localName } from '@/lib/data/business';
import type { Recommendation } from '@/lib/data/recommendations';
import { AppAction } from '@/components/engage/GetApp';
import { ShareMenu } from '@/components/events/ShareMenu';
import { ReadMore } from '@/components/ui/ReadMore';

/** A recommendation's own address — the one the app shares. */
export const postPath = (id: string) => `/recommendations/?post=${id}`;

/** The tagged place or event and its page; null where the row behind it is
 *  gone or not public. */
export function postPlace(p: Recommendation, lang: Lang): { name: string; path: string } | null {
  if (p.businesses) {
    return { name: localName(p.businesses.name, p.businesses.name_en, lang), path: href(`/business/${p.businesses.slug || p.business_id}/`) };
  }
  return p.events ? { name: p.events.title, path: href(`/event/${p.event_id}/`) } : null;
}

export function PostCard({ post, lang, highlighted = false }: { post: Recommendation; lang: Lang; highlighted?: boolean }) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  const author = post.author_name?.trim() || t('תושב', 'Resident');
  const place = postPlace(post, lang);
  const hood = post.neighborhoods ? localName(post.neighborhoods.name, post.neighborhoods.name_en, lang) : '';
  const photos = post.photos ?? [];
  const title = post.title?.trim();
  const meToo = post.me_too_count ?? 0;
  const body = <p dir="auto" className="whitespace-pre-line break-words text-[15px] leading-[1.6] text-[#3D3D3D]">{post.body}</p>;
  return (
    <article id={`post-${post.id}`} className={`rounded-xl border bg-white p-4 desk:p-5 ${highlighted ? 'border-turquoise ring-2 ring-turquoise/40' : 'border-line'}`}>
      <header className="flex items-center gap-3">
        {post.author_avatar_url
          ? <img src={ownPhoto(post.author_avatar_url, 200) ?? post.author_avatar_url} alt="" loading="lazy" className="size-10 shrink-0 rounded-full object-cover" />
          : <span aria-hidden className="grid size-10 shrink-0 place-items-center rounded-full bg-[#E8EEF7] text-base font-semibold text-midblue">{[...author][0]}</span>}
        <span className="min-w-0 flex-1">
          <span dir="auto" className={`block truncate text-sm font-semibold text-ink ${lang === 'he' ? 'text-right' : 'text-left'}`}>{author}</span>
          {post.approved_at && <time dateTime={post.approved_at} className="block text-xs text-gray-meta">{formatDate(post.approved_at, lang)}</time>}
        </span>
      </header>

      {(place || hood) && (
        <p className="mt-3 flex flex-wrap items-center gap-x-3 text-sm">
          {place && (
            <Link prefetch={false} href={place.path} className="flex min-h-9 min-w-0 items-center gap-1 font-semibold text-midblue hover:underline">
              <span dir="auto" className="truncate">{place.name}</span>
              <ArrowLeft2 aria-hidden size={14} color="currentColor" className="shrink-0 ltr:-scale-x-100" />
            </Link>
          )}
          {hood && <span className="flex items-center gap-1 text-gray-text"><Location aria-hidden size={15} color="currentColor" />{hood}</span>}
        </p>
      )}

      {title && <h2 dir="auto" className="mt-2 break-words text-base font-semibold text-black">{title}</h2>}
      {/* The one the reader was sent to is open already. */}
      <div className="mt-2">
        {highlighted ? body : <ReadMore more={t('עוד', 'More')} less={t('פחות', 'Less')}><div>{body}</div></ReadMore>}
      </div>

      {photos.length > 0 && (
        <ul className={`mt-3 grid gap-1.5 ${photos.length === 1 ? 'grid-cols-1' : photos.length === 2 || photos.length === 4 ? 'grid-cols-2' : 'grid-cols-3'}`}>
          {photos.map((url, i) => (
            <li key={url}>
              <a href={ownPhoto(url, 1600) ?? url} target="_blank" rel="noopener" aria-label={t(`תמונה ${i + 1}`, `Photo ${i + 1}`)}>
                <img src={ownPhoto(url, photos.length === 1 ? 800 : 400) ?? url} alt="" loading="lazy"
                  className={`w-full rounded-lg bg-section object-cover ${photos.length === 1 ? 'max-h-[420px]' : 'aspect-square'}`} />
              </a>
            </li>
          ))}
        </ul>
      )}

      <footer className="mt-3 flex items-center gap-3 border-t border-line pt-3">
        {/* "Me too" is the app's; a count is shown only when there is one. */}
        <AppAction className="flex h-11 items-center gap-1.5 rounded-full border border-line px-4 text-sm font-medium text-ink">
          {t('גם אני', 'Me too')}{meToo > 0 && <span className="font-semibold">{meToo}</span>}
        </AppAction>
        <span className="flex-1" />
        <ShareMenu url={SITE_URL + href('/recommendations/') + `?post=${post.id}`} title={title || place?.name || t('המלצה של תושב', "A resident's recommendation")}
          lang={lang} align="end" className="flex h-11 items-center gap-2 px-2 text-sm font-medium text-midblue">
          <Export aria-hidden size={18} color="currentColor" />{t('שיתוף', 'Share')}
        </ShareMenu>
      </footer>
    </article>
  );
}
