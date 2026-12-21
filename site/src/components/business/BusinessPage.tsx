import Link from 'next/link';
import { ArrowDown2, ArrowLeft2, Bag2, Buildings2, Calendar, Call, Car, Clock, Export, Global, Instagram, Like1, Location, MenuBoard, MessageText, Pet, Shop, ShoppingBag, Star1, Sun1, TruckFast, Verify } from 'iconsax-react';
import { MessageBusiness } from '@/components/messages/MessageBusiness';
import { getLang, tr, type Lang } from '@/lib/i18n';
import { h1For, breadcrumb, href, SITE_NAME } from '@/lib/seo';
import { SITE_URL } from '@/lib/config';
import {
  businessGallery, businessMenu, businessReviews, localName, similarBusinesses, businessCategorySlugs, primaryKinds, reactionCounts, restaurantCuisines, reviewReplies,
  type Business, type BusinessCard, type BusinessCategory, type Kind, type MenuItem,
} from '@/lib/data/business';
import { JsonLd } from '@/components/JsonLd';
import { isPromoted } from '@/lib/promotion';
import { DealPill, ShabbatPill, SponsoredPill } from '@/components/businesses/BizPills';
import { dealsByBusiness, type BusinessDeal } from '@/lib/data/deals';
import { jobsOfBusiness, type Job } from '@/lib/data/jobs';
import { dealTag } from '@/components/deals/labels';
import { DealTicket, JobRows } from './Blocks';
import { groupMembers } from '@/lib/data/facebook-group';
import { GroupStrip } from '@/components/group/GroupStrip';
import { faqFromText, faqPage, type TextFaq } from '@/lib/faq';
import { businessFaq, internationalPhone, isFood, schemaType, streetOf, type Faq as FaqItem } from '@/lib/business-seo';
import { categoryPath } from '@/lib/routes';
import { directionsUrl, shownPhone, telNumber, waNumber, withoutMarks } from '@/lib/contact';
import { BusinessUI, BackButton, CallMenu, CoverPhoto, ExpandableText, GalleryStrip, PhotoThumb, ShareMenu, ShowAllPhotos, TrackedLink } from './ui';
import { DesktopReviews, PhoneReviews, type ReviewView } from './Reviews';
import { RateForm } from './RateForm';
import { AppAction, GetAppProvider } from '@/components/engage/GetApp';
import { storeLinks } from '@/lib/data/steps';
import { businessRecommendations } from '@/lib/data/recommendations';
import { BusinessRecommendations } from '@/components/recommendations/BusinessRecommendations';
import { GoogleHours } from './GoogleHours';
import { LiveStatus } from './OpenStatus';
import { ActionBar, CompactBar, HoursList, SaveButton, SectionTabs, type DayRow } from './bars';
import { readHoursText, spansOf, weekOf, type Spans } from '@/lib/hours';
import type { Saved } from '@/lib/saved';
import { BusinessMap } from './BusinessMap';
import { AccessibleMark, ShareMark, WhatsAppMark, DirectionMark } from './icons';
import {
  clock, closing, dirOf, initials, kosherLabel, price, reviewDate, shownUrl, sized, webLink,
} from './format';

/** The city as the old site's structured data named it (build_seo_pages.py). */
const CITY = 'מודיעין-מכבים-רעות';

type T = (he: string, en: string) => string;

const WEEKDAYS = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

/** The stored hours as schema.org's OpeningHoursSpecification. The table
 *  counts 0 = Sunday; a row without a day or a time is left out, as the
 *  page leaves it out. */
function openingHours(b: Business) {
  const byTime = new Map<string, string[]>();
  for (const h of b.business_hours ?? []) {
    if (h.day_of_week == null || h.day_of_week < 0 || h.day_of_week > 6 || !h.open_time || !h.close_time) continue;
    const key = `${h.open_time.slice(0, 5)}-${h.close_time.slice(0, 5)}`;
    const days = byTime.get(key) ?? [];
    if (!days.includes(WEEKDAYS[h.day_of_week])) days.push(WEEKDAYS[h.day_of_week]);
    byTime.set(key, days);
  }
  return [...byTime].map(([key, days]) => {
    const [opens, closes] = key.split('-');
    return { '@type': 'OpeningHoursSpecification', dayOfWeek: days, opens, closes };
  });
}

/** The hours as written (hours_text), where they read cleanly
 *  (readHoursText); a closed day is left out, which is how the schema says
 *  closed. */
function openingHoursFromText(text: string | null) {
  const byTime = new Map<string, string[]>();
  for (const { day, open, close } of readHoursText(text)?.openings ?? []) {
    const key = `${open}-${close}`;
    byTime.set(key, [...(byTime.get(key) ?? []), WEEKDAYS[day]]);
  }
  return [...byTime].map(([key, days]) => {
    const [opens, closes] = key.split('-');
    return { '@type': 'OpeningHoursSpecification', dayOfWeek: days, opens, closes };
  });
}

/** An address the panel keeps, as a link; null for none or for anything that
 *  is not a web address. */
const linkOf = (url: string | null): string | null => {
  const u = url?.trim();
  if (!u || /^(?!https?:)[a-z][a-z\d+.-]*:/i.test(u)) return null;
  return webLink(u);
};

/** The week for the hours table, Sunday first; null where it is not known
 *  day by day. */
function dayRows(b: Business, lang: Lang): DayRow[] | null {
  const week = weekOf(b);
  if (!week) return null;
  const he = lang === 'he';
  return (he ? ['יום ראשון', 'יום שני', 'יום שלישי', 'יום רביעי', 'יום חמישי', 'יום שישי', 'שבת'] : WEEKDAYS).map((label, day) => {
    const mine = week.filter((o) => o.day === day).sort((a, c) => a.open.localeCompare(c.open));
    return {
      day, label,
      hours: !mine.length ? null : mine.map((o) => (o.open === '00:00' && (o.close === '23:59' || o.close === '24:00')
        ? (he ? '24 שעות' : 'Open 24 hours') : `${clock(o.open, lang)} - ${clock(closing(o.close), lang)}`)).join(', '),
    };
  });
}

/** Everything the two layouts read, worked out once. */
type View = {
  /** The Facebook group's size, for the strip under the name. */
  members: number;
  /** Residents' recommendations of it; the block stands only with them. */
  recommended: Awaited<ReturnType<typeof businessRecommendations>>;
  b: Business; lang: Lang; he: boolean; t: T; path: string;
  name: string; heading: string; kind: string | null; about: string;
  /** The common questions at the end of the description, when it has them
   *  (faqFromText): [about] is then the text before them. */
  faq: TextFaq;
  /** The questions worked out from the row (businessFaq), printed once and
   *  said to Google from the same list. */
  faqs: FaqItem[];
  cover: string | null; photos: string[];
  /** The week's openings for the live status, and as the table prints them. */
  spans: Spans | null; days: DayRow[] | null; hoursText: string | null;
  reviews: ReviewView[]; menu: MenuItem[]; isPark: boolean; hasPlace: boolean;
  /** The business's own likes (00089). */
  likes: number;
  phone: string; website: string; whatsapp: string; instagram: string;
  /** The phone and the WhatsApp as their links take them; null for none. */
  tel: string | null; wa: string | null;
  /** Who reads the business's Messages; none for a park or a business no one runs. */
  owner: string | null;
  order: string | null; menuLink: string | null; reserve: string | null; directions: string | null;
  /** A paid place now (isPromoted). */
  promoted: boolean;
  /** Its deal running now and its open jobs; the blocks stand only with them. */
  deal: BusinessDeal | null; jobs: Job[];
  /** The businesses like it, with their cards' deals. */
  similar: { cards: BusinessCard[]; category: BusinessCategory | null; kinds: Record<string, Kind>; deals: Map<string, BusinessDeal> };
};

