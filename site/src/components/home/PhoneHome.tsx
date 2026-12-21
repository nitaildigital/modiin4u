import Link from 'next/link';
import { Calendar1, Clock, House2, Location, Maximize4, Star1, Verify } from 'iconsax-react';
import { tr, type Lang } from '@/lib/i18n';
import { href } from '@/lib/seo';
import {
  activeListings, bizDescription, bizImage, bizName, bizNeighborhood, catName, eventCategoryNames, eventPrice, eventTime,
  foodPlaces, homeArticles, kosherLabel, liveOffers, primaryCategories, roomsText, shekels, upcomingEvents,
} from '@/lib/data/home';
import { dayBadge, phoneDateLine, tintOf } from './format';
import { DealPill, ShabbatPill, SponsoredPill } from '@/components/businesses/BizPills';
import { LiveStatus } from '@/components/business/OpenStatus';
import { spansOf } from '@/lib/hours';
import { isPromoted } from '@/lib/promotion';
import { dealTag } from '@/components/deals/labels';
import { dealsByBusiness } from '@/lib/data/deals';
import { ownPhoto } from '@/lib/photos';
import { NearRow } from '@/components/near/NearRow';
import { NearButton } from '@/components/near/NearButton';
import { homeCommunity } from '@/lib/data/home';
import { CommunityBlock } from './CommunityBlock';
import { eventPath } from '@/lib/routes';

// How many cards a phone row carries. The app's rows scroll through every
// restaurant and every article; a page has to send what it shows, so the
// two long rows stop at a screenful's worth of swiping, with "See all" for
// the rest.
const ROW_RESTAURANTS = 20;
const ROW_NEWS = 12;

/** A row's heading and its "See all". */
function Header({ title, to, all, near }: { title: string; to: string; all: string; near?: [string, string] }) {
  return (
    <div className="flex items-center justify-between gap-2 px-4">
      <h2 className="text-base font-semibold leading-[1.21] text-[#1F1F1F]">{title}</h2>
      <span className="flex shrink-0 items-center gap-2.5">
        {/* "Near me": once the visitor allows it, the rows sort by distance. */}
        {near && <NearButton label={near[0]} done={near[1]} />}
        <Link prefetch={false} href={to} className="text-xs font-medium text-midblue">{all}</Link>
      </span>
    </div>
  );
}

/** One horizontal row of cards, swiped sideways. */
function Row({ children, gap = 'gap-3' }: { children: React.ReactNode; gap?: string }) {
  return (
    <div className={`mt-3 flex snap-x items-start overflow-x-auto px-4 pb-1 [scrollbar-width:none] [&::-webkit-scrollbar]:hidden ${gap}`}>
      {children}
    </div>
  );
}

/** The home page's phone layout below the header (home_screen.dart): the
 *  four shortcuts, restaurants, deals, events to come, apartments, and the
 *  latest news — a row only when it has something in it. */
