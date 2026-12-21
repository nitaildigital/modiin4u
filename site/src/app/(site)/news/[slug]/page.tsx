import type { Metadata } from 'next';
import Link from 'next/link';
import { notFound } from 'next/navigation';
import { ArrowLeft, Calendar, Clock, Eye } from 'iconsax-react';
import { getLang, tr } from '@/lib/i18n';
import { slugParam, formatDate, formatTime } from '@/lib/params';
import { pageMetadata, plain, organization, breadcrumb, href, SITE_NAME, SUFFIX } from '@/lib/seo';
import { SITE_URL } from '@/lib/config';
import {
  articleBySlug, articleComments, articleReactions, categoriesOf, categoryName, mentionedBusinesses, pollResults, relatedArticles,
} from '@/lib/data/articles';
import { reactionCounts } from '@/lib/data/business';
import { storeLinks } from '@/lib/data/steps';
import { articleBanner, articleBannerDefaults, banners } from '@/lib/data/banners';
import { JsonLd } from '@/components/JsonLd';
import { BannerImage } from '@/components/ui/Banner';
import { ShareBar } from '@/components/ui/ShareBar';
import { ArticleView } from '@/components/news/ArticleView';
import { ownPhoto, ownPhotoSet } from '@/lib/photos';
import { authorOf } from '@/lib/data/authors';
import { imageSize } from '@/lib/data/image-sizes';
import { faqFromHtml, faqPage } from '@/lib/faq';
import { groupMembers } from '@/lib/data/facebook-group';
import { GroupStrip } from '@/components/group/GroupStrip';
import { SponsoredPill } from '@/components/businesses/BizPills';
import { ArticleBar, Engage, PollCard, ReactionRow, ReadingProgress } from '@/components/news/Engage';
import { Comments } from '@/components/news/Comments';
import { Mention } from '@/components/news/Mention';
import { layStory, readingMinutes } from '@/lib/story';

/** The story about the Facebook group itself, which has no strip to join it. */
const GROUP_STORY = 'modiin-modiinim-facebook-group';

/** The views are shown from here up: "2 views" speaks against a story (the
 *  client, 15 Dec). */
const VIEWS_FROM = 100;

type Props = { params: Promise<{ slug: string }> };

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const slug = slugParam((await params).slug);
  const a = await articleBySlug(slug);
  if (!a) return {};
  const image = a.og_image || a.featured_image;
  return pageMetadata({
    path: `/news/${slug}/`,
    title: a.seo_title || (a.title + SUFFIX),
    description: a.meta_description || plain(a.excerpt || a.body, 160),
    image,
    imageSize: await imageSize(image),
    type: 'article',
    noindex: !!a.noindex,
    canonical: a.canonical_url,
    publishedTime: a.published_at,
    modifiedTime: a.updated_at,
    ogTitle: a.og_title,
    ogDescription: a.og_description,
    keywords: a.meta_keywords,
  });
}

/** An article (web_article_screen.dart): the picture beside a grey card with
 *  the category, the headline and the date; under them the share bar and the
 *  story, and the related news and a banner in the side column. */
