import type { Metadata } from 'next';
import Link from 'next/link';
import { getLang, tr } from '@/lib/i18n';
import { pageMetadata, h1For, breadcrumb, plain, href, SITE_NAME, SUFFIX } from '@/lib/seo';
import { SITE_URL } from '@/lib/config';
import { recommendations, type Recommendation } from '@/lib/data/recommendations';
import { localName, primaryKinds, type Kind } from '@/lib/data/business';
import { storeLinks } from '@/lib/data/steps';
import { JsonLd } from '@/components/JsonLd';
import { PhoneBar } from '@/components/municipal/BackLink';
import { AppAction, GetAppProvider } from '@/components/engage/GetApp';
import { PostCard, postPlace } from '@/components/recommendations/PostCard';

const PATH = '/recommendations/';
const NAME_HE = 'המלצות תושבים';
const NAME_EN = "Residents' recommendations";
const PAGE = 20;

type Params = { post?: string; category?: string; area?: string; show?: string };
type Props = { searchParams: Promise<Params> };

/** A field given twice arrives as a list; only a single value counts. */
const one = (v: unknown) => (typeof v === 'string' ? v : undefined);

export async function generateMetadata({ searchParams }: Props): Promise<Metadata> {
  const id = one((await searchParams).post);
  const post = id ? (await recommendations()).find((p) => p.id === id) : undefined;
  if (post) {
    // A shared recommendation is previewed by its own words and photograph.
    // Not for search: it is a slice of the feed.
    const name = post.title?.trim() || postPlace(post, 'he')?.name;
    return pageMetadata({
      path: PATH,
      title: (name ? `${name} - המלצת תושבים` : NAME_HE) + SUFFIX,
      description: plain(post.body, 160),
      image: post.photos?.[0],
      canonical: `${SITE_URL}${href(PATH)}?post=${post.id}`,
      noindex: true,
    });
  }
  return pageMetadata({
    path: PATH,
    title: NAME_HE + SUFFIX,
    description: 'המלצות של תושבי מודיעין על עסקים, מקומות ואירועים בעיר.',
  });
}

/** The filters' choices: only what some recommendation has, each once. */
function choices(posts: Recommendation[], kinds: Record<string, Kind>, lang: 'he' | 'en') {
  const categories = new Map<string, string>();
  const areas = new Map<string, string>();
  for (const p of posts) {
    const c = p.business_id ? kinds[p.business_id]?.category : undefined;
    if (c) categories.set(c.slug, localName(c.name, c.name_en, lang));
    if (p.neighborhood_id && p.neighborhoods) areas.set(p.neighborhood_id, localName(p.neighborhoods.name, p.neighborhoods.name_en, lang));
  }
  const sorted = (m: Map<string, string>) => [...m].sort((a, b) => a[1].localeCompare(b[1], lang));
  return { categories: sorted(categories), areas: sorted(areas) };
}

function address(q: Params): string {
  const s = new URLSearchParams(Object.entries(q).filter((e): e is [string, string] => !!e[1])).toString();
  return s ? `${PATH}?${s}` : PATH;
}

function Chips({ label, all, options, chosen, to }: {
  label: string; all: string; options: [string, string][]; chosen?: string; to: (value?: string) => string;
}) {
  const chip = (value: string | undefined, text: string) => {
    const on = chosen === value;
    return (
      <Link key={value ?? ''} prefetch={false} scroll={false} href={to(value)} aria-current={on ? 'true' : undefined}
        className={`flex h-10 shrink-0 items-center whitespace-nowrap rounded-full border px-4 text-sm ${on ? 'border-midblue bg-midblue text-white' : 'border-filter-border bg-white text-ink'}`}>
        {text}
      </Link>
    );
  };
  return (
    <nav aria-label={label} className="flex gap-2 overflow-x-auto pb-1 [scrollbar-width:none] desk:flex-wrap">
      {chip(undefined, all)}
      {options.map(([value, text]) => chip(value, text))}
    </nav>
  );
}

/** /recommendations/ — what residents recommend, newest first. Read here,
 *  written in the app (the client, 18 Dec). `?post=` is the app's share
 *  link: that one stands first, open. */
