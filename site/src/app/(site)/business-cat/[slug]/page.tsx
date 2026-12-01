import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { slugParam } from '@/lib/params';
import { pageMetadata, plain, SUFFIX, wpPage } from '@/lib/seo';
import { businessCategoryBySlug, sizedPhoto, switchedOffCategorySlugs } from '@/lib/data/businesses';
import { CategoryPage } from '@/components/businesses/CategoryPage';
import { DirectoryPage } from '@/components/businesses/DirectoryPage';
import { BUSINESS_CAT_RENAMED } from '@/lib/old-slugs';

type Props = { params: Promise<{ slug: string }> };

/** What an address under /business-cat/ shows: a category by its slug or its
 *  old one, or — for a category WordPress had and the panel never did, such
 *  as the empty "הטבות" and "חוגים" in the old menu — the directory. A
 *  category the panel has switched off answers 404 (the client, 1 Dec), unless
 *  a redirect in the panel sends it elsewhere first (middleware.ts). */
async function resolve(slug: string) {
  const path = `/business-cat/${slug}/`;
  // WordPress's addresses for three categories that have English slugs now:
  // each keeps its own address and H1, and lists the category.
  const renamed = BUSINESS_CAT_RENAMED[slug];
  const category = await businessCategoryBySlug(renamed ?? slug);
  if (category) return { path, category, old: !!renamed };
  if ((await switchedOffCategorySlugs()).has(renamed ?? slug)) return null;
  if (wpPage(path)) return { path, category: null, old: true };
  return null;
}

export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const r = await resolve(slugParam((await params).slug));
  if (!r) return {};
  if (!r.category) return pageMetadata({ path: r.path });
  const c = r.category;
  // The panel's SEO title and description wherever it has them (the client,
  // 1 Dec: the panel is the single source of truth); on an old address,
  // WordPress's where it has none.
  if (r.old) return pageMetadata({ path: r.path, title: c.meta_title, description: c.meta_description });
  return pageMetadata({
    path: r.path,
    title: c.meta_title || (c.name + SUFFIX),
    description: c.meta_description || plain(c.description, 160),
    image: sizedPhoto(c.image_url, 1200),
  });
}

/** A business category (web_business_list_screen.dart, business_list_screen.dart). */
export default async function BusinessCategoryPage({ params }: Props) {
  const r = await resolve(slugParam((await params).slug));
  if (!r) notFound();
  return r.category ? <CategoryPage path={r.path} category={r.category} /> : <DirectoryPage path={r.path} />;
}