/** A business or park page — web_business_detail_screen.dart above 1100 px,
 *  business_detail_screen.dart below. [path] is the address it is read at
 *  (/business/<slug>/, or an old /professionals/<slug>/), for its H1, its
 *  structured data and its breadcrumb. */
export async function BusinessPage({ b, path }: { b: Business; path: string }) {
  const lang = await getLang();
  const t = tr(lang);
  const he = lang === 'he';
  const [gallery, raw, menuRows, kinds, similar, cuisines, deals, jobs, filed] = await Promise.all([
    businessGallery(b.id), businessReviews(b.id), businessMenu(b.id), primaryKinds(), similarBusinesses(b),
    b.kind === 'park' ? null : restaurantCuisines(b.id),
    dealsByBusiness(), b.kind === 'park' ? [] : jobsOfBusiness(b.id), businessCategorySlugs(b.id),
  ]);
  const replies = await reviewReplies(raw.map((r) => r.id));
  const recommended = await businessRecommendations(b.id);
  const [reviewCounts, replyCounts, stores, own, members] = await Promise.all([
    reactionCounts('review', raw.map((r) => r.id)),
    reactionCounts('comment', Object.values(replies).flat().map((x) => x.id)),
    storeLinks(),
    reactionCounts('business', [b.id]),
    groupMembers(),
  ]);
  const likes = own[b.id]?.likes ?? 0;
  const resident = t('תושב', 'Resident');

  const name = localName(b.name, b.name_en, lang);
  const k = kinds[b.id];
  const isPark = b.kind === 'park';
  const photos = gallery.map((p) => p.url);
  // A photo WordPress gave no alt text is described by the business's name.
  const alts = gallery.map((p) => p.alt ?? name);
  const full = b.full_description?.trim() || null;
  const faq = faqFromText((full ?? b.short_description ?? '').trim());
  const v: View = {
    b, lang, he, t, path, name, members, recommended,
    // Google reads the Hebrew page: WordPress's H1 where the address had one.
    heading: he ? h1For(path, b.name) : name,
    kind: k ? localName(k.category.name, k.category.name_en, lang) : null,
    about: faq.before,
    faq,
    faqs: [],
    cover: b.cover_url || b.og_image_url || null,
    photos,
    spans: spansOf(b),
    days: dayRows(b, lang),
    order: isPark ? null : linkOf(b.cta_order_url),
    menuLink: isPark ? null : linkOf(b.cta_menu_url),
    reserve: isPark ? null : linkOf(b.cta_reserve_url),
    // Google Maps, the client's choice of maps; none for a place with
    // neither a point nor a street address.
    directions: directionsUrl(b),
    promoted: isPromoted(b),
    deal: isPark ? null : deals.get(b.id) ?? null,
    jobs,
    similar: { ...similar, deals },
    hoursText: b.hours_text?.replace(/\r\n/g, '\n').trim() || null,
    reviews: raw.map((r) => {
      const author = r.author_name || r.profiles?.full_name || '';
      return {
        id: r.id, author: author || resident, initials: initials(author), date: reviewDate(r.created_at, lang),
        rating: r.rating, body: r.body ?? '', avatar: r.author_avatar_url || null, photos: r.photos ?? [],
        replies: (replies[r.id] ?? []).map((x) => ({
          id: x.id, author: x.author_name?.trim() || resident, date: reviewDate(x.created_at, lang), body: (x.body ?? '').trim(),
          likes: replyCounts[x.id]?.likes ?? 0,
        })),
        likes: reviewCounts[r.id]?.likes ?? 0,
        helpful: reviewCounts[r.id]?.helpful ?? 0,
        answer: r.admin_response?.trim()
          ? { body: r.admin_response.trim(), owner: !!b.owner_id && r.responded_by === b.owner_id }
          : null,
      };
    }),
    menu: menuRows.filter((m) => m.is_available !== false),
    likes,
    isPark,
    hasPlace: !!b.latitude && !!b.longitude,
    phone: isPark ? '' : shownPhone(b.phone),
    website: isPark ? '' : (b.website ?? '').trim(),
    whatsapp: isPark ? '' : shownPhone(b.whatsapp),
    tel: isPark ? null : telNumber(b.phone),
    wa: isPark ? null : waNumber(b.whatsapp),
    instagram: isPark ? '' : (b.instagram ?? '').trim(),
    owner: isPark ? null : b.owner_id,
  };

  v.faqs = businessFaq({
    name, he, address: b.address, days: v.days, saturday: v.days?.[6] ?? null, openOnShabbat: b.open_on_shabbat,
    phone: v.phone, website: v.website, order: v.order, menu: v.menuLink, reserve: v.reserve,
  });

  const image = b.og_image_url || b.cover_url;
  // The type its category names (Restaurant, BarOrPub, Dentist …); a park is
  // a Park, and any place with cuisines is at least a Restaurant.
  const type = isPark ? 'Park' : cuisines?.length ? 'Restaurant' : schemaType(filed);
  const ld: Record<string, unknown> = {
    '@context': 'https://schema.org', '@type': type,
    name: b.name, url: SITE_URL + href(path),
  };
  if (cuisines?.length) ld.servesCuisine = cuisines;
  const description = b.short_description?.replace(/\s+/g, ' ').trim();
  if (description) ld.description = description;
  const street = streetOf(b.address);
  if (street) ld.address = { '@type': 'PostalAddress', streetAddress: street, addressLocality: CITY, addressCountry: 'IL' };
  const telephone = internationalPhone(b.phone);
  if (v.tel && telephone) ld.telephone = telephone;
  if (b.latitude && b.longitude) ld.geo = { '@type': 'GeoCoordinates', latitude: b.latitude, longitude: b.longitude };
  if (image) ld.image = image;
  if (b.logo_url) ld.logo = b.logo_url;
  // The stars are the site's own approved reviews, counted here from the
  // rows (the client, 21 Dec — his answer to the 10 Dec one, which left
  // them out): only a business with at least one has a rating.
  if (!isPark && raw.length > 0) {
    const sum = raw.reduce((n, r) => n + (r.rating ?? 0), 0);
    ld.aggregateRating = { '@type': 'AggregateRating', ratingValue: Math.round((sum / raw.length) * 10) / 10, reviewCount: raw.length };
  }
  // The hours the panel keeps (not Google's, which the page reads live), so
  // search can show them under the result; days with the same hours share
  // one entry.
  // Where the panel has no day-by-day rows, the hours as written, when they
  // read cleanly (most businesses keep only those).
  const spec = openingHours(b);
  const fromText = spec.length ? [] : openingHoursFromText(v.hoursText);
  if (spec.length || fromText.length) ld.openingHoursSpecification = spec.length ? spec : fromText;
  if (v.reserve && isFood(type)) ld.acceptsReservations = true;
  if (v.menuLink && isFood(type)) ld.hasMenu = v.menuLink;
  const actions = [
    v.reserve && { '@type': 'ReserveAction', target: v.reserve },
    v.order && { '@type': 'OrderAction', target: v.order },
  ].filter(Boolean);
  if (actions.length) ld.potentialAction = actions;
  // The business's social profiles, for Google to tie the page to them
  // (the client, 21 Dec: not its website). The panel keeps an Instagram
  // address and no Facebook one. A link with a query is a tracking link,
  // not a profile: left out.
  const links = [v.instagram].filter(Boolean).map(webLink).filter((u) => !u.includes('?'));
  if (links.length) ld.sameAs = links;
  const section: [string, string] = path.startsWith('/professionals/')
    ? ['אנשי מקצוע', '/professionals/']
    : isPark ? ['פארקים', '/parks/'] : ['עסקים', '/business/'];

  return (
    <BusinessUI businessId={b.id} photos={photos} alts={alts}>
      <GetAppProvider he={he} ios={stores.ios} android={stores.android}>
      <JsonLd data={[ld, breadcrumb([[SITE_NAME, '/'], section, [b.name, path]]), faqPage(v.faqs)].filter(Boolean)} />
      <div className="hidden desk:block"><Desktop v={v} /></div>
      <div className="desk:hidden"><Phone v={v} /></div>
      {/* Once, for both layouts: the same questions twice in the HTML would
          say each of them twice to Google. */}
      {v.faqs.length > 0 ? <Faq v={v} /> : <div className="hidden h-[120px] desk:block" />}
      </GetAppProvider>
    </BusinessUI>
  );
}