export default async function ArticlePage({ params }: Props) {
  const slug = slugParam((await params).slug);
  const a = await articleBySlug(slug);
  if (!a) notFound();
  const lang = await getLang();
  const t = tr(lang);
  const path = `/news/${slug}/`;
  const image = a.featured_image || a.og_image;
  const [cats, comments, side, defaults, stores, author, size, members] = await Promise.all([
    categoriesOf('article', a.id), articleComments(a.id), banners('NEWS_SIDEBAR'), articleBannerDefaults(), storeLinks(),
    authorOf(a.author_id), imageSize(image), groupMembers(),
  ]);
  const [likes, counts, votes, mentioned] = await Promise.all([
    reactionCounts('comment', comments.map((c) => c.id)), articleReactions(a.id), a.poll ? pollResults(a.id) : {}, mentionedBusinesses(a.id),
  ]);
  const related = await relatedArticles(a.id, cats.map((c) => c.id), 4);
  const cat = cats[0];
  const authorPath = author ? `/author/${author.slug}/` : null;
  // The last update beside the date it was published, once it falls on a
  // later day (the client, 10 Dec; the About page promises it).
  const updated = a.updated_at && a.published_at && a.updated_at > a.published_at
    && formatDate(a.updated_at, lang) !== formatDate(a.published_at, lang) ? a.updated_at : null;
  const faq = faqPage(faqFromHtml(a.body));
  const views = a.view_count ?? 0;
  const points = (a.key_points ?? []).map((p) => p.trim()).filter(Boolean);
  // The story's three banners — its start, middle and end (the client, 4 Nov):
  // the article's own from its editor, or else the defaults set in Articles.
  const ad = t('פרסומת', 'Advertisement');
  const top = articleBanner(a.banners, defaults, 'top', ad);
  const middle = articleBanner(a.banners, defaults, 'middle', ad);
  const end = articleBanner(a.banners, defaults, 'end', ad);
  // The page's one H1 is the headline: a heading the story's own text opens
  // with an h1 is set as an h2.
  const story = storyPhotos((a.body ?? '').replace(/<(\/?)h1(\s|>)/gi, '<$1h2$2'));
  const parts = layStory(story, { top: !!top, middle: !!middle }, mentioned.map((m) => ({ id: m.id, names: [m.name, m.name_en ?? ''] })));
  const minutes = readingMinutes(story);
  const url = SITE_URL + href(path);
  const share = <ShareBar url={url} title={a.title} lang={lang} views={views >= VIEWS_FROM ? views : 0} shares={a.share_count ?? 0} />;

  return (
    <Engage articleId={a.id} counts={counts} lang={lang}>
    <article className="wrap py-8 desk:py-15">
      <ReadingProgress of="story" />
      <ArticleView id={a.id} />
      <JsonLd data={[
        {
          '@context': 'https://schema.org', '@type': 'NewsArticle', headline: a.title.slice(0, 110),
          mainEntityOfPage: SITE_URL + href(path), publisher: organization(),
          // The author the panel names, with their page (the client, 10
          // Dec) — the newsroom, an organization, when it names none. It
          // was the picture's credit ("תמונה: …"), which named no writer.
          author: !author ? organization()
            : author.is_default ? { ...organization(), url: SITE_URL + href(authorPath!) }
              : { '@type': 'Person', name: author.name, url: SITE_URL + href(authorPath!), ...(author.role ? { jobTitle: author.role } : {}) },
          ...(a.published_at ? { datePublished: a.published_at } : {}),
          ...(a.updated_at ? { dateModified: a.updated_at } : {}),
          // The original, with its size where it was measured: Discover
          // shows a story large only with a picture 1200 px wide or more.
          ...(image ? { image: [size ? { '@type': 'ImageObject', url: image, width: size.width, height: size.height } : image] } : {}),
        },
        breadcrumb([[SITE_NAME, '/'], ['חדשות', '/news/'], [a.title, path]]),
        ...(faq ? [faq] : []),
      ]} />

      {/* The picture and the headline card. On a phone it is drawn as the
          app's article page (article_screen.dart), as the client asked (23
          Oct): the photo across the screen with the back button on it, the
          category and the views on one line, the headline, the date and a
          rule. The desktop keeps the card. One heading serves both, so the
          page still has a single H1. */}
      <div className="grid desk:grid-cols-2 desk:items-center desk:overflow-hidden desk:rounded-2xl">
        {/* What a phone paints first, so asked for at once and at the size it
            is drawn: the original here was up to a megabyte. A phone takes
            the 800 px copy — the 1200 one, all it was offered before, took
            PageSpeed's phone 6.8 s to show (15 Oct). The share tags and the
            structured data keep the original, which Google wants large. */}
        {image && (
          <div className="relative -mx-[clamp(16px,4.5vw,80px)] -mt-8 desk:m-0">
            <img src={ownPhoto(image, 1200) ?? image} srcSet={ownPhotoSet(image, [800, 1200, 1600])}
              sizes="(min-width: 1100px) 50vw, 100vw" alt={a.title} fetchPriority="high"
              className="h-[260px] w-full object-cover desk:h-auto desk:max-h-[440px]" />
            {/* The picture's credit, on the picture (the client, 10 Dec): it
                was printed as the byline, beside the author's icon. */}
            {a.credit?.trim() && (
              <span className="absolute bottom-2 end-2 max-w-[80%] truncate rounded bg-black/55 px-2 py-0.5 text-xs text-white">{a.credit.trim()}</span>
            )}
            <Link href={href('/news/')} aria-label={t('חזרה לחדשות', 'Back to news')}
              className="absolute start-4 top-4 flex size-11 items-center justify-center rounded-full bg-white text-ink shadow-[0_2px_8px_rgba(0,0,0,0.15)] desk:hidden">
              <ArrowLeft aria-hidden size={22} color="currentColor" className="rtl:-scale-x-100" />
            </Link>
          </div>
        )}
        <div className="pt-5 desk:flex desk:min-h-[436px] desk:flex-col desk:justify-center desk:rounded-2xl desk:bg-section desk:p-10">
          <div className="mb-5 flex items-center gap-3">
            {cat && (
              <Link href={href(`/new/${cat.slug}/`)} className="inline-block w-fit rounded-md bg-turquoise px-3 py-2 text-sm font-semibold text-white">
                {categoryName(cat, lang)}
              </Link>
            )}
            {a.is_sponsored && <SponsoredPill lang={lang} />}
            {views >= VIEWS_FROM && (
              <span className="ms-auto flex items-center gap-1.5 text-base text-ink desk:hidden" aria-label={t('צפיות', 'Views')}>
                <Eye aria-hidden size={22} color="currentColor" />{views.toLocaleString()}
              </span>
            )}
          </div>
          {/* The title the panel keeps, not WordPress's H1 for the address:
              the two were the same for every story but the ones the client
              has since retitled, where the old H1 stayed (/news/flower-store/,
              13 Dec). */}
          <h1 className="text-[26px] font-bold leading-snug text-ink desk:text-[34px] desk:font-medium">{a.title}</h1>
          {a.subtitle && <p className="mt-3 text-base text-gray-text">{a.subtitle}</p>}
          {(a.published_at || author) && (
            <p className="mt-5 flex flex-wrap items-center gap-x-8 gap-y-2 text-base text-gray-meta desk:mt-6">
              {author && (
                <span className="flex items-center gap-2">
                  <img src="/web/news/meta_author.svg" alt="" className="size-[18px]" />
                  {t('מאת', 'By')}
                  <Link href={href(authorPath!)} className="font-medium text-ink hover:underline">{author.name}</Link>
                </span>
              )}
              {a.published_at && (
                <span className="flex items-center gap-2">
                  <Calendar aria-hidden size={18} color="currentColor" />
                  {/* The app's "22 באוקטובר 2026 | 16:53" on a phone. */}
                  <time dateTime={a.published_at} className="desk:hidden">{formatDate(a.published_at, lang)} | {formatTime(a.published_at, lang)}</time>
                  <time dateTime={a.published_at} className="hidden desk:inline">{formatDate(a.published_at, lang, true)}</time>
                </span>
              )}
              <span className="flex items-center gap-2">
                <Clock aria-hidden size={18} color="currentColor" />{t(minutes === 1 ? 'דקת קריאה' : `${minutes} דק׳ קריאה`, `${minutes} min read`)}
              </span>
              {updated && (
                <span>{t('עודכן', 'Updated')} <time dateTime={updated}>{formatDate(updated, lang)}</time></span>
              )}
            </p>
          )}
          {slug !== GROUP_STORY && <div className="mt-5 desk:mt-6"><GroupStrip placement="article" members={members} lang={lang} /></div>}
          <hr className="mt-5 border-line desk:hidden" />
        </div>
      </div>

      <div className="mt-6 grid gap-12 desk:mt-8 desk:grid-cols-[1fr_426px] desk:gap-[150px]">
        <div className="min-w-0">
          <div className="hidden desk:block">{share}</div>
          {/* The story in short, when the editor wrote it. */}
          {points.length > 0 && (
            <section className="mb-6 max-w-[796px] rounded-xl bg-section p-4 desk:mb-0 desk:mt-8">
              <h2 className="text-base font-semibold text-midblue">{t('בקצרה', 'In short')}</h2>
              <ul className="mt-2 flex list-disc flex-col gap-1.5 ps-5 text-[15px] leading-relaxed text-[#3D3D3D] marker:text-midblue">
                {points.map((p, i) => <li key={i} dir="auto" className="text-start">{p}</li>)}
              </ul>
            </section>
          )}
          <div id="story" className="desk:mt-8">
            {parts.map((p, i) => ('html' in p
              ? <div key={i} className="prose-site" dangerouslySetInnerHTML={{ __html: p.html }} />
              : 'slot' in p
                ? <div key={i} className="my-8 max-w-[796px]"><BannerImage banner={p.slot === 'top' ? top! : middle!} phone /></div>
                : <Mention key={i} b={mentioned.find((m) => m.id === p.business)!} lang={lang} />))}
          </div>
          {/* On a phone the share comes after the story, where the app has it. */}
          <div className="mt-8 desk:hidden">{share}</div>
          {/* The banner under the story; nothing when there is none. */}
          {end && <div className="mt-14 max-w-[796px]"><BannerImage banner={end} phone /></div>}

          {/* What the reader makes of it (the client's spec, 15 Dec): the
              reactions, the editor's poll, the comments, the group. */}
          <div className="mt-10 flex flex-col gap-10 border-t border-line pt-8">
            <ReactionRow />
            {a.poll && <PollCard poll={a.poll} results={votes} />}
            <Comments articleId={a.id} comments={comments} likes={likes} stores={stores} lang={lang} />
            {slug !== GROUP_STORY && <div className="max-w-[640px]"><GroupStrip placement="article" members={members} lang={lang} /></div>}
          </div>
        </div>

        <aside className="flex flex-col gap-10">
          {related.length > 0 && (
            <section>
              <h2 className="mb-9 text-lg font-semibold text-ink">{t('עוד חדשות קשורות', 'More Related News')}</h2>
              <ul className="flex flex-col">
                {related.map((r) => (
                  <li key={r.id} className="border-b border-line py-5 first:pt-0">
                    <Link href={href(`/news/${r.slug}/`)} className="flex items-center gap-4">
                      {r.featured_image && <img src={ownPhoto(r.featured_image, 400) ?? r.featured_image} alt="" className="h-20 w-[110px] shrink-0 rounded-md object-cover" loading="lazy" />}
                      <span className="min-w-0">
                        <span className="line-clamp-2 text-lg leading-snug text-ink">{r.title}</span>
                        {r.is_sponsored && <SponsoredPill lang={lang} size="sm" className="mt-1.5" />}
                        <span className="mt-1 flex items-center gap-2 text-sm text-gray-meta"><Calendar aria-hidden size={16} color="currentColor" />{formatDate(r.published_at, lang)}</span>
                      </span>
                    </Link>
                  </li>
                ))}
              </ul>
            </section>
          )}
          {side[0] && <BannerImage banner={side[0]} />}
        </aside>
      </div>
    </article>
    <ArticleBar url={url} comments={comments.length}
      item={{ id: a.id, href: href(path), name: a.title, kind: cat ? categoryName(cat, lang) : t('כתבה', 'Story'), image, photo: true }} />
    </Engage>
  );
}

/** The pictures inside a story, as WordPress wrote them: full-size files from
 *  our storage, all fetched as the page opened — 850 KB on one article,
 *  competing with the story's own picture (PageSpeed, 15 Oct). Each now goes
 *  through the site's resizer at 800 px and loads when scrolled near; its
 *  width and height stay, so nothing shifts as it arrives. WordPress's
 *  srcset/sizes name its own copies, so they go. */
function storyPhotos(html: string): string {
  return html.replace(/<img\b([^>]*)>/gi, (tag, attrs: string) => {
    let a = attrs.replace(/\s*\/\s*$/, '').replace(/\s(?:srcset|sizes|loading|decoding)=(["'])[^"']*\1/gi, '');
    a = a.replace(/\ssrc=(["'])([^"']+)\1/i, (m, q: string, src: string) => {
      const own = ownPhoto(src.replace(/&amp;/g, '&'), 800);
      return own && own !== src ? ` src=${q}${own.replace(/&/g, '&amp;')}${q}` : m;
    });
    return `<img${a} loading="lazy" decoding="async">`;
  });
}
