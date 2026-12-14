import { cache } from 'react';
import { db } from '../supabase';

/** The restaurants page's own words, from the panel (Businesses → "עמוד
 *  המסעדות"; `restaurants_page` in app_settings, 00095). Each is empty when
 *  not set, and all are when the read fails — the page then keeps
 *  WordPress's title and description, and shows no opening words. */
export type RestaurantsPageText = { title: string; description: string; intro: string };

export const restaurantsPageText = cache(async (): Promise<RestaurantsPageText> => {
  const none = { title: '', description: '', intro: '' };
  try {
    const { data } = await db.from('app_settings').select('value').eq('key', 'restaurants_page').maybeSingle();
    const v = (data?.value ?? {}) as Partial<Record<keyof RestaurantsPageText, unknown>>;
    const s = (x: unknown) => (typeof x === 'string' ? x.trim() : '');
    return { title: s(v.title), description: s(v.description), intro: s(v.intro) };
  } catch {
    return none;
  }
});