// ═══════════════════════════ Desktop ═══════════════════════════

const title = 'font-nunito text-2xl font-semibold text-midblue';

function Desktop({ v }: { v: View }) {
  const { b, t, he } = v;
  const { cards: more, kinds, deals } = v.similar;
  return (
    <>
      <Hero v={v} />
      <div className="wrap mt-14">
        <div className="flex items-start gap-12 min-[1660px]:gap-[136px]">
          <div className="flex min-w-0 flex-1 flex-col gap-14">
            <div className="flex flex-col gap-8 empty:hidden">
              {v.deal && <DealTicket deal={v.deal} lang={v.lang} className="max-w-[640px]" />}
              <Features b={b} t={t} he={he} />
              <GroupStrip placement="business" members={v.members} lang={v.lang} />
            </div>
            {v.about && <About v={v} />}
            {/* The menu the panel keeps — not a park's. */}
            {!v.isPark && v.menu.length > 0 && <DesktopMenu v={v} />}
            {v.photos.length > 0 && (
              <section>
                <h2 className={title}>{t('גלריית העסק', 'Business Gallery')}</h2>
                <div className="mt-[23px]"><GalleryStrip /></div>
              </section>
            )}
            {v.recommended.latest.length > 0 && (
              <BusinessRecommendations {...v.recommended} lang={v.lang} heading="h2" headingClass={title} className="max-w-[918px]" />
            )}
            <section className="max-w-[918px]">
              <h2 className={title}>{t('מה חושבים תושבי העיר?', 'What Locals Are Saying')}</h2>
              <RateForm businessId={b.id} lang={v.lang} className="mt-5 max-w-[640px]" />
              {/* No empty state (the client, 15 Dec): the heading and the
                  invitation stand alone until there is a review. */}
              {v.reviews.length > 0 && <div className="mt-[39px]"><DesktopReviews reviews={v.reviews} he={he} /></div>}
            </section>
            {v.jobs.length > 0 && (
              <section className="max-w-[918px]">
                <h2 className={title}>{jobsTitle(v)}</h2>
                <div className="mt-6"><JobRows jobs={v.jobs} lang={v.lang} /></div>
              </section>
            )}
          </div>
          <aside className="flex w-[376px] shrink-0 flex-col gap-5">
            <LocationCard v={v} />
            {!v.isPark && <MoreInfo v={v} />}
          </aside>
        </div>
      </div>
      {more.length > 0 && (
        <section className="wrap mt-16">
          <h2 className={title}>
            {similarTitle(v)}
          </h2>
          {/* Two across, three on a laptop, five on a wide screen — and only
              as many as fit one row. */}
          <ul className="mt-[30px] grid grid-cols-3 gap-6">
            {more.map((x) => <li key={x.id}><SmallCard x={x} kind={kinds[x.id]} deal={deals.get(x.id)} lang={v.lang} /></li>)}
          </ul>
          <AllInCategory v={v} />
        </section>
      )}
    </>
  );
}

const jobsTitle = (v: View) => v.t(`דרושים ב${v.name}`, `Jobs at ${v.name}`);

/** "עוד פיצריות במודיעין": the row of similar businesses, by the category
 *  they share, in the panel's own words for it. */
const similarTitle = ({ similar: { category: c }, lang, t }: View) =>
  (c ? t(`עוד ${c.name}`, `More: ${localName(c.name, c.name_en, lang)}`) : '');

/** The link under the row of similar businesses: all of the category. */
function AllInCategory({ v, className = '' }: { v: View; className?: string }) {
  const c = v.similar.category;
  if (!c) return null;
  const name = localName(c.name, c.name_en, v.lang);
  return (
    <p className={`mt-6 ${className}`}>
      <Link prefetch={false} href={href(categoryPath(c.slug))} className="font-semibold text-midblue underline-offset-4 hover:underline">
        {v.t(`לכל ${c.name} ←`, `All ${name} →`)}
      </Link>
    </p>
  );
}

/** The cover across the page, the logo and the name over it. */
function Hero({ v }: { v: View }) {
  const { b, t, he } = v;
  const kosher = kosherLabel(b.kosher_level);
  const facts = [v.kind, kosher ? t('כשר', 'Kosher') : null].filter(Boolean).join(' · ');
  const cover = v.cover ?? v.photos[0] ?? null;
  const count = b.review_count ?? 0;
  return (
    <section className="relative h-[550px] overflow-hidden bg-gradient-to-r from-[#0058B5] to-[#010A36]">
      {cover && <CoverPhoto src={sized(cover, 1440)} alt={v.name} side={he ? 'left' : 'right'} />}
      {/* The design darkens the half the name sits on, fading to clear. The
          Flutter page meant to and drew nothing (an empty box sized itself
          to no height); mirrored for Hebrew, the name lands on another part
          of the photo, so the darkening is what keeps it readable. */}
      <div className="absolute inset-y-0 start-0 w-1/2"
        style={{ backgroundImage: `linear-gradient(to ${he ? 'left' : 'right'}, rgba(0,0,0,.8) 1.2%, rgba(0,0,0,.8) 52.3%, rgba(0,0,0,0))` }} />
      <div className="wrap relative h-full"><div className="relative h-full">
        <div className="absolute inset-x-0 top-[96px] flex items-start gap-[33px]">
          <HeroLogo url={b.logo_url} isPark={v.isPark} />
          <div className="min-w-0 flex-1">
            <p role="heading" aria-level={1} dir={dirOf(v.heading)} className="line-clamp-2 font-nunito text-[48px] font-semibold leading-[1.23] text-white">{v.heading}</p>
            {(facts || v.promoted) && <p className="mt-3.5 flex items-center gap-3 text-base text-white">{facts}{v.promoted && <SponsoredPill lang={v.lang} className="border border-white/40" />}</p>}
            <div className="mt-6 flex gap-4">
              {count > 0 && <GlassPill icon="/web/business/star14.svg" label={t(`${(b.rating ?? 0).toFixed(1)} · ${count} ביקורות`, `${(b.rating ?? 0).toFixed(1)} · ${count} reviews`)} />}
              {kosher && <GlassPill icon="/web/business/check14.svg" label={he ? kosher : 'Kosher'} />}
              {/* The app's 👍 beside the rating (00089); liking is the app's. */}
              <AppAction label={t('לייק', 'Like')} className="flex items-center gap-[7px] rounded-full border border-white/50 bg-white/10 px-3 py-2 text-sm text-white hover:bg-white/20">
                <Like1 aria-hidden size={14} color="#FFFFFF" />{v.likes > 0 ? v.likes : t('לייק', 'Like')}
              </AppAction>
            </div>
            <p className="mt-6 flex min-h-5 items-center gap-3 text-base text-white">
              <LiveStatus hours={v.spans} lang={v.lang} dark />
              {(v.days || v.hoursText) && <a href="#hours" className="shrink-0 text-sm underline">{t('כל שעות הפעילות', 'See all hours')}</a>}
            </p>
            {b.address && (
              <p className="mt-3 flex items-center gap-2 text-sm font-medium text-white">
                <img src="/web/business/pin.svg" alt="" width={12} height={16} className="mx-0.5" />
                <span dir={dirOf(b.address)} className="truncate">{b.address}</span>
              </p>
            )}
            <HeroActions v={v} />
          </div>
        </div>
        {v.photos.length > 0 && (
          <div className="absolute end-0 top-[486px]"><ShowAllPhotos label={t('כל התמונות', 'Show all photos')} /></div>
        )}
      </div></div>
    </section>
  );
}

