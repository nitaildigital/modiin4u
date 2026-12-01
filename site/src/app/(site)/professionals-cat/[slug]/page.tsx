import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { slugParam } from '@/lib/params';
import { pageMetadata, wpPage } from '@/lib/seo';
import { categoryPath } from '@/lib/routes';
import { businessCategoryBySlug } from '@/lib/data/businesses';
import { CategoryPage } from '@/components/businesses/CategoryPage';
import { PROFESSIONALS_MOVED as MOVED } from '@/lib/old-slugs';

type Props = { params: Promise<{ slug: string }> };

/** The category an old address lists: the one it became, or for the nine
 *  WordPress kept empty, the professionals (Services). Null for an address
 *  WordPress never had. */
async function resolve(slug: string) {
  const path = `/professionals-cat/${slug}/`;
  if (MOVED[slug]) return { path, category: await businessCategoryBySlug(MOVED[slug]) };
  if (wpPage(path)) return { path, category: await businessCategoryBySlug('services') };
  return null;
}

/** Every address here is WordPress's, with its H1. A category's own page —
 *  the seven that became categories — takes the panel's SEO title and
 *  description where it has them (the client, 1 Dec); the nine that list the
 *  Services category keep WordPress's, or ten pages would share one title. */
export async function generateMetadata({ params }: Props): Promise<Metadata> {
  const r = await resolve(slugParam((await params).slug));
  if (!r) return {};
  const c = r.category;
  return c && categoryPath(c.slug) === r.path
    ? pageMetadata({ path: r.path, title: c.meta_title, description: c.meta_description })
    : pageMetadata({ path: r.path });
}

/** An old professionals category, served where it was; 404 when the panel
 *  has switched its category off. */
export default async function OldProfessionalsCategory({ params }: Props) {
  const r = await resolve(slugParam((await params).slug));
  if (!r?.category) notFound();
  return <CategoryPage path={r.path} category={r.category} />;
}
