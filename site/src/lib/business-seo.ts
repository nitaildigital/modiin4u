// What a business page tells Google beyond its text: the schema.org type
// its category names, the street alone, and the common questions worked out
// from the row itself (the client, 21 Dec).

/** The schema.org type a category names, by its slug. A category with no
 *  entry falls back to its branch's (by the slug at the top), and then to
 *  LocalBusiness. */
const BY_CATEGORY: Record<string, string> = {
  'modiin-coffee': 'CafeOrCoffeeShop', 'עגלת-קפה': 'CafeOrCoffeeShop', 'breakfast-in-modiin': 'CafeOrCoffeeShop',
  bakery: 'Bakery', 'גלידות': 'IceCreamShop',
  'ברים': 'BarOrPub', 'kosher-bars-modiin': 'BarOrPub', 'קריוקי': 'BarOrPub',
  asian: 'Restaurant', 'אסיאתי': 'Restaurant', meat: 'Restaurant', mediterranean: 'Restaurant', sushi: 'Restaurant',
  'italian-rest-modiin': 'Restaurant', 'פיצריות-במודיעין': 'Restaurant', 'המבורגר': 'Restaurant', 'גריל': 'Restaurant',
  'shawarma-modiin': 'Restaurant', 'פלאפל-במודיעין': 'Restaurant', 'אוכל-ביתי': 'Restaurant',
  'kosher-rest-modiin': 'Restaurant', 'dairy-kosher-rest': 'Restaurant', 'meat-kosher-rest': 'Restaurant',
  'food-trucks-modiin': 'FoodEstablishment',
  'barbers-modiin': 'HairSalon', 'מספרה-במודיעין': 'HairSalon',
  'gel-nails': 'BeautySalon', 'אסתטיקה-טיפוח': 'BeautySalon',
  'dentists-modiin': 'Dentist', 'physiotherapy-modiin': 'Physician', 'pharmacies-modiin': 'Pharmacy',
  'קופות-חולים-במודיעין': 'MedicalClinic', 'אופטיקה': 'Optician', 'וטרינר': 'VeterinaryCare',
  lawyer: 'Attorney', 'real-estate-agents-modiin': 'RealEstateAgent', 'accountants-modiin': 'AccountingService',
  'insurance-agents-modiin': 'InsuranceAgency', 'בנקים-במודיעין': 'BankOrCreditUnion', 'סוכנות-נסיעות': 'TravelAgency',
  electrician: 'Electrician', 'plumber-modiin': 'Plumber', 'locksmith-modiin': 'Locksmith', 'movers-modiin': 'MovingCompany',
  'ac-technician-modiin': 'HVACBusiness', handyman: 'HomeAndConstructionBusiness', renovations: 'HomeAndConstructionBusiness',
  'garages-modiin': 'AutoRepair', 'gaz-staion-modiin': 'GasStation', 'פנצ׳ריה': 'AutoRepair',
  'gyms-modiin': 'ExerciseGym', 'pilates-yoga-modiin': 'SportsActivityLocation',
  'pet-shops-modiin': 'PetStore', 'חנות-בגדים-במודיעין': 'ClothingStore', 'ביגוד': 'ClothingStore',
  'חנות-ספרים-במודיעין': 'BookStore', 'flowers-stores-modiin': 'Florist', 'חנות-יין-ואלכהול': 'LiquorStore',
  'חנות-נוחות': 'ConvenienceStore', 'סופרים-במודיעין': 'GroceryStore', 'פירות-וירקות': 'GroceryStore',
  'קצבייה-במודיעין': 'Store', 'חנות-דגים': 'Store', 'מעדנייה': 'Store', 'party-supply-stores-modiin': 'Store',
  'גני-ילדים-במודיעין': 'ChildCare', 'מכבסה': 'DryCleaningOrLaundry',
};
const BY_BRANCH: Record<string, string> = {
  restaurants: 'Restaurant', 'cafe-bakery': 'CafeOrCoffeeShop', shopping: 'Store', beauty: 'BeautySalon',
  'sports-fitness': 'SportsActivityLocation',
};

/** The schema type for a business filed under these categories, the
 *  narrowest first: the first one with a type of its own, else the first
 *  branch with one. */
export function schemaType(categories: { slug: string; rootSlug: string }[]): string {
  return categories.map((c) => BY_CATEGORY[c.slug]).find(Boolean)
    ?? categories.map((c) => BY_BRANCH[c.rootSlug]).find(Boolean)
    ?? 'LocalBusiness';
}