/** The ways to reach the place, under its name: order first where there is a
 *  link for it, else the phone. */
function HeroActions({ v }: { v: View }) {
  const { t, he } = v;
  const base = 'flex h-11 items-center gap-2 rounded-full px-5 text-sm font-medium';
  const solid = `${base} bg-white text-midblue hover:bg-white/90`;
  const glass = `${base} border border-white/50 bg-black/45 text-white hover:bg-black/60`;
  return (
    <div className="mt-6 flex flex-wrap gap-3">
      {v.order && <TrackedLink stat="order" href={v.order} className={solid}><ShoppingBag aria-hidden size={18} color="currentColor" />{orderLabel(v.order, t)}</TrackedLink>}
      {v.tel && <CallMenu phone={v.phone} he={he}><span className={v.order ? glass : solid}><Call aria-hidden size={18} color="currentColor" />{t('התקשרו', 'Call')}</span></CallMenu>}
      {v.wa && <TrackedLink stat="whatsapp" href={`https://wa.me/${v.wa}`} className={glass}><WhatsAppMark size={20} />{t('וואטסאפ', 'WhatsApp')}</TrackedLink>}
      {v.menuLink && <TrackedLink stat="menu" href={v.menuLink} className={glass}><MenuBoard aria-hidden size={18} color="currentColor" />{t('תפריט', 'Menu')}</TrackedLink>}
      {v.reserve && <TrackedLink stat="reserve" href={v.reserve} className={glass}><Calendar aria-hidden size={18} color="currentColor" />{t('הזמנת שולחן', 'Book a table')}</TrackedLink>}
      {v.directions && <TrackedLink stat="directions" href={v.directions} className={glass}><DirectionMark size={16} />{t('ניווט', 'Navigate')}</TrackedLink>}
      {v.website && <TrackedLink stat="website" href={webLink(v.website)} className={glass}><Global aria-hidden size={18} color="currentColor" />{t('אתר', 'Website')}</TrackedLink>}
      <SaveButton item={savedOf(v)} lang={v.lang} className="grid size-11 place-items-center rounded-full border border-white/50 bg-black/45 text-white hover:bg-black/60" />
    </div>
  );
}

const savedOf = (v: View): Saved => ({ id: v.b.id, href: href(`/business/${v.b.slug || v.b.id}/`), name: v.name, kind: v.kind ?? '', image: v.b.logo_url || v.cover });

/** Wolt by its name, which people look for; plain words for anything else. */
const orderLabel = (url: string, t: T) => (/^https?:\/\/([\w-]+\.)*wolt\.com(\/|$)/i.test(url) ? t('הזמנה בוולט', 'Order on Wolt') : t('הזמנה אונליין', 'Order online'));

/** What the place offers, as icons with their words; only the true ones. */
function Features({ b, t, he, className = '' }: { b: Business; t: T; he: boolean; className?: string }) {
  const kosher = kosherLabel(b.kosher_level);
  const c = { size: 18, color: '#123A72' };
  const all: [React.ReactNode, string][] = [
    b.has_delivery && [<TruckFast aria-hidden key="i" {...c} />, t('משלוחים', 'Delivery')],
    b.open_on_shabbat && [<Clock aria-hidden key="i" {...c} />, t('פתוח בשבת', 'Open on Shabbat')],
    b.has_takeaway && [<Bag2 aria-hidden key="i" {...c} />, t('איסוף עצמי', 'Takeaway')],
    kosher && [<Verify aria-hidden key="i" {...c} />, !he ? 'Kosher' : kosher === 'כשר' ? kosher : `כשר · ${kosher}`],
    b.has_parking && [<Car aria-hidden key="i" {...c} />, t('חניה', 'Parking')],
    b.is_accessible && [<AccessibleMark key="i" size={18} className="text-midblue" />, t('נגיש', 'Accessible')],
    b.has_outdoor && [<Sun1 aria-hidden key="i" {...c} />, t('ישיבה בחוץ', 'Outdoor seating')],
    b.pet_friendly && [<Pet aria-hidden key="i" {...c} />, t('ידידותי לחיות מחמד', 'Pet friendly')],
  ].filter(Boolean) as [React.ReactNode, string][];
  if (!all.length) return null;
  return (
    <ul className={`flex flex-wrap gap-x-5 gap-y-2.5 text-sm text-[#3D3D3D] ${className}`}>
      {all.map(([icon, label]) => <li key={label} className="flex items-center gap-1.5">{icon}{label}</li>)}
    </ul>
  );
}

/** The logo in a circle 140 across, whole: a square one fills it with no
 *  white ring (the client, TestFlight 11 Oct), a wide one is shown across it
 *  rather than cropped to its middle letters (the client, 29 Oct); a park's
 *  badge, or the shop mark, where there is none. */
function HeroLogo({ url, isPark }: { url: string | null; isPark: boolean }) {
  return (
    <span className="flex size-[140px] shrink-0 items-center justify-center overflow-hidden rounded-full bg-white">
      {url ? <img src={sized(url, 140)} alt="" className="size-full object-contain" />
        : isPark ? <img src="/icons/m_municipal_parks.svg" alt="" width={56} height={56} />
          : <Shop aria-hidden size={48} color="#123A72" />}
    </span>
  );
}

function GlassPill({ icon, label }: { icon: string; label: string }) {
  return (
    <span className="flex items-center gap-[7px] rounded-full border border-white/50 bg-white/10 px-3 py-2 text-sm text-white">
      <img src={icon} alt="" width={14} height={14} />{label}
    </span>
  );
}