export async function PhoneHome({ lang }: { lang: Lang }) {
  const t = tr(lang);
  const all = t('ראה הכל', 'See all');
  const near: [string, string] = [t('קרוב אליי', 'Near me'), t('לפי מרחק', 'By distance')];
  const [food, kinds, offers, events, eventCats, listings, articles, deals] = await Promise.all([
    foodPlaces(), primaryCategories(), liveOffers(), upcomingEvents(), eventCategoryNames(lang), activeListings(), homeArticles(ROW_NEWS),
    dealsByBusiness(),
  ]);

  // The four the app's frame has: Jobs in Deals' place, now that the site
  // has job pages (13 Oct).
  const shortcuts: [string, string, string][] = [
    [t('מסעדות', 'Restaurants'), 'restaurants', '/search-rest-modiin/'],
    [t('אירועים', 'Events'), 'events', '/events/'],
    [t('נדל"ן', 'Real estate'), 'realestate', '/search-apartments/'],
    [t('משרות', 'Jobs'), 'jobs', '/jobs/'],
  ];

  return (
    <div className="pb-8 desk:hidden">
      <h2 className="mt-[22px] px-4 text-base font-semibold leading-[1.21] text-[#1F1F1F]">{t('גלו את מודיעין', 'Discover Modiin')}</h2>
      <ul className="mt-4 grid grid-cols-4 px-3">
        {shortcuts.map(([label, icon, to]) => (
          <li key={icon}>
            <Link prefetch={false} href={to} className="flex flex-col items-center gap-2.5">
              <img src={`/icons/m_home_cat_${icon}.svg`} alt="" width={48} height={48} className="size-12" />
              <span className="max-w-full truncate text-sm font-medium leading-[1.21] text-[#3D3D3D]">{label}</span>
            </Link>
          </li>
        ))}
      </ul>

      {food.length > 0 && (
        <section className="mt-8">
          <Header title={t('מסעדות במודיעין', 'Restaurants in Modiin')} to="/search-rest-modiin/" all={all} near={near} />
          <Row>
            <NearRow points={food.slice(0, ROW_RESTAURANTS).map((b) => (b.latitude && b.longitude ? [b.latitude, b.longitude] : null))}>
            {food.slice(0, ROW_RESTAURANTS).map((b, i) => {
              const kind = kinds.get(b.id);
              const deal = deals.get(b.id);
              const type = kind ? catName(kind.category, lang) : bizDescription(b);
              const address = [b.address?.trim(), bizNeighborhood(b, lang)].filter(Boolean).join(', ');
              const img = bizImage(b);
              return (
                <Link prefetch={false} key={b.id} href={href(`/business/${b.slug || b.id}/`)} className="w-[270px] shrink-0 snap-start rounded-xl border border-line bg-white p-2">
                  <span className="relative block h-[140px] overflow-hidden rounded-lg" style={img ? undefined : { background: tintOf(b.id) }}>
                    {/* The first card is in view as the page opens, and the largest thing
                        in it: fetched at once and before the rest, not when
                        scrolled to. */}
                    {img && <img src={ownPhoto(img, 600) ?? img} alt={bizName(b, lang)} loading={i === 0 ? 'eager' : 'lazy'} fetchPriority={i === 0 ? 'high' : undefined} className="size-full object-cover" />}
                    {isPromoted(b) && <SponsoredPill lang={lang} size="sm" className="absolute start-2 top-2" />}
                    <span className="absolute bottom-2 left-2 flex items-center gap-1.5">
                      {kosherLabel(b.kosher_level) && (
                        <span className="flex items-center gap-1 rounded-[50px] bg-[#0033AC] px-2 py-1.5 text-[10px] font-medium leading-none text-white">
                          <Verify aria-hidden size={12} color="#fff" variant="Bold" />{t('כשר', 'Kosher')}
                        </span>
                      )}
                      {deal ? <DealPill label={dealTag(deal, lang)} size="sm" /> : b.open_on_shabbat && <ShabbatPill lang={lang} size="sm" />}
                    </span>
                  </span>
                  <span dir="auto" className="mt-2.5 block truncate text-start font-nunito text-base font-semibold text-navy">{bizName(b, lang)}</span>
                  <span className="mt-2 flex items-center gap-1.5 text-xs text-[#6D6D6D]">
                    <Location aria-hidden size={14} color="#6D6D6D" className="shrink-0" />
                    <span className="truncate">{address}</span>
                  </span>
                  <span className="mt-2 flex items-center justify-between gap-2 text-xs">
                    <LiveStatus hours={spansOf(b)} lang={lang} className="min-h-[15px] shrink-0" />
                    {(b.review_count ?? 0) > 0 && (
                        <span className="flex shrink-0 items-center gap-1.5">
                          <Star1 aria-hidden size={14} color="#FFC107" variant="Bold" />
                          <span className="font-medium text-black">{(b.rating ?? 0).toFixed(1)}</span>
                          <span className="text-[#6D6D6D]">({b.review_count})</span>
                        </span>
                      )}
                    {type && <span className="min-w-0 truncate rounded bg-[#006BF6] px-1.5 py-[3px] text-[10px] font-medium leading-[1.21] text-white">{type}</span>}
                  </span>
                </Link>
              );
            })}
            </NearRow>
          </Row>
        </section>
      )}

      {offers.length > 0 && (
        <section className="mt-8">
          <Header title={t('מבצעים בקרבתך', 'Deals near you')} to="/deals/" all={all} near={near} />
          <Row>
            <NearRow points={offers.map((o) => (o.businesses?.latitude && o.businesses?.longitude ? [o.businesses.latitude, o.businesses.longitude] : null))}>
            {offers.map((o) => {
              const img = o.image_url || o.businesses?.logo_url || o.businesses?.cover_url;
              return (
                <Link prefetch={false} key={o.id} href={href(`/deal/${o.id}/`)} className="relative h-[130px] w-[230px] shrink-0 snap-start overflow-hidden rounded-xl bg-[#E0E8F0]">
                  {img && <img src={ownPhoto(img, 600) ?? img} alt="" loading="lazy" className="absolute inset-0 size-full object-cover" />}
                  <span className="absolute inset-0 bg-[linear-gradient(180deg,transparent,rgba(0,0,0,.55))]" />
                  <span dir="auto" className="absolute bottom-3 right-3 left-3 line-clamp-2 text-right font-rubik text-base font-bold leading-tight text-white">{o.name}</span>
                </Link>
              );
            })}
            </NearRow>
          </Row>
        </section>
      )}

      {events.length > 0 && (
        <section className="mt-8">
          <Header title={t('אירועים קרובים', 'Upcoming events')} to="/events/" all={all} />
          <Row>
            {events.map((e) => {
              const img = e.image_url || e.og_image;
              const { month, day } = dayBadge(e.start_date, lang);
              const price = e.is_free ? t('חינם', 'Free') : eventPrice(e);
              return (
                <Link prefetch={false} key={e.id} href={href(eventPath(e))} className="w-[270px] shrink-0 snap-start rounded-xl border border-line bg-white p-2">
                  <span className="relative block h-[140px] overflow-hidden rounded-lg" style={img ? undefined : { background: tintOf(e.id) }}>
                    {img && <img src={ownPhoto(img, 600) ?? img} alt={e.title} loading="lazy" className="size-full object-cover" />}
                    {day && (
                      <span className="absolute bottom-2.5 left-2.5 flex w-[57px] flex-col items-center rounded-lg bg-white p-2 leading-[1.21]">
                        <span className="text-sm font-medium text-midblue">{month}</span>
                        <span className="mt-1 text-xl font-semibold text-black">{day}</span>
                      </span>
                    )}
                  </span>
                  <span dir="auto" className="mt-2.5 block truncate text-start font-nunito text-base font-semibold text-navy">{e.title}</span>
                  <span className="mt-1 block min-h-[15px] text-xs text-[#6D6D6D]">{eventCats.get(e.id) ?? ''}</span>
                  <span className="mt-2 flex items-start gap-2">
                    <span className="min-w-0 flex-1 text-xs text-[#6D6D6D]">
                      <span className="flex items-center gap-1.5">
                        <Location aria-hidden size={14} color="#6D6D6D" className="shrink-0" />
                        <span className="truncate">{e.venue_name || e.address}</span>
                      </span>
                      <span className="mt-2 flex items-center gap-1.5">
                        <Clock aria-hidden size={14} color="#6D6D6D" className="shrink-0" />
                        {eventTime(e) ?? ''}
                      </span>
                    </span>
                    {price && <span className={`font-nunito text-lg font-semibold ${e.is_free ? 'text-midblue' : 'text-navy'}`}>{price}</span>}
                  </span>
                </Link>
              );
            })}
          </Row>
        </section>
      )}

      {listings.length > 0 && (
        <section className="mt-8">
          <Header title={t('דירות בקרבתך', 'Apartments near you')} to="/search-apartments/" all={all} near={near} />
          <ul className="mt-3 px-4">
            {/* All of them in the row, so the nearest four can be the ones shown. */}
            <NearRow limit={4} points={listings.map((l) => (l.latitude && l.longitude ? [l.latitude, l.longitude] : null))}>
            {listings.map((l) => {
              const rent = l.kind === 'rent';
              const price = rent ? l.price_per_month : l.price;
              const address = l.address || (lang === 'en' && l.neighborhoods?.name_en) || l.neighborhoods?.name;
              return (
                <li key={l.id} className="border-b border-line">
                  <Link prefetch={false} href={href(`/listing/${l.id}/`)} className="flex items-start gap-3 py-3">
                    {l.cover_url
                      ? <img src={ownPhoto(l.cover_url, 200) ?? l.cover_url} alt={l.title} loading="lazy" className="h-20 w-[95px] shrink-0 rounded-md object-cover" />
                      : <span className="flex h-20 w-[95px] shrink-0 items-center justify-center rounded-md bg-[#E0E8F0]"><House2 aria-hidden size={28} color="#9AA0A6" variant="Bold" /></span>}
                    <span className="min-w-0 flex-1">
                      <span className="flex items-center justify-between gap-2">
                        <span className="font-nunito text-base font-semibold text-navy">
                          {price != null ? (rent ? t(`${shekels(price)} לחודש`, `${shekels(price)} / month`) : shekels(price)) : ''}
                        </span>
                        <span className="text-[10px] font-medium text-turquoise">{rent ? t('להשכרה', 'FOR RENT') : t('למכירה', 'FOR SALE')}</span>
                      </span>
                      {address && (
                        <span className="mt-[9px] flex items-center gap-1.5 text-xs text-[#6D6D6D]">
                          <Location aria-hidden size={14} color="#6D6D6D" className="shrink-0" /><span className="truncate">{address}</span>
                        </span>
                      )}
                      {(l.sqm != null || l.rooms != null) && (
                        <span className="mt-[9px] flex items-center text-xs text-[#6D6D6D]">
                          {l.sqm != null && <span className="me-[31px] flex items-center gap-2"><Maximize4 aria-hidden size={14} color="#6D6D6D" />{l.sqm} {t('מ״ר', 'm²')}</span>}
                          {l.rooms != null && <span className="flex items-center gap-2"><House2 aria-hidden size={14} color="#6D6D6D" />{roomsText(l.rooms)} {t('חדרים', 'Rooms')}</span>}
                        </span>
                      )}
                    </span>
                  </Link>
                </li>
              );
            })}
            </NearRow>
          </ul>
        </section>
      )}

      {articles.length > 0 && (
        <section className="mt-8">
          <Header title={t('חדשות אחרונות', 'Latest news')} to="/news/" all={all} />
          <Row gap="gap-5">
            {articles.map((a) => (
              <Link prefetch={false} key={a.id} href={href(`/news/${a.slug}/`)} className="w-[250px] shrink-0 snap-start">
                <span className="relative block">
                  {a.image
                    ? <img src={ownPhoto(a.image, 600) ?? a.image} alt="" loading="lazy" className="h-[150px] w-[250px] rounded-xl object-cover" />
                    : <span className="block h-[150px] w-[250px] rounded-xl" style={{ background: tintOf(a.id) }} />}
                  {a.is_sponsored && <SponsoredPill lang={lang} className="absolute start-2 top-2" />}
                </span>
                <span dir="rtl" className="mt-3 line-clamp-2 text-right text-base font-medium leading-[1.19] text-black">{a.title}</span>
                <span className="mt-3 flex items-center gap-2 text-sm text-[#6D6D6D]">
                  <Calendar1 aria-hidden size={16} color="#888888" className="shrink-0" />
                  <time dateTime={a.published_at ?? undefined}>{phoneDateLine(a.published_at, lang)}</time>
                </span>
              </Link>
            ))}
          </Row>
        </section>
      )}

      {/* The residents' Facebook group, from the home builder (10 Dec). */}
      <CommunityBlock block={await homeCommunity(lang)} phone />
    </div>
  );
}
