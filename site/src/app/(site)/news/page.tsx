import type { Metadata } from 'next';
import { pageMetadata, SUFFIX } from '@/lib/seo';
import { NewsListing, pageParam, pagedMetadata } from '@/components/news/NewsListing';

type Props = { searchParams: Promise<Record<string, string | string[] | undefined>> };

const PATH = '/news/';

/** The page's name, for Google and for the reader (the client, 15 Dec). It
 *  was WordPress's archive title, "ארכיון מדורים" / "מדורים". */
const NAME = 'חדשות מודיעין';

export async function generateMetadata({ searchParams }: Props): Promise<Metadata> {
  return pagedMetadata(pageMetadata({ path: PATH, title: NAME + SUFFIX }), PATH, await pageParam(searchParams));
}

/** The news (web_news_screen.dart, news_screen.dart), and its later pages
 *  at `?page=N`, which hold every story the front page does not. */
export default async function NewsPage({ searchParams }: Props) {
  return <NewsListing path={PATH} page={await pageParam(searchParams)} h1={NAME} />;
}