/** About, paragraph by paragraph, each in its own direction. */
function About({ v }: { v: View }) {
  const paragraphs = v.about.split(/\n\s*\n/).map((p) => p.trim()).filter(Boolean);
  return (
    <section className="max-w-[896px]">
      <h2 className={title}>{v.t(`אודות ${v.name}`, `About ${v.name}`)}</h2>
      <div className="mt-6 flex flex-col gap-[18px]">
        {paragraphs.map((p, i) => <p key={i} dir={dirOf(p)} className="whitespace-pre-line text-base leading-[1.6] text-[#3D3D3D]">{p}</p>)}
      </div>
    </section>
  );
}

/** The business's common questions, printed once for both layouts. Each
 *  answer is the same text the FAQPage data says. */
function Faq({ v }: { v: View }) {
  const { faq, name, t } = v;
  const heading = t(`שאלות נפוצות על ${name}`, `Frequently asked questions about ${name}`);
  return (
    <section className="wrap pb-24 desk:pb-[120px]">
      <div className="max-w-[896px] px-4 desk:px-0">
        <h2 dir={dirOf(heading)} className={`${title} !text-lg desk:!text-2xl`}>{heading}</h2>
        <div className="mt-4 divide-y divide-line border-y border-line desk:mt-6">
          {v.faqs.map((q, i) => (
            <details key={i} className="group">
              <summary className="flex cursor-pointer list-none items-center justify-between gap-4 py-3.5 desk:py-4 [&::-webkit-details-marker]:hidden">
                <h3 dir={dirOf(q.question)} className="text-sm font-semibold text-[#1F1F1F] desk:text-lg desk:text-black">{q.question}</h3>
                <ArrowDown2 size={18} color="#123A72" aria-hidden className="shrink-0 transition-transform group-open:rotate-180" />
              </summary>
              <p dir={dirOf(q.answer)} className="whitespace-pre-line pb-4 text-sm leading-[1.6] text-[#3D3D3D] desk:text-base">{q.answer}</p>
            </details>
          ))}
        </div>
        {faq.after && <p dir={dirOf(faq.after)} className="mt-4 whitespace-pre-line text-xs leading-[1.6] text-[#6D6D6D] desk:text-sm">{faq.after}</p>}
      </div>
    </section>
  );
}

/** Items grouped by the heading the panel gave them, in its order. */
function sections(items: MenuItem[], trim: boolean): [string, MenuItem[]][] {
  const by = new Map<string, MenuItem[]>();
  for (const i of items) {
    const key = trim ? (i.section ?? '').trim() : (i.section ?? '');
    by.set(key, [...(by.get(key) ?? []), i]);
  }
  return [...by.entries()];
}

function DesktopMenu({ v }: { v: View }) {
  return (
    <section>
      <h2 className={title}>{v.t('תפריט', 'Menu')}</h2>
      {sections(v.menu, true).map(([sec, items]) => (
        <div key={sec}>
          {sec && <h3 className="mt-5 text-lg font-semibold text-black">{sec}</h3>}
          <ul className="mt-2">
            {items.map((i) => (
              <li key={i.id} className="flex items-start gap-4 border-b border-line py-3">
                <div className="min-w-0 flex-1">
                  <p className="text-base font-medium text-black">{i.name}</p>
                  {i.description?.trim() && <p className="mt-1 text-sm text-[#6D6D6D]">{i.description.trim()}</p>}
                </div>
                {price(i.price_agorot) && <span className="text-base font-semibold text-black">{price(i.price_agorot)}</span>}
              </li>
            ))}
          </ul>
        </div>
      ))}
    </section>
  );
}

/** Waze and Google Maps: the links the panel keeps, else made from the
 *  place's point or address. */
function NavLinks({ v, className = '' }: { v: View; className?: string }) {
  const { b } = v;
  const waze = linkOf(b.waze_url)
    ?? (v.hasPlace ? `https://waze.com/ul?ll=${b.latitude},${b.longitude}&navigate=yes`
      // Only where the address says more than the city (directionsUrl).
      : v.directions && b.address ? `https://waze.com/ul?q=${encodeURIComponent(/מודיעין|modi'?in/i.test(b.address) ? withoutMarks(b.address) : `${withoutMarks(b.address)}, מודיעין`)}&navigate=yes` : null);
  const google = linkOf(b.google_maps_url) ?? v.directions;
  if (!waze && !google) return null;
  const pill = 'flex h-11 flex-1 items-center justify-center rounded-full border border-midblue px-4 text-sm font-medium text-midblue hover:bg-midblue/5';
  return (
    <div className={`flex gap-2 ${className}`}>
      {waze && <TrackedLink stat="directions" href={waze} className={pill}>Waze</TrackedLink>}
      {google && <TrackedLink stat="directions" href={google} className={pill}>Google Maps</TrackedLink>}
    </div>
  );
}

/** Location & Hours: the address, the map, and the hours — the days the
 *  business published, else its hours as written, else Google's. */
function LocationCard({ v }: { v: View }) {
  const { b, t, he } = v;
  return (
    <div id="hours" className="scroll-mt-24 rounded-xl border border-line bg-white py-4">
      <div className="px-5">
        <h2 className="font-nunito text-xl font-semibold text-midblue">{t('מיקום ושעות', 'Location & Hours')}</h2>
        {b.address && <p dir={dirOf(b.address)} className={`mt-1.5 text-sm text-[#6D6D6D] ${he ? 'text-right' : 'text-left'}`}>{b.address}</p>}
      </div>
      {v.hasPlace && <BusinessMap businessId={b.id} lat={b.latitude!} lng={b.longitude!} lang={v.lang} label={t('פתיחה ב-Google Maps', 'Open in Google Maps')} />}
      <NavLinks v={v} className="mt-4 px-5" />
      {v.days ? (
        <div className="mt-4 px-2"><HoursList rows={v.days} closed={t('סגור', 'Closed')} /></div>
      ) : v.hoursText ? (
        // As the business wrote them: read into rows they would be guesses.
        <div className="mt-4 px-5">
          <p className="text-sm font-semibold text-[#3D3D3D]">{t('שעות פתיחה', 'Opening hours')}</p>
          <div className="mt-2"><HoursLines text={v.hoursText} he={he} /></div>
        </div>
      ) : b.google_place_id ? (
        <GoogleHours placeId={b.google_place_id} lang={v.lang} />
      ) : null}
    </div>
  );
}

/** Each line in its own direction, all at the page's start edge: a line of
 *  only times set right to left would read "18:00 - 08:00". */
function HoursLines({ text, he }: { text: string; he: boolean }) {
  return (
    <>
      {text.split('\n').map((line, i) => (
        <p key={i} dir={dirOf(line)} className={`min-h-[1.6em] text-sm font-medium leading-[1.6] text-[#3D3D3D] ${he ? 'text-right' : 'text-left'}`}>{line}</p>
      ))}
    </>
  );
}

function InfoRow({ icon, label, value, blue = false, external = false }: { icon: React.ReactNode; label: string; value: string; blue?: boolean; external?: boolean }) {
  return (
    <span className="flex items-center gap-4">
      <span className="flex size-5 shrink-0 items-center justify-center">{icon}</span>
      <span className="min-w-0 flex-1">
        <span className="block text-sm text-[#5D5D5D]">{label}</span>
        <span className="mt-1 flex items-center gap-1.5">
          <span dir="ltr" className={`truncate text-[15px] font-medium ${blue ? 'text-midblue' : 'text-black'}`}>{value}</span>
          {external && <img src="/web/business/external.svg" alt="" width={16} height={16} />}
        </span>
      </span>
    </span>
  );
}

