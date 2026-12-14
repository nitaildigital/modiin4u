import type { Metadata } from 'next';
import { pageMetadata, wpPage } from '@/lib/seo';
import { shabbatWeek } from '@/lib/data/shabbat';
import { SHABBAT_HEADING, ShabbatPage } from '@/components/municipal/ShabbatPage';

const PATH = '/shabat-times-modiin/';

/** The client's title for the page (13 Dec), with this week's times kept in
 *  it: Google showed the page 57,000 times in three months (Search Console,
 *  14 Oct) for "כניסת שבת מודיעין" and the like, and one in a thousand
 *  clicked while the snippet never said the time. The share tags keep
 *  WordPress's text, since a shared link outlives the week. Without Hebcal,
 *  the title alone. */
export async function generateMetadata(): Promise<Metadata> {
  const wp = wpPage(PATH);
  const week = await shabbatWeek();
  const title = SHABBAT_HEADING.he;
  if (!week?.candles || !week.havdalah) return pageMetadata({ path: PATH, title, ogTitle: wp?.title, ogDescription: wp?.description });
  const name = week.parasha?.he ?? week.holidays[0]?.he;
  return pageMetadata({
    path: PATH,
    title: `${title} (${week.candles}–${week.havdalah})`,
    description: `${name ? `השבת (${name}): ` : 'השבת: '}כניסת שבת ${week.candles}, צאת שבת ${week.havdalah}. `
      + 'זמני הדלקת נרות וצאת שבת במודיעין ל-8 השבועות הקרובים, עם שעת השקיעה והחגים.',
    ogTitle: wp?.title,
    ogDescription: wp?.description,
  });
}

/** WordPress's Shabbat-times page, at its old address: the Shabbat &
 *  Holidays page. */
export default function Page() {
  return <ShabbatPage path={PATH} />;
}
