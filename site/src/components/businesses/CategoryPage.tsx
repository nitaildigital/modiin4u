import { Suspense } from 'react';
import Link from 'next/link';
import { ArrowLeft, ArrowLeft2, ArrowRight, ArrowRight2 } from 'iconsax-react';
import { getLang, tr } from '@/lib/i18n';
import { breadcrumb, h1For, href, SITE_NAME } from '@/lib/seo';
import { SITE_URL } from '@/lib/config';
import { categoryPath } from '@/lib/routes';
import { safeCategoryHtml } from '@/lib/safe-html';
import { ReadMore } from '@/components/ui/ReadMore';
import {
  businessCategories, businessesInCategory, catName, categoriesByBusiness, primaryCategories, type BizCategory,
} from '@/lib/data/businesses';
import { JsonLd } from '@/components/JsonLd';
import { toCard } from './card-data';
import { dealsByBusiness } from '@/lib/data/deals';
import { BusinessList, type ListItem } from './BusinessList';
import { searchFields } from '@/lib/search-text';

/** One business category (/business-cat/<slug>/, and the old addresses that
 *  stand for one): web_business_list_screen.dart at desktop width — back to
 *  the directory, the name, the count and filters, the cards four a row — and
 *  business_list_screen.dart on a phone. The category's own businesses and
 *  its sub-categories'. [path] is the address being served, for its H1 and
 *  breadcrumb; [category] null lists nothing.
 *
 *  Under the heading, the category's description from the panel (the client,
 *  1 Dec): an introduction and the common questions, for readers and for
 *  Google. Only on the category's own page — the nine old professionals
 *  addresses that list the Services category would otherwise all carry the
 *  same text — and only in Hebrew, until the panel has an English one. */
export async function CategoryPage({ path, category }: { path: string; category: BizCategory | null }) {
  const lang = await getLang();
  const t = tr(lang);
  const [rows, cats, primary, byBusiness, deals] = await Promise.all([
    category ? businessesInCategory(category.id) : Promise.resolve([]),
    businessCategories(), primaryCategories(), categoriesByBusiness(), dealsByBusiness(),
  ]);
  const name = category ? catName(category, lang) : '';
  // The heading is the panel's name on the category's own address (the
  // client, 10 Dec: "אולמות וגני אירועים במודיעין והסביבה" still showed
  // WordPress's "אולמות אירועים"). An old address that lists another
  // category — the nine professionals addresses that list Services, a
  // renamed slug — keeps WordPress's heading, so they do not all share one.
  const own = !!category && categoryPath(category.slug) === path;
  const title = own ? name : h1For(path, name);
  const byId = new Map(cats.map((c) => [c.id, c]));

  const items: ListItem[] = rows.map((b) => {
    const mine = byBusiness.get(b.id) ?? [];
    // Its categories with their parents, so "pizza" also answers to its
    // cuisine's parent.
    const slugs = new Set(mine.flatMap((c) => [c.slug, ...(c.parent_id && byId.get(c.parent_id) ? [byId.get(c.parent_id)!.slug] : [])]));
    return {
      card: toCard(b, lang, primary.get(b.id), deals.get(b.id)),
      search: searchFields(b.name, b.name_en, b.address),
      cuisines: [...slugs],
    };
  });
  // The category's own sub-categories — the cuisines of the restaurants
  // list, the trades of the professionals' — each one only while a business
  // in the list is filed under it.
  const cuisines = category
    ? cats.filter((c) => c.parent_id === category.id && items.some((i) => i.cuisines.includes(c.slug)))
      .map((c) => ({ slug: c.slug, name: catName(c, lang) }))
    : [];
  const food = !!category && (category.slug === 'restaurants' || category.slug === 'cafe-bakery'
    || cats.some((c) => c.id === category.parent_id && c.slug === 'restaurants'));

  const intro = category && lang === 'he' && categoryPath(category.slug) === path
    ? safeCategoryHtml(category.description) : '';

  const back = t('כל העסקים', 'All Businesses');
  const Arrow = lang === 'he' ? ArrowRight : ArrowLeft;
  const Chevron = lang === 'he' ? ArrowRight2 : ArrowLeft2;
  return (
    <div className="wrap pb-8 max-desk:mx-auto max-desk:max-w-[430px] max-desk:px-4 desk:pb-[100px] desk:pt-12">
      <JsonLd data={[
        breadcrumb([[SITE_NAME, '/'], ['עסקים', '/business/'], [title, path]]),
        {
          '@context': 'https://schema.org', '@type': 'ItemList', name: title,
          itemListElement: rows.map((b, i) => ({ '@type': 'ListItem', position: i + 1, url: SITE_URL + href(`/business/${b.slug}/`), name: b.name })),
        },
      ]} />
      <Link href="/business/" className="hidden items-center gap-2 text-sm font-medium text-navy desk:inline-flex">
        <Arrow size={22} color="currentColor" />{back}
      </Link>
      <div className="relative flex h-12 items-center justify-center desk:mt-5 desk:block desk:h-auto">
        <Link href="/business/" aria-label={back} className="absolute start-1 grid size-10 place-items-center text-black desk:hidden">
          <Chevron size={24} color="currentColor" />
        </Link>
        <h1 className="truncate px-14 text-base font-semibold text-black desk:px-0 desk:font-nunito desk:text-[28px] desk:leading-[34px] desk:text-midblue">{title}</h1>
      </div>
      {intro && (
        <ReadMore more="קרא עוד" less="הצג פחות" className="mb-4 mt-3 desk:mb-2 desk:mt-4 desk:max-w-[880px]">
          <div className="prose-site" dangerouslySetInnerHTML={{ __html: intro }} />
        </ReadMore>
      )}
      <Suspense>
        <BusinessList items={items} lang={lang} title={name || title} cuisines={cuisines} food={food} />
      </Suspense>
    </div>
  );
}