/** More Info: website, phone, WhatsApp, Instagram, share. */
function MoreInfo({ v }: { v: View }) {
  const { t, he } = v;
  return (
    <div className="flex flex-col gap-5 rounded-xl border border-line p-6">
      <h2 className="mb-1 font-nunito text-xl font-semibold text-midblue">{t('מידע נוסף', 'More Info')}</h2>
      {v.owner && (
        <MessageBusiness lang={v.lang} businessId={v.b.id} ownerId={v.owner} className="text-start">
          <InfoRow icon={<MessageText aria-hidden size={20} color="#123A72" />} label={t('הודעה', 'Message')} value={t('כתבו לעסק', 'Write to the business')} />
        </MessageBusiness>
      )}
      {v.website && (
        <TrackedLink stat="website" href={webLink(v.website)}>
          <InfoRow icon={<img src="/web/business/website.svg" alt="" width={20} height={20} />} label={t('אתר', 'Website')} value={shownUrl(v.website)} blue external />
        </TrackedLink>
      )}
      {v.tel && (
        <CallMenu phone={v.phone} he={he}>
          <InfoRow icon={<img src="/web/business/call.svg" alt="" width={20} height={20} />} label={t('טלפון', 'Call')} value={v.phone} />
        </CallMenu>
      )}
      {v.wa && (
        <TrackedLink stat="whatsapp" href={`https://wa.me/${v.wa}`}>
          <InfoRow icon={<WhatsAppMark size={20} />} label="WhatsApp" value={v.whatsapp} />
        </TrackedLink>
      )}
      {v.instagram && (
        <TrackedLink stat="instagram" href={webLink(v.instagram)}>
          <InfoRow icon={<img src="/web/business/website.svg" alt="" width={20} height={20} />} label="Instagram" value={shownUrl(v.instagram)} blue external />
        </TrackedLink>
      )}
      <ShareMenu title={v.name} he={he}>
        <InfoRow icon={<ShareMark size={20} className="text-black" />} label={t('שיתוף', 'Share')} value={t('שלחו את העמוד', 'Send this page')} />
      </ShareMenu>
    </div>
  );
}

const BADGES: Record<string, [string, string]> = {
  'cafe-bakery': ['card_badge_ring.svg', 'card_badge_cafe.svg'],
  restaurants: ['card_badge_ring_green.svg', 'card_badge_restaurant.svg'],
};

/** A neighbour's card: photo, the round badge on its edge, name, kind,
 *  address, rating. */
function SmallCard({ x, kind, deal, lang }: { x: BusinessCard; kind?: Kind; deal?: BusinessDeal; lang: Lang }) {
  const name = localName(x.name, x.name_en, lang);
  const subtitle = kind ? localName(kind.category.name, kind.category.name_en, lang) : (x.short_description ?? x.full_description ?? '');
  const address = x.address || (x.neighborhoods ? localName(x.neighborhoods.name, x.neighborhoods.name_en, lang) : '');
  const badge = kind ? BADGES[kind.rootSlug] : undefined;
  const photo = x.cover_url || x.og_image_url || x.logo_url;
  return (
    <Link prefetch={false} href={href(`/business/${x.slug || x.id}/`)} className="flex h-[348px] flex-col overflow-hidden rounded-xl border border-line bg-white">
      <span className="relative flex h-[200px] shrink-0 items-center justify-center bg-gradient-to-r from-[#0058B5] to-[#010A36]">
        {photo ? <img src={sized(photo, 320)} alt="" loading="lazy" className="size-full object-cover" /> : <Shop aria-hidden size={40} color="rgba(255,255,255,0.6)" />}
        {isPromoted(x) && <SponsoredPill lang={lang} className="absolute start-3 top-3" />}
        {deal ? <DealPill label={dealTag(deal, lang)} className="absolute bottom-3 start-3" />
          : x.open_on_shabbat && <ShabbatPill lang={lang} className="absolute bottom-3 start-3" />}
      </span>
      <span className="relative flex-1 p-4">
        {badge && (
          <span className="absolute -top-[22px] end-3.5 flex size-11 items-center justify-center">
            <img src={`/web/home/${badge[0]}`} alt="" className="absolute inset-0 size-11" />
            <img src={`/web/home/${badge[1]}`} alt="" width={20} height={20} className="relative" />
          </span>
        )}
        <span className="block h-[50px]">
          <span dir={dirOf(name)} className="block truncate font-nunito text-xl font-semibold leading-[1.25] text-navy">{name}</span>
          <span dir={dirOf(subtitle)} className="mt-2 block truncate text-sm leading-[1.21] text-[#5F5E5A]">{subtitle}</span>
        </span>
        {address && (
          <span className="mt-4 flex items-center gap-2">
            <img src="/web/home/card_pin.svg" alt="" width={12} height={16} className="mx-0.5" />
            <span dir={dirOf(address)} className={`min-w-0 flex-1 truncate text-sm leading-[1.21] text-[#5F5E5A] ${lang === 'he' ? 'text-right' : 'text-left'}`}>{address}</span>
          </span>
        )}
        <span className="mt-4 flex items-center gap-2 text-sm leading-[1.21]">
          <LiveStatus hours={spansOf(x)} lang={lang} />
          {(x.review_count ?? 0) > 0 && <><img src="/web/home/card_star.svg" alt="" width={16} height={16} /><span className="font-medium text-black">{(x.rating ?? 0).toFixed(1)}</span><span className="text-[#6D6D6D]">({x.review_count})</span></>}
        </span>
      </span>
    </Link>
  );
}

// ═══════════════════════════ Phone ═══════════════════════════

const phoneTitle = 'text-base font-semibold text-[#1F1F1F]';

/** A section title in the phone's copy of the page. Both layouts are in the
 *  HTML, one hidden by the width, so real h2s here would give every heading
 *  twice — "אודות …" and "מה חושבים תושבי העיר?" each appeared two times
 *  (the client, 13 Dec). The desktop's h2s are the page's outline; here a
 *  heading role keeps the titles headings to a screen reader on a phone,
 *  where only this copy shows. */
function PhoneHeading({ level, className, children }: { level: 2 | 3; className?: string; children: React.ReactNode }) {
  return <p role="heading" aria-level={level} className={className}>{children}</p>;
}

/** The phone's page, in the client's order (15 Dec): the cover with the name
 *  and whether it is open, the ways to act, what it offers, the group's
 *  strip, the tabs, then the sections they lead to. Nothing is drawn for
 *  what the business does not have. */
