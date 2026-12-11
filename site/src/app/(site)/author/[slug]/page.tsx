import type { Metadata } from 'next';
import Link from 'next/link';
import { notFound } from 'next/navigation';
import { getLang, tr } from '@/lib/i18n';
import { slugParam } from '@/lib/params';
import { breadcrumb, href, organization, pageMetadata, plain, SITE_NAME, SUFFIX } from '@/lib/seo';
import { CONTACT, SITE_URL } from '@/lib/config';
import { authorBySlug, authorStories, type Author } from '@/lib/data/authors';
import { sitePage } from '@/lib/data/site-pages';
import { PER_PAGE, newsCards } from '@/lib/data/news';
import { JsonLd } from '@/components/JsonLd';
import { pageParam, pagedMetadata } from '@/components/news/NewsListing';
import { DeskGrid, DeskHeading, EmptyNews, Pager, PhoneList } from '@/components/news/NewsParts';

type Props = {
  params: Promise<{ slug: string }>;
  searchParams: Promise<Record<string, string | string[] | undefined>>;
};

/** The newsroom's picture when the panel gave it none: the site's logo. */
const LOGO = '/icons/Icon-512.png';

/** What the page says of the author: the panel's bio — for the newsroom,
 *  while it has none, the opening paragraph of the client's own About page,
 *  which says who the site is. Nothing is written for anyone here. */
async function aboutOf(author: Author): Promise<string> {
  if (author.bio?.trim()) return author.bio.trim();
  if (!author.is_default) return '';
  const about = await sitePage('about');
  const first = (about?.body_he ?? '').split(/\n\s*\n/).map((b) => b.trim())
    .find((b) => b && !/^(#|-|\*\s|\d+\.)/.test(b)) ?? '';
  // The page is written in Markdown: its bold marks and links read as text.
  return first.replace(/\*\*|__/g, '').replace(/\[([^\]]+)\]\([^)]*\)/g, '$1').trim();
}

/** The author's links: their own from the panel; the newsroom, while it has
 *  none, the site's own — as the footer publishes them. */
function linksOf(author: Author): [string, string][] {
  const own: [string, string][] = [];
  if (author.facebook?.trim()) own.push(['Facebook', author.facebook.trim()]);
  if (author.linkedin?.trim()) own.push(['LinkedIn', author.linkedin.trim()]);
  if (author.email?.trim()) own.push(['email', `mailto:${author.email.trim()}`]);
  if (own.length || !author.is_default) return own;
  return [['Facebook', CONTACT.facebook], ['Instagram', CONTACT.instagram], ['TikTok', CONTACT.tiktok], ['email', `mailto:${CONTACT.email}`]];
}

export async function generateMetadata({ params, searchParams }: Props): Promise<Metadata> {
  const author = await authorBySlug(slugParam((await params).slug));
  if (!author) return {};
  const path = `/author/${author.slug}/`;
  const about = await aboutOf(author);
  const meta = pageMetadata({
    path,
    title: author.name + SUFFIX,
    description: plain(about || author.role || author.name, 160),
    image: author.avatar_url || SITE_URL + LOGO,
  });
  return pagedMetadata(meta, path, await pageParam(searchParams));
}

/** An author's page (/author/<slug>/, the client's Discover & AI tasks, 10
 *  Dec): their photo, name, role, bio and links, then their stories in the
 *  news section's own grid (desktop) and list (phone), 24 a page. Google
 *  reads it as the page the articles' author links to. */
export default async function AuthorPage({ params, searchParams }: Props) {
  const author = await authorBySlug(slugParam((await params).slug));
  if (!author) notFound();
  const lang = await getLang();
  const t = tr(lang);
  const path = `/author/${author.slug}/`;
  const page = await pageParam(searchParams);
  const [all, about] = await Promise.all([authorStories(author), aboutOf(author)]);
  const pages = Math.max(1, Math.ceil(all.length / PER_PAGE));
  if (page > pages) notFound();
  const cards = await newsCards(all.slice((page - 1) * PER_PAGE, page * PER_PAGE));
  const links = linksOf(author);
  const photo = author.avatar_url || (author.is_default ? LOGO : null);
  const url = SITE_URL + href(path);
  const entity = author.is_default
    ? { ...organization(), url, ...(about ? { description: about } : {}) }
    : {
      '@type': 'Person', name: author.name, url,
      ...(author.role ? { jobTitle: author.role } : {}),
      ...(about ? { description: about } : {}),
      ...(author.avatar_url ? { image: author.avatar_url } : {}),
      ...(links.length ? { sameAs: links.filter(([k]) => k !== 'email').map(([, u]) => u) } : {}),
      worksFor: organization(),
    };

  return (
    <div className="pb-8 desk:pb-[103px] desk:pt-12">
      <JsonLd data={[
        { '@context': 'https://schema.org', '@type': 'ProfilePage', url: url + (page > 1 ? `?page=${page}` : ''), mainEntity: entity },
        breadcrumb([[SITE_NAME, '/'], ['חדשות', '/news/'], [author.name, path]]),
      ]} />
      <header className="wrap flex flex-col items-center gap-5 py-6 text-center desk:flex-row desk:items-start desk:gap-8 desk:pb-12 desk:pt-0 desk:text-start">
        {photo && (
          <img src={photo} alt={author.name} width={120} height={120}
            className="size-[96px] shrink-0 rounded-full border border-line bg-white object-cover desk:size-[120px]" />
        )}
        <div className="min-w-0">
          <h1 className="font-nunito text-[26px] font-semibold leading-tight text-midblue desk:text-[34px]">{author.name}</h1>
          {author.role?.trim() && <p className="mt-1 text-base text-gray-text">{author.role.trim()}</p>}
          {about && <p className="mt-3 max-w-[760px] whitespace-pre-line text-base leading-relaxed text-[#3D3D3D]">{about}</p>}
          {author.is_default && (
            <Link href="/about/" className="mt-2 inline-block text-sm font-medium text-turquoise underline">
              {t('עוד על המערכת ומדיניות המערכת', 'About the newsroom and its policy')}
            </Link>
          )}
          {links.length > 0 && (
            <ul className="mt-4 flex flex-wrap justify-center gap-2 desk:justify-start">
              {links.map(([name, link]) => (
                <li key={link}>
                  <a href={link} rel={link.startsWith('mailto:') ? undefined : 'me noopener'} target={link.startsWith('mailto:') ? undefined : '_blank'}
                    className="flex h-9 items-center rounded-full border border-line px-4 text-sm font-medium text-ink hover:border-midblue hover:text-midblue">
                    {name === 'email' ? t('אימייל', 'Email') : name}
                  </a>
                </li>
              ))}
            </ul>
          )}
        </div>
      </header>
      {!cards.length ? (
        <div className="wrap"><EmptyNews lang={lang} category={false} /></div>
      ) : (
        <>
          <div className="wrap hidden desk:block">
            <DeskHeading title={t('כתבות', 'Articles')} />
            <DeskGrid cards={cards} lang={lang} />
          </div>
          <div className="desk:hidden"><PhoneList cards={cards} lang={lang} /></div>
        </>
      )}
      <Pager base={path} page={page} pages={pages} lang={lang} />
    </div>
  );
}
