import type { Metadata } from 'next';
import { notFound } from 'next/navigation';
import { pageMetadata } from '@/lib/seo';
import { businessCategoryBySlug } from '@/lib/data/businesses';
import { CategoryPage } from '@/components/businesses/CategoryPage';

/** WordPress's professionals archive, the Services category's own page: the
 *  panel's SEO title and description where it has them (the client, 1 Dec),
 *  else WordPress's; WordPress's H1. */
export async function generateMetadata(): Promise<Metadata> {
  const c = await businessCategoryBySlug('services');
  return pageMetadata({ path: '/professionals/', title: c?.meta_title, description: c?.meta_description });
}

/** The old site's /professionals/, served where it was: the site's
 *  professionals are the businesses in the Services category. 404 when the
 *  panel has switched it off. */
export default async function OldProfessionals() {
  const category = await businessCategoryBySlug('services');
  if (!category) notFound();
  return <CategoryPage path="/professionals/" category={category} />;
}