function Phone({ v }: { v: View }) {
  const { b, t, he } = v;
  const count = b.review_count ?? 0;
  const neighborhood = b.neighborhoods ? localName(b.neighborhoods.name, b.neighborhoods.name_en, v.lang) : '';
  const street = b.address?.trim() || neighborhood;
  const hasMenu = !v.isPark && v.menu.length > 0;
  const hasHours = !!(v.days || v.hoursText || b.google_place_id);
  const hasPlace = hasHours || !!b.address?.trim() || v.hasPlace;
  const about = v.about || null;
  const tabs = [
    ...(about !== null ? [{ id: 'p-about', label: t('סקירה', 'Overview') }] : []),
    ...(hasMenu ? [{ id: 'p-menu', label: t('תפריט', 'Menu') }] : []),
    ...(v.photos.length ? [{ id: 'p-photos', label: t('תמונות', 'Photos') }] : []),
    { id: 'p-reviews', label: t('ביקורות', 'Reviews') },
    ...(hasPlace ? [{ id: 'p-hours', label: hasHours ? t('שעות', 'Hours') : t('מיקום', 'Location') }] : []),
  ];
  const round = 'grid size-11 place-items-center rounded-full bg-white text-[#3D3D3D]';
  const section = 'scroll-mt-16 border-b border-line py-6';

  return (
    <div>
      <CompactBar hero="p-hero" name={v.name} logo={b.logo_url} hours={v.spans} lang={v.lang} />
      <div id="p-hero" className="relative flex min-h-[336px] flex-col justify-between overflow-hidden bg-gradient-to-b from-[#0058B5] to-[#010A36]">
        {v.cover && <CoverPhoto src={sized(v.cover, 430)} alt={v.name} />}
        {/* Dark enough under the words to read them on any photograph. */}
        <div className="absolute inset-0 bg-[linear-gradient(to_top,rgba(6,12,32,0.94)_0%,rgba(6,12,32,0.82)_38%,rgba(6,12,32,0.12)_72%,rgba(6,12,32,0.28)_100%)]" />
        <div className="relative flex items-center gap-2 p-3">
          <BackButton fallback={href('/business/')} label={t('חזרה', 'Back')} />
          <span className="flex-1" />
          <SaveButton item={savedOf(v)} lang={v.lang} className={round} />
          <ShareMenu title={v.name} he={he} nativeFirst><span className={round}><Export aria-hidden size={20} color="currentColor" /></span></ShareMenu>
        </div>
        <div className="relative px-4 pb-5 pt-24">
          <p className="flex flex-wrap items-center gap-2 text-white">
            {v.kind && <span className="rounded-full bg-[#0033AC] px-2.5 py-1.5 text-xs font-medium leading-[15px]">{v.kind}</span>}
            {v.promoted && <SponsoredPill lang={v.lang} className="border border-white/40" />}
            {count > 0 && (
              <span className="flex items-center gap-1 text-sm font-medium"><Star1 aria-hidden size={16} color="#FFC107" variant="Bold" />{(b.rating ?? 0).toFixed(1)} <span className="font-normal text-white/85">({count})</span></span>
            )}
          </p>
          <div className="mt-3 flex items-center gap-3">
            {b.logo_url && (
              <span className="grid size-16 shrink-0 place-items-center overflow-hidden rounded-full bg-white">
                <img src={sized(b.logo_url, 64)} alt="" className="size-full object-contain" />
              </span>
            )}
            <h1 dir={dirOf(v.heading)} className={`min-w-0 flex-1 break-words font-nunito text-[26px] font-semibold leading-tight text-white ${he ? 'text-right' : 'text-left'}`}>{v.heading}</h1>
          </div>
          <p className="mt-3 flex min-h-5 items-center gap-2 text-sm text-white">
            <LiveStatus hours={v.spans} lang={v.lang} dark className="shrink-0" />
            {street && <span className="flex min-w-0 items-center gap-1"><Location aria-hidden size={16} color="currentColor" className="shrink-0" /><span dir={dirOf(street)} className="truncate">{street}</span></span>}
          </p>
        </div>
      </div>

      <PhoneActions v={v} />
      {v.deal && <DealTicket deal={v.deal} lang={v.lang} className="mx-4 mb-5" />}
      <Features b={b} t={t} he={he} className="px-4 pb-4" />
      <div className="px-4 pb-5"><GroupStrip placement="business" members={v.members} lang={v.lang} /></div>
      {tabs.length > 1 && <SectionTabs tabs={tabs} hero="p-hero" label={t('חלקי העמוד', 'Sections of the page')} />}

      {about !== null && (
        <div id="p-about" className="scroll-mt-16">
          {v.about && (
            <section className="mx-4 border-b border-line py-6">
              <PhoneHeading level={2} className={phoneTitle}>{t(`אודות ${v.name}`, `About ${v.name}`)}</PhoneHeading>
              <div className="mt-3"><ExpandableText text={v.about} more={t('הצג עוד', 'See more')} less={t('הצג פחות', 'See less')} className="text-sm leading-[1.6] text-[#3D3D3D]" /></div>
            </section>
          )}
        </div>
      )}
      {hasMenu && (
        <section id="p-menu" className={section}>
          <PhoneHeading level={2} className={`px-4 ${phoneTitle}`}>{t('תפריט', 'Menu')}</PhoneHeading>
          <PhoneMenu v={v} />
        </section>
      )}
      {v.photos.length > 0 && (
        <section id="p-photos" className={section}>
          <PhoneHeading level={2} className={`px-4 ${phoneTitle}`}>{t('גלריית העסק', 'Business Gallery')}</PhoneHeading>
          <div className="mt-4 flex gap-2.5 overflow-x-auto px-4 [scrollbar-width:none]">
            {v.photos.map((_, i) => <PhotoThumb key={i} index={i} width={140} className="size-[140px] rounded-xl" />)}
          </div>
        </section>
      )}
      {hasPlace && (
        <section id="p-hours" className={`${section} px-4`}>
          <PhoneHeading level={2} className={phoneTitle}>{hasHours ? t('שעות ומיקום', 'Hours & Location') : t('מיקום', 'Location')}</PhoneHeading>
          <div className="mt-4 overflow-hidden rounded-xl border border-line">
            {v.hasPlace && <BusinessMap phone businessId={b.id} lat={b.latitude!} lng={b.longitude!} lang={v.lang} label={t('פתיחה ב-Google Maps', 'Open in Google Maps')} className="h-[150px]" />}
            <div className="p-4">
              {b.address?.trim() && <p dir={dirOf(b.address)} className={`text-sm font-medium text-ink ${he ? 'text-right' : 'text-left'}`}>{b.address}</p>}
              {b.neighborhood_id && neighborhood && (
                <Link href={href(`/neighborhood/${b.neighborhood_id}/`)} className="flex min-h-11 items-center gap-2 text-sm font-medium text-midblue">
                  <Buildings2 aria-hidden size={16} color="#123A72" /><span className="truncate">{neighborhood}</span><ArrowLeft2 aria-hidden size={14} color="#123A72" className="ltr:-scale-x-100" />
                </Link>
              )}
              <NavLinks v={v} className="mt-3" />
              {v.days ? <div className="-mx-2 mt-4"><HoursList rows={v.days} closed={t('סגור', 'Closed')} /></div>
                : v.hoursText ? (
                  <div className="mt-4">
                    <PhoneHeading level={3} className="text-sm font-semibold text-[#1F1F1F]">{t('שעות פתיחה', 'Opening hours')}</PhoneHeading>
                    <div className="mt-2"><HoursLines text={v.hoursText} he={he} /></div>
                  </div>
                ) : b.google_place_id ? <GoogleHours placeId={b.google_place_id} lang={v.lang} phone /> : null}
            </div>
          </div>
        </section>
      )}
      {v.recommended.latest.length > 0 && (
        <BusinessRecommendations {...v.recommended} lang={v.lang} heading="p" headingClass={phoneTitle} className="border-b border-line px-4 py-6" />
      )}
      <section id="p-reviews" className="scroll-mt-16 py-6">
        <PhoneHeading level={2} className={`px-4 ${phoneTitle}`}>{t('מה חושבים תושבי העיר?', 'What Locals Are Saying')}</PhoneHeading>
        <RateForm businessId={b.id} lang={v.lang} className="mx-4 mt-4" />
        {v.reviews.length > 0 && <div className="mb-4 mt-4"><PhoneSummary v={v} /></div>}
        <div className="mt-2"><PhoneReviewList v={v} /></div>
      </section>
      {v.jobs.length > 0 && (
        <section id="p-jobs" className="border-t border-line px-4 py-6">
          <PhoneHeading level={2} className={phoneTitle}>{jobsTitle(v)}</PhoneHeading>
          <div className="mt-4"><JobRows jobs={v.jobs} lang={v.lang} /></div>
        </section>
      )}
      {v.similar.cards.length > 0 && (
        <section className="border-t border-line py-6">
          <PhoneHeading level={2} className={`px-4 ${phoneTitle}`}>{similarTitle(v)}</PhoneHeading>
          <ul className="mt-4 flex snap-x scroll-px-4 gap-3 overflow-x-auto px-4 [scrollbar-width:none]">
            {v.similar.cards.map((x) => <li key={x.id} className="w-[270px] shrink-0 snap-start"><SmallCard x={x} kind={v.similar.kinds[x.id]} deal={v.similar.deals.get(x.id)} lang={v.lang} /></li>)}
          </ul>
          <AllInCategory v={v} className="px-4" />
        </section>
      )}
      <ActionBar tel={v.tel} wa={v.wa} directions={v.directions} lang={v.lang} />
    </div>
  );
}