export default async function RecommendationsPage({ searchParams }: Props) {
  const lang = await getLang();
  const t = tr(lang);
  const sp = await searchParams;
  const [posts, kinds, stores] = await Promise.all([recommendations(), primaryKinds(), storeLinks()]);
  const { categories, areas } = choices(posts, kinds, lang);
  const category = categories.find(([v]) => v === one(sp.category))?.[0];
  const area = areas.find(([v]) => v === one(sp.area))?.[0];

  const wanted = one(sp.post);
  const linked = wanted ? posts.find((p) => p.id === wanted) : undefined;
  const matching = posts.filter((p) => p !== linked
    && (!category || (!!p.business_id && kinds[p.business_id]?.category.slug === category))
    && (!area || p.neighborhood_id === area));
  const show = Math.max(PAGE, Math.min(Number(one(sp.show)) || PAGE, posts.length));
  const shown = matching.slice(0, show);
  const h1 = h1For(PATH, t(NAME_HE, NAME_EN));

  return (
    <GetAppProvider he={lang === 'he'} ios={stores.ios} android={stores.android}
      title={t('ממליצים באפליקציה', 'Recommend in the app')}
      text={t('כתיבת המלצות ו"גם אני" נעשות באפליקציית מודיעין בשבילך. הורידו אותה בחינם:',
        'Writing recommendations and "Me too" happen in the Modiin4U app. Get it free:')}>
      <div className="wrap">
        <JsonLd data={breadcrumb([[SITE_NAME, '/'], [h1, PATH]])} />
        <div className="mx-auto max-w-[430px] pb-8 pt-2.5 desk:max-w-[1040px] desk:pb-[100px] desk:pt-10">
          <PhoneBar back="/" lang={lang}><span className="text-sm font-semibold text-[#1F1F1F]" aria-hidden>{t('המלצות', 'Recommendations')}</span></PhoneBar>
          <h1 className="mt-3 font-nunito text-[26px] font-bold text-midblue desk:mt-0 desk:text-[40px]">{h1}</h1>

          <div className="mt-4 flex flex-col gap-4 desk:mt-8 desk:flex-row desk:items-start desk:gap-10">
            {/* Above the feed on a phone, beside it on a wide screen. */}
            <aside className="rounded-xl bg-section p-4 desk:sticky desk:top-24 desk:order-2 desk:w-[320px] desk:shrink-0 desk:p-6">
              <p className="text-base font-semibold text-[#1F1F1F]">{t('רוצים להמליץ?', 'Want to recommend?')}</p>
              <AppAction className="mt-3 flex min-h-11 w-full items-center justify-center rounded-full bg-midblue px-5 text-[15px] font-medium text-white">
                {t('הורידו את האפליקציה', 'Download the app')}
              </AppAction>
            </aside>

            <div className="flex min-w-0 flex-1 flex-col gap-3">
              {categories.length > 0 && (
                <Chips label={t('קטגוריה', 'Category')} all={t('כל הקטגוריות', 'All categories')} options={categories} chosen={category}
                  to={(v) => address({ category: v, area })} />
              )}
              {areas.length > 0 && (
                <Chips label={t('שכונה', 'Neighborhood')} all={t('כל השכונות', 'All neighborhoods')} options={areas} chosen={area}
                  to={(v) => address({ category, area: v })} />
              )}

              {wanted && !linked && posts.length > 0 && (
                <p role="status" className="rounded-xl border border-line px-4 py-3 text-sm text-gray-text">{t('ההמלצה הזו אינה זמינה.', 'This recommendation is not available.')}</p>
              )}
              {linked && <PostCard post={linked} lang={lang} highlighted />}
              {shown.map((p) => <PostCard key={p.id} post={p} lang={lang} />)}
              {!linked && shown.length === 0 && (
                <p className="rounded-xl border border-line px-4 py-10 text-center text-sm text-gray-text">
                  {posts.length === 0 ? t('עדיין אין המלצות.', 'No recommendations yet.') : t('אין המלצות שמתאימות לסינון.', 'No recommendations match these filters.')}
                </p>
              )}
              {matching.length > shown.length && (
                <Link prefetch={false} scroll={false} href={address({ category, area, post: linked?.id, show: String(show + PAGE) })}
                  className="flex h-11 items-center justify-center rounded-full border border-midblue text-sm font-medium text-midblue">
                  {t('עוד המלצות', 'More recommendations')}
                </Link>
              )}
            </div>
          </div>
        </div>
      </div>
    </GetAppProvider>
  );
}