/** The types that are kinds of FoodEstablishment: only they take a menu or
 *  accept reservations. */
const FOOD = new Set(['Restaurant', 'CafeOrCoffeeShop', 'Bakery', 'BarOrPub', 'IceCreamShop', 'FoodEstablishment']);
export const isFood = (type: string) => FOOD.has(type);

/** The street and number of an address the panel keeps whole ("דם המכבים 39,
 *  מודיעין מכבים רעות, ישראל"): what stands before the first comma. Null
 *  when that is only the city, which the schema's addressLocality says. */
export function streetOf(address: string | null | undefined): string | null {
  const first = (address ?? '').split(',')[0].trim();
  if (!first || /^(מודיעין|ישראל)/.test(first)) return null;
  return first;
}

/** An Israeli number in international form, "+97235551234", as the schema
 *  asks. Null for what is not a full number: a short one ("*3304") or a
 *  foreign one is left as the panel has it, which is not guessed at. */
export function internationalPhone(raw: string | null | undefined): string | null {
  const digits = (raw ?? '').replace(/\D/g, '');
  if (/^972[2-9]\d{7,8}$/.test(digits)) return '+' + digits;
  if (/^0[2-9]\d{7,8}$/.test(digits)) return '+972' + digits.slice(1);
  return null;
}

export type Faq = { question: string; answer: string };

type Row = { label: string; hours: string | null };
type Source = {
  name: string; he: boolean; address: string | null; days: Row[] | null; saturday: Row | null;
  openOnShabbat: boolean | null; phone: string; website: string;
  order: string | null; menu: string | null; reserve: string | null;
};

/** The common questions of a business page, answered from its row alone: a
 *  question whose answer the row lacks is left out, nothing is guessed. The
 *  page prints these and says them to Google (FAQPage) from this one list. */
export function businessFaq(s: Source): Faq[] {
  const { name, he } = s;
  const t = (a: string, b: string) => (he ? a : b);
  const out: Faq[] = [];
  // The country the panel's address ends with is not part of the answer.
  const address = s.address?.replace(/,?\s*ישראל\s*$/, '').trim();
  if (address) out.push({ question: t(`איפה נמצא ${name}?`, `Where is ${name}?`), answer: t(`${name} נמצא ב${address}.`, `${name} is at ${address}.`) });

  if (s.days) {
    const closed = t('סגור', 'Closed');
    out.push({
      question: t(`מהן שעות הפעילות של ${name}?`, `What are the opening hours of ${name}?`),
      answer: s.days.map((d) => `${d.label}: ${d.hours ?? closed}`).join('\n'),
    });
  }

  const sat = s.saturday?.hours;
  if (sat) {
    out.push({ question: t(`האם ${name} פתוח בשבת?`, `Is ${name} open on Shabbat?`), answer: t(`כן, ${name} פתוח בשבת: ${sat}.`, `Yes, ${name} is open on Shabbat: ${sat}.`) });
  } else if (s.openOnShabbat) {
    out.push({ question: t(`האם ${name} פתוח בשבת?`, `Is ${name} open on Shabbat?`), answer: t(`כן, ${name} פתוח בשבת.`, `Yes, ${name} is open on Shabbat.`) });
  } else if (s.days) {
    out.push({ question: t(`האם ${name} פתוח בשבת?`, `Is ${name} open on Shabbat?`), answer: t(`לא, ${name} סגור בשבת.`, `No, ${name} is closed on Shabbat.`) });
  }

  const reach = [
    s.phone && t(`בטלפון ${s.phone}`, `by phone at ${s.phone}`),
    s.website && t(`באתר ${s.website}`, `on its website at ${s.website}`),
  ].filter(Boolean);
  if (reach.length) out.push({ question: t(`איך יוצרים קשר עם ${name}?`, `How do I contact ${name}?`), answer: t(`אפשר ליצור קשר ${reach.join(' או ')}.`, `You can reach ${name} ${reach.join(' or ')}.`) });

  const ways = [
    s.order && t(`להזמנה: ${s.order}`, `To order: ${s.order}`),
    s.menu && t(`לתפריט: ${s.menu}`, `Menu: ${s.menu}`),
    s.reserve && t(`להזמנת שולחן: ${s.reserve}`, `To book a table: ${s.reserve}`),
  ].filter(Boolean);
  if (ways.length) out.push({ question: t(`איך מזמינים, רואים תפריט או קובעים שולחן ב${name}?`, `How do I order, see the menu or book a table at ${name}?`), answer: ways.join('\n') });
  return out;
}