/** The row of things to do, which scrolls sideways: order (solid) and the
 *  menu first. Calling and WhatsApp are in the bar at the foot. */
function PhoneActions({ v }: { v: View }) {
  const { t } = v;
  const pill = 'flex h-11 shrink-0 items-center gap-2 rounded-full border border-line bg-white px-4 text-sm font-medium text-ink';
  const c = { size: 18, color: 'currentColor' };
  return (
    <div className="flex gap-2 overflow-x-auto px-4 py-4 [scrollbar-width:none]">
      {v.order && <TrackedLink stat="order" href={v.order} className="flex h-11 shrink-0 items-center gap-2 rounded-full bg-midblue px-5 text-sm font-medium text-white"><ShoppingBag aria-hidden {...c} />{orderLabel(v.order, t)}</TrackedLink>}
      {v.menuLink && <TrackedLink stat="menu" href={v.menuLink} className={pill}><MenuBoard aria-hidden {...c} />{t('תפריט', 'Menu')}</TrackedLink>}
      {v.reserve && <TrackedLink stat="reserve" href={v.reserve} className={pill}><Calendar aria-hidden {...c} />{t('הזמנת שולחן', 'Book a table')}</TrackedLink>}
      {v.directions && <TrackedLink stat="directions" href={v.directions} className={pill}><DirectionMark size={16} />{t('ניווט', 'Navigate')}</TrackedLink>}
      {v.website && <TrackedLink stat="website" href={webLink(v.website)} className={pill}><Global aria-hidden {...c} />{t('אתר', 'Website')}</TrackedLink>}
      {v.instagram && <TrackedLink stat="instagram" href={webLink(v.instagram)} className={pill}><Instagram aria-hidden {...c} />{t('אינסטגרם', 'Instagram')}</TrackedLink>}
      {v.owner && <MessageBusiness lang={v.lang} businessId={v.b.id} ownerId={v.owner} className={pill}><MessageText aria-hidden {...c} />{t('הודעה', 'Message')}</MessageBusiness>}
      {/* The app's 👍 (00089); liking is the app's. */}
      <AppAction label={t('לייק', 'Like')} className={pill}><Like1 aria-hidden {...c} />{v.likes > 0 ? v.likes : t('לייק', 'Like')}</AppAction>
    </div>
  );
}

/** The score and its spread; drawn only once someone has rated it. */
function PhoneSummary({ v }: { v: View }) {
  const { t } = v;
  const total = v.reviews.length;
  const avg = v.reviews.reduce((s, r) => s + r.rating, 0) / total;
  const pct = (score: number) => Math.round((v.reviews.filter((r) => r.rating === score).length / total) * 100);
  return (
    <div className="flex items-start gap-4 px-4">
      <div className="w-[153px] shrink-0 border-e border-line py-4 pe-4">
        <p className="text-[32px] font-semibold leading-tight text-black">{avg.toFixed(1)}</p>
        <PhoneStars value={Math.round(avg)} size={20} className="mt-4 gap-[5.83px]" />
        <p className="mt-4 text-xs text-[#3D3D3D]">{t(`מבוסס על ${total} ביקורות`, `Based on ${total} reviews`)}</p>
      </div>
      <div className="flex flex-1 flex-col gap-2">
        {[5, 4, 3, 2, 1].map((s) => (
          <div key={s} className="flex h-[22px] items-center">
            <span className="w-3 text-sm font-medium text-black">{s}</span>
            <Star1 aria-hidden size={12} color="#FFC107" variant="Bold" className="ms-2" />
            <span className="ms-[11px] h-1.5 flex-1 overflow-hidden rounded-md bg-line"><span className="block h-full rounded-md bg-turquoise" style={{ width: `${pct(s)}%` }} /></span>
            <span className="ms-[11px] w-[38px] text-end text-xs font-medium text-[#6D6D6D]">{pct(s)}%</span>
          </div>
        ))}
      </div>
    </div>
  );
}

function PhoneStars({ value, size, className = '' }: { value: number; size: number; className?: string }) {
  return (
    <span className={`flex ${className}`}>
      {[1, 2, 3, 4, 5].map((i) => <Star1 aria-hidden key={i} size={size} color={i <= value ? '#FFC107' : '#D1D1D1'} variant="Bold" />)}
    </span>
  );
}

/** The approved reviews and their residents' replies, sorted and loaded as
 *  the app's list (./Reviews PhoneReviews); an empty state when none. */
function PhoneReviewList({ v }: { v: View }) {
  return <PhoneReviews reviews={v.reviews} he={v.he} />;
}

function PhoneMenu({ v }: { v: View }) {
  return (
    <div className="p-4">
      {sections(v.menu, false).map(([sec, items]) => (
        <div key={sec} className="pt-2">
          {sec && <PhoneHeading level={3} className="mb-3 text-base font-semibold text-[#1F1F1F]">{sec}</PhoneHeading>}
          {items.map((i) => (
            <div key={i.id} className="flex items-start gap-3 pb-3">
              <div className="min-w-0 flex-1">
                <p className="text-sm text-[#3D3D3D]">{i.name}</p>
                {i.description && <p className="mt-0.5 text-xs text-[#6D6D6D]">{i.description}</p>}
              </div>
              {price(i.price_agorot) && <span className="text-sm font-medium text-black">{price(i.price_agorot)}</span>}
            </div>
          ))}
          <hr className="my-3 border-line" />
        </div>
      ))}
    </div>
  );
}
