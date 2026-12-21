import { Like1, MessageText1 } from 'iconsax-react';
import { formatDate } from '@/lib/params';
import { tr, type Lang } from '@/lib/i18n';
import type { Comment } from '@/lib/data/articles';
import { AppAction, GetAppProvider } from '@/components/engage/GetApp';
import { CommentForm } from './CommentForm';

type Likes = Record<string, { likes: number; helpful: number }>;

/** The comments under a story: the newest, the rest behind "all the
 *  comments", and the line to write in, which is always there (the client's
 *  spec, 15 Dec). With none, the line alone. Answering a comment and liking
 *  it are the app's, so one written here, which the app does not show,
 *  carries neither. */
export function Comments({ articleId, comments, likes, stores, lang }: {
  articleId: string; comments: Comment[]; likes: Likes; stores: { ios: string | null; android: string | null }; lang: Lang;
}) {
  const t = tr(lang);
  // They come oldest first, as the replies under each are read.
  const own = comments.filter((c) => !c.parent_id).reverse();
  const [latest, ...rest] = own;
  const row = (c: Comment) => <CommentRow key={c.id} c={c} replies={comments.filter((r) => r.parent_id === c.id)} likes={likes} lang={lang} />;
  return (
    <GetAppProvider he={lang === 'he'} ios={stores.ios} android={stores.android}>
      <section id="comments" className="max-w-[796px] scroll-mt-20">
        <h2 className="mb-4 text-lg font-semibold text-ink">{t('תגובות', 'Comments')}{comments.length > 0 && ` · ${comments.length}`}</h2>
        {latest && <ul className="mb-4">{row(latest)}</ul>}
        {rest.length > 0 && (
          <details className="group mb-4">
            <summary className="flex min-h-11 w-fit cursor-pointer list-none items-center text-sm font-medium text-midblue underline group-open:hidden [&::-webkit-details-marker]:hidden">
              {t(`כל התגובות (${comments.length})`, `All comments (${comments.length})`)}
            </summary>
            <ul className="flex flex-col gap-4">{rest.map(row)}</ul>
          </details>
        )}
        <CommentForm articleId={articleId} lang={lang} />
      </section>
    </GetAppProvider>
  );
}

function CommentRow({ c, replies, likes, lang }: { c: Comment; replies: Comment[]; likes: Likes; lang: Lang }) {
  const t = tr(lang);
  const like = (id: string, size: number) => (
    <AppAction label={t('לייק', 'Like')} className="flex min-h-[44px] min-w-[44px] items-center gap-1.5 text-sm font-medium text-[#6D6D6D]">
      <Like1 aria-hidden size={size} color="#6D6D6D" />{(likes[id]?.likes ?? 0) > 0 && likes[id].likes}
    </AppAction>
  );
  return (
    <li className="rounded-xl bg-section p-4">
      <p className="text-sm font-semibold"><bdi>{c.author_name || t('תושב/ת', 'Resident')}</bdi> · <span className="font-normal text-gray-meta">{formatDate(c.created_at, lang)}</span></p>
      <p dir="auto" className="mt-1 whitespace-pre-line break-words text-start text-[15px]">{c.body}</p>
      {c.entity_type === 'article' && (
        <div className="flex items-center gap-5">
          {like(c.id, 18)}
          <AppAction className="flex min-h-[44px] items-center gap-1.5 text-sm font-medium text-midblue"><MessageText1 aria-hidden size={18} color="#123A72" />{t('הגבה', 'Reply')}</AppAction>
        </div>
      )}
      {replies.map((r) => (
        <div key={r.id} className="ms-6 mt-3 border-s-2 border-line ps-3">
          <p className="text-sm font-semibold"><bdi>{r.author_name || t('תושב/ת', 'Resident')}</bdi></p>
          <p dir="auto" className="whitespace-pre-line break-words text-start text-[15px]">{r.body}</p>
          {like(r.id, 16)}
        </div>
      ))}
    </li>
  );
}
