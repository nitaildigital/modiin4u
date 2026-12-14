import type { Metadata } from 'next';
import { pageMetadata } from '@/lib/seo';
import { RestaurantsPage } from '@/components/businesses/RestaurantsPage';
import { restaurantsPageText } from '@/lib/data/restaurants-page';

/** The title and description the client keeps in the panel (Businesses →
 *  "עמוד המסעדות", 13 Dec); WordPress's where he has left one empty. */
export async function generateMetadata(): Promise<Metadata> {
  const text = await restaurantsPageText();
  return pageMetadata({ path: '/search-rest-modiin/', title: text.title || null, description: text.description || null });
}

/** The old site's /search-rest-modiin/, served where it was with Restaurants. */
export default function OldRestaurantSearch() {
  return <RestaurantsPage path="/search-rest-modiin/" />;
}
