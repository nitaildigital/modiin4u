import Link from 'next/link';
import { Like1, Buildings2, Call, Clock, Export, Gallery, Global, Instagram, Location, MessageText, MessageText1, Messages2, Reserve, Shop, Star1, Verify, ArrowLeft2, ArrowDown2 } from 'iconsax-react';
import { MessageBusiness } from '@/components/messages/MessageBusiness';
import { getLang, tr, type Lang } from '@/lib/i18n';
import { h1For, breadcrumb, href, SITE_NAME } from '@/lib/seo';
import { SITE_URL } from '@/lib/config';
import {
  businessGallery, businessMenu, businessReviews, localName, moreBusinesses, primaryKinds, reactionCounts, restaurantCuisines, reviewReplies,
  type Business, type BusinessCard, type Kind, type MenuItem,
} from '@/lib/data/business';
import { JsonLd } from '@/components/JsonLd';
import { isPromoted } from '@/lib/promotion';
import { ShabbatPill, SponsoredPill } from '@/components/businesses/BizPills';
import { groupMembers } from '@/lib/data/facebook-group';
import { GroupStrip } from '@/components/group/GroupStrip';
import { faqFromText, faqPage, type TextFaq } from '@/lib/faq';
import { directionsUrl, shownPhone, telNumber, waNumber } from '@/lib/contact';
import { BusinessUI, BackButton, CallMenu, CoverPhoto, ExpandableText, GalleryStrip, PhoneTabs, PhotoThumb, ShareMenu, ShowAllPhotos, TrackedLink } from './ui';
import { DesktopReviews, PhoneReviews, ReviewAvatar, ReviewPhotos, type ReviewView } from './Reviews';
import { AppAction, GetAppProvider } from '@/components/engage/GetApp';
import { storeLinks } from '@/lib/data/steps';
import { GoogleHours } from './GoogleHours';
import { HeroOpenStatus, PhoneOpenStatus } from './OpenStatus';
import { BusinessMap } from './BusinessMap';
import { ShareMark, WhatsAppMark, DirectionMark } from './icons';
import {
  clock, dirOf, highlights, hoursOf, initials, kosherLabel, closing, price, reviewDate, shownUrl, sized, webLink,
  type Hours,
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

const HE_DAYS: Record<string, number> = { 'ראשון': 0, 'שני': 1, 'שלישי': 2, 'רביעי': 3, 'חמישי': 4, 'שישי': 5, 'שבת': 6 };

/** The hours as written (hours_text), read as OpeningHoursSpecification
 *  only when every line is one day as Google's listing writes it —
 *  "יום ראשון12:00–23:00", "יום שישי 9:00–14:00, 17:00–22:00", "יום שבת
 *  סגור", "יום שבת פתוח 24 שעות" — and each day appears once. Anything else
 *  ("א-ה 8:00-23:00", a holiday note, Ensō's "יום שבת1") is not guessed at:
 *  no hours in the data at all. A closed day is left out, which is how the
 *  schema says closed. */
function openingHoursFromText(text: string | null) {
  if (!text) return [];
  const byTime = new Map<string, string[]>();
  const seen = new Set<number>();
  const hm = (x: string) => x.padStart(5, '0');
  for (const raw of text.split('\n')) {
    const line = raw.replace(/[\u200e\u200f\u202f]/g, ' ').trim();
    if (!line) continue;
    const m = /^יום (ראשון|שני|שלישי|רביעי|חמישי|שישי|שבת):?\s*(.+)$/.exec(line);
    if (!m) return [];
    const day = HE_DAYS[m[1]];
    if (seen.has(day)) return [];
    seen.add(day);
    const rest = m[2].trim();
    if (rest === 'סגור') continue;
    const ranges = /^(פתוח )?24 שעות$/.test(rest)
      ? [['00:00', '23:59']]
      : rest.split(/\s*,\s*/).map((r) => /^(\d{1,2}:\d{2})\s*[–-]\s*(\d{1,2}:\d{2})$/.exec(r));
    if (ranges.some((r) => !r)) return [];
    for (const r of ranges as string[][]) {
      const [opens, closes] = r.length === 3 ? [hm(r[1]), hm(r[2])] : [r[0], r[1]];
      if (+opens.slice(0, 2) > 23 || +closes.slice(0, 2) > 24) return [];
      const key = `${opens}-${closes}`;
      byTime.set(key, [...(byTime.get(key) ?? []), WEEKDAYS[day]]);
    }
  }
  return [...byTime].map(([key, days]) => {
    const [opens, closes] = key.split('-');
    return { '@type': 'OpeningHoursSpecification', dayOfWeek: days, opens, closes };
  });
}

/** Everything the two layouts read, worked out once. */
type View = {
  /** The Facebook group's size, for the strip under the name. */
  members: number;
  b: Business; lang: Lang; he: boolean; t: T; path: string;
  name: string; heading: string; kind: string | null; about: string;
  /** The common questions at the end of the description, when it has them
   *  (faqFromText): [about] is then the text before them. */
  faq: TextFaq;
  cover: string | null; photos: string[]; hours: Hours[]; hoursText: string | null;
  reviews: ReviewView[]; menu: MenuItem[]; isPark: boolean; hasPlace: boolean;
  /** The business's own likes (00089). */
  likes: number;
  phone: string; website: string; whatsapp: string; instagram: string;
  /** The phone and the WhatsApp as their links take them; null for none. */
  tel: string | null; wa: string | null;
  /** Who reads the business's Messages; none for a park or a business no one runs. */
  owner: string | null;
};

/** A business or park page — web_business_detail_screen.dart above 1100 px,
 *  business_detail_screen.dart below. [path] is the address it is read at
 *  (/business/<slug>/, or an old /professionals/<slug>/), for its H1, its
 *  structured data and its breadcrumb. */
export async function BusinessPage({ b, path }: { b: Business; path: string }) {
  const lang = await getLang();
  const t = tr(lang);
  const he = lang === 'he';
  const [gallery, raw, menuRows, kinds, more, cuisines] = await Promise.all([
    businessGallery(b.id), businessReviews(b.id), businessMenu(b.id), primaryKinds(), moreBusinesses(b),
    b.kind === 'park' ? null : restaurantCuisines(b.id),
  ]);
  const replies = await reviewReplies(raw.map((r) => r.id));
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
    b, lang, he, t, path, name, members,
    // Google reads the Hebrew page: WordPress's H1 where the address had one.
    heading: he ? h1For(path, b.name) : name,
    kind: k ? localName(k.category.name, k.category.name_en, lang) : null,
    about: faq.before,
    faq,
    cover: b.cover_url || b.og_image_url || null,
    photos,
    hours: hoursOf(b),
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

  const image = b.og_image_url || b.cover_url;
  const ld: Record<string, unknown> = {
    '@context': 'https://schema.org', '@type': isPark ? 'Park' : cuisines ? 'Restaurant' : 'LocalBusiness',
    name: b.name, url: SITE_URL + href(path),
  };
  if (cuisines?.length) ld.servesCuisine = cuisines;
  if (b.address) ld.address = { '@type': 'PostalAddress', streetAddress: b.address, addressLocality: CITY, addressCountry: 'IL' };
  if (v.tel) ld.telephone = v.phone;
  if (b.latitude && b.longitude) ld.geo = { '@type': 'GeoCoordinates', latitude: b.latitude, longitude: b.longitude };
  if (image) ld.image = image;
  // No aggregateRating (the client, 10 Dec): the stars come from the site's
  // own reviews, some written by the newsroom, and Google allows no review
  // markup for a business the site itself rates — it can bring a manual
  // action. The page still shows the reviews.
  // The hours the panel keeps (not Google's, which the page reads live), so
  // search can show them under the result; days with the same hours share
  // one entry.
  // Where the panel has no day-by-day rows, the hours as written, when they
  // read cleanly (most businesses keep only those).
  const spec = openingHours(b);
  const fromText = spec.length ? [] : openingHoursFromText(v.hoursText);
  if (spec.length || fromText.length) ld.openingHoursSpecification = spec.length ? spec : fromText;
  if (cuisines?.length && b.cta_reserve_url?.trim()) ld.acceptsReservations = true;
  // The business's own site and Instagram, for Google to tie the page to
  // them. A link with a query is an ordering or tracking link (a few
  // businesses' "website" is one), not where the business lives: left out.
  const links = [v.website, v.instagram].filter(Boolean).map(webLink).filter((u) => !u.includes('?'));
  if (links.length) ld.sameAs = links;
  const section: [string, string] = path.startsWith('/professionals/')
    ? ['אנשי מקצוע', '/professionals/']
    : isPark ? ['פארקים', '/parks/'] : ['עסקים', '/business/'];

  return (
    <BusinessUI businessId={b.id} photos={photos} alts={alts}>
      <GetAppProvider he={he} ios={stores.ios} android={stores.android}>
      <JsonLd data={[ld, breadcrumb([[SITE_NAME, '/'], section, [b.name, path]]), faqPage(faq.items)].filter(Boolean)} />
      <div className="hidden desk:block"><Desktop v={v} kinds={more.kinds} more={more.cards} inNeighborhood={more.inNeighborhood} /></div>
      <div className="desk:hidden"><Phone v={v} /></div>
      </GetAppProvider>
    </BusinessUI>
  );
}

// ═══════════════════════════ Desktop ═══════════════════════════

const title = 'font-nunito text-2xl font-semibold text-midblue';

function Desktop({ v, more, kinds, inNeighborhood }: { v: View; more: BusinessCard[]; kinds: Record<string, Kind>; inNeighborhood: boolean }) {
  const { b, t, he } = v;
  const hl = highlights(b, t);
  const neighborhood = b.neighborhoods ? localName(b.neighborhoods.name, b.neighborhoods.name_en, v.lang) : '';
  return (
    <>
      <Hero v={v} />
      <div className="wrap mt-14">
        <div className="flex items-start gap-12 min-[1660px]:gap-[136px]">
          <div className="flex min-w-0 flex-1 flex-col gap-14">
            {v.about && <About v={v} />}
            {v.faq.items.length > 0 && <Faq v={v} />}
            {hl.length > 0 && (
              <section>
                <h2 className={title}>{t('נקודות בולטות', 'Highlights')}</h2>
                <ul className="mt-6 flex flex-col gap-4">
                  {hl.map((h) => (
                    <li key={h} className="flex items-center gap-3 text-base text-[#3D3D3D]">
                      <img src="/web/business/highlight_check.svg" alt="" width={20} height={20} />{h}
                    </li>
                  ))}
                </ul>
              </section>
            )}
            {/* The menu the panel keeps — not a park's. */}
            {!v.isPark && v.menu.length > 0 && <DesktopMenu v={v} />}
            {v.photos.length > 0 && (
              <section>
                <h2 className={title}>{t('גלריית העסק', 'Business Gallery')}</h2>
                <div className="mt-[23px]"><GalleryStrip /></div>
              </section>
            )}
            <section className="max-w-[918px]">
              <div className="flex items-center justify-between gap-4">
                <h2 className={title}>{t('מה חושבים תושבי העיר?', 'What Locals Are Saying')}</h2>
                <AppAction className="h-[42px] shrink-0 rounded-full bg-midblue px-6 text-sm font-medium text-white">{t('כתבו ביקורת', 'Write a review')}</AppAction>
              </div>
              <div className="mt-[39px]">
                {v.reviews.length === 0 ? (
                  // Nothing to average, and no place on the website to write
                  // the first one: reviews are written in the app.
                  // Centred, as the phone's empty state (15 Oct).
                  <div className="flex flex-col items-center py-8 text-center">
                    <span className="flex size-16 items-center justify-center rounded-full bg-[#F5F5F5]"><MessageText1 size={28} color="#6D6D6D" /></span>
                    <p className="mt-4 text-base text-[#3D3D3D]">{t('עדיין אין ביקורות. תושבים כותבים ביקורות באפליקציית מודיעין בשבילך.', 'No reviews yet. Reviews are written by residents in the Modiin4u app.')}</p>
                  </div>
                ) : <DesktopReviews reviews={v.reviews} he={he} />}
              </div>
            </section>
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
            {inNeighborhood && neighborhood ? t(`עסקים נוספים ב${neighborhood}`, `More Businesses in ${neighborhood}`) : t('עסקים נוספים במודיעין', 'More Businesses in Modiin')}
          </h2>
          {/* Two across, three on a laptop, five on a wide screen — and only
              as many as fit one row. */}
          <ul className="mt-[30px] grid grid-cols-3 gap-6 min-[1560px]:grid-cols-5 [&>li:nth-child(n+4)]:hidden min-[1560px]:[&>li:nth-child(n+4)]:block">
            {more.map((x) => <li key={x.id}><SmallCard x={x} kind={kinds[x.id]} lang={v.lang} /></li>)}
          </ul>
        </section>
      )}
      <div className="h-[120px]" />
    </>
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
        {/* 158 in the design; 40 higher to make room for the group's strip,
            or a name of two lines pushed the address out of the cover. */}
        <div className="absolute inset-x-0 top-[118px] flex items-start gap-[33px]">
          <HeroLogo url={b.logo_url} isPark={v.isPark} />
          <div className="min-w-0 flex-1">
            <p role="heading" aria-level={1} dir={dirOf(v.heading)} className="line-clamp-2 font-nunito text-[48px] font-semibold leading-[1.23] text-white">{v.heading}</p>
            {facts && <p className="mt-3.5 text-base text-white">{facts}</p>}
            <div className="mt-5"><GroupStrip placement="business" members={v.members} lang={v.lang} /></div>
            <div className="mt-6 flex gap-4">
              {count > 0 && <GlassPill icon="/web/business/star14.svg" label={t(`${(b.rating ?? 0).toFixed(1)} · ${count} ביקורות`, `${(b.rating ?? 0).toFixed(1)} · ${count} reviews`)} />}
              {kosher && <GlassPill icon="/web/business/check14.svg" label={he ? kosher : 'Kosher'} />}
              {/* The app's 👍 beside the rating (00089); liking is the app's. */}
              <AppAction label={t('לייק', 'Like')} className="flex items-center gap-[7px] rounded-full border border-white/50 bg-white/10 px-3 py-2 text-sm text-white hover:bg-white/20">
                <Like1 size={14} color="#FFFFFF" />{v.likes > 0 ? v.likes : t('לייק', 'Like')}
              </AppAction>
            </div>
            <div className="mt-8" />
            {v.hours.length > 0 && <HeroOpenStatus hours={v.hours} lang={v.lang} />}
            {b.address && (
              <p className="flex items-center gap-2 text-sm font-medium text-white">
                <img src="/web/business/pin.svg" alt="" width={12} height={16} className="mx-0.5" />
                <span dir={dirOf(b.address)} className="truncate">{b.address}</span>
              </p>
            )}
          </div>
        </div>
        {v.photos.length > 0 && (
          <div className="absolute end-0 top-[486px]"><ShowAllPhotos label={t('כל התמונות', 'Show all photos')} /></div>
        )}
      </div></div>
    </section>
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
          : <Shop size={48} color="#123A72" />}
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

/** The description's common questions as an accordion: the newsroom's
 *  line ("שאלות נפוצות על …") the section's heading, each question a heading
 *  that opens its answer, the closing note (if any) after them. The answers
 *  are in the HTML while closed, for search to read with the FAQPage data.
 *  [phone]: the phone's copy, with heading roles instead of tags. */
function Faq({ v, phone = false }: { v: View; phone?: boolean }) {
  const { faq } = v;
  const H2 = phone ? 'p' : 'h2';
  const H3 = phone ? 'p' : 'h3';
  return (
    <section className={phone ? 'mx-4 border-b border-line py-6' : 'max-w-[896px]'}>
      <H2 {...(phone ? { role: 'heading', 'aria-level': 2 } : {})} dir={dirOf(faq.title)} className={phone ? phoneTitle : title}>{faq.title}</H2>
      <div className={`${phone ? 'mt-3' : 'mt-6'} divide-y divide-line border-y border-line`}>
        {faq.items.map((q, i) => (
          <details key={i} className="group">
            <summary className={`flex cursor-pointer list-none items-center justify-between gap-4 [&::-webkit-details-marker]:hidden ${phone ? 'py-3.5' : 'py-4'}`}>
              <H3 {...(phone ? { role: 'heading', 'aria-level': 3 } : {})} dir={dirOf(q.question)}
                className={phone ? 'text-sm font-semibold text-[#1F1F1F]' : 'text-lg font-semibold text-black'}>{q.question}</H3>
              <ArrowDown2 size={phone ? 16 : 20} color="#123A72" className="shrink-0 transition-transform group-open:rotate-180" />
            </summary>
            <p dir={dirOf(q.answer)} className={`whitespace-pre-line pb-4 leading-[1.6] text-[#3D3D3D] ${phone ? 'text-sm' : 'text-base'}`}>{q.answer}</p>
          </details>
        ))}
      </div>
      {faq.after && <p dir={dirOf(faq.after)} className={`mt-4 whitespace-pre-line leading-[1.6] text-[#6D6D6D] ${phone ? 'text-xs' : 'text-sm'}`}>{faq.after}</p>}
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

const DAYS: Record<number, [string, string]> = { 1: ['שני', 'Mon'], 2: ['שלישי', 'Tue'], 3: ['רביעי', 'Wed'], 4: ['חמישי', 'Thu'], 5: ['שישי', 'Fri'], 6: ['שבת', 'Sat'], 7: ['ראשון', 'Sun'] };

/** Location & Hours: the address, the map, and the hours — the days the
 *  business published, else its hours as written, else Google's. */
function LocationCard({ v }: { v: View }) {
  const { b, t, he } = v;
  const days = [1, 2, 3, 4, 5, 6, 7].filter((d) => v.hours.some((h) => h.day === d));
  return (
    <div id="hours" className="scroll-mt-24 rounded-xl border border-line bg-white py-4">
      <div className="px-5">
        <h2 className="font-nunito text-xl font-semibold text-midblue">{t('מיקום ושעות', 'Location & Hours')}</h2>
        {b.address && <p dir={dirOf(b.address)} className={`mt-1.5 text-sm text-[#6D6D6D] ${he ? 'text-right' : 'text-left'}`}>{b.address}</p>}
      </div>
      {v.hasPlace && <BusinessMap businessId={b.id} lat={b.latitude!} lng={b.longitude!} lang={v.lang} label={t('פתיחה ב-Google Maps', 'Open in Google Maps')} />}
      {days.length > 0 ? (
        <ul className="mt-4 flex flex-col gap-5 px-5">
          {days.map((d) => {
            const open = v.hours.filter((h) => h.day === d && h.open && h.close);
            return (
              <li key={d} className="flex items-center justify-between text-sm font-medium text-[#3D3D3D]">
                <span>{DAYS[d][he ? 0 : 1]}</span>
                {open.length === 0
                  ? <span className="text-[#F21C1C]">{t('סגור', 'Close')}</span>
                  : <span dir="ltr">{open.map((h) => `${clock(h.open!, v.lang)} - ${clock(closing(h.close!), v.lang)}`).join(', ')}</span>}
              </li>
            );
          })}
        </ul>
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
          <InfoRow icon={<MessageText size={20} color="#123A72" />} label={t('הודעה', 'Message')} value={t('כתבו לעסק', 'Write to the business')} />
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
function SmallCard({ x, kind, lang }: { x: BusinessCard; kind?: Kind; lang: Lang }) {
  const t = tr(lang);
  const name = localName(x.name, x.name_en, lang);
  const subtitle = kind ? localName(kind.category.name, kind.category.name_en, lang) : (x.short_description ?? x.full_description ?? '');
  const address = x.address || (x.neighborhoods ? localName(x.neighborhoods.name, x.neighborhoods.name_en, lang) : '');
  const badge = kind ? BADGES[kind.rootSlug] : undefined;
  const photo = x.cover_url || x.og_image_url || x.logo_url;
  return (
    <Link prefetch={false} href={href(`/business/${x.slug || x.id}/`)} className="flex h-[348px] flex-col overflow-hidden rounded-xl border border-line bg-white">
      <span className="relative flex h-[200px] shrink-0 items-center justify-center bg-gradient-to-r from-[#0058B5] to-[#010A36]">
        {photo ? <img src={sized(photo, 320)} alt="" loading="lazy" className="size-full object-cover" /> : <Shop size={40} color="rgba(255,255,255,0.6)" />}
        {isPromoted(x) && <SponsoredPill lang={lang} className="absolute start-3 top-3" />}
        {x.open_on_shabbat && <ShabbatPill lang={lang} className="absolute bottom-3 start-3" />}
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
          {(x.review_count ?? 0) === 0
            ? <span className="text-[#6D6D6D]">{t('אין דירוג עדיין', 'Not rated yet')}</span>
            : <><img src="/web/home/card_star.svg" alt="" width={16} height={16} /><span className="font-medium text-black">{(x.rating ?? 0).toFixed(1)}</span><span className="text-[#6D6D6D]">({x.review_count})</span></>}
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

function Phone({ v }: { v: View }) {
  const { b, t, he } = v;
  const kosher = kosherLabel(b.kosher_level);
  const count = b.review_count ?? 0;
  const neighborhood = b.neighborhoods ? localName(b.neighborhoods.name, b.neighborhoods.name_en, v.lang) : '';
  const place = [b.address ?? '', neighborhood].filter(Boolean).join(', ');
  // Google Maps, as on the desktop (the client's choice of maps); no button
  // for a place with neither a point nor a street address.
  const directions = directionsUrl(b);
  const circle = 'flex size-10 items-center justify-center rounded-full border border-line bg-white';
  const pill = 'flex h-10 items-center gap-1.5 rounded-full bg-midblue px-5 text-sm font-medium text-white';
  const outlinePill = 'flex h-10 items-center gap-1.5 rounded-full border border-midblue bg-white px-5 text-sm font-medium text-midblue';

  const tabs = [
    { label: t('סקירה', 'Overview'), index: 0, content: <PhoneOverview v={v} /> },
    ...(!v.isPark && v.menu.length > 0 ? [{ label: t('תפריט', 'Menu'), index: 1, content: <PhoneMenu v={v} /> }] : []),
    { label: t('תמונות', 'Photos'), index: 2, content: <PhonePhotos v={v} /> },
    // Two balanced lines in its tab (the client, TestFlight 11 Oct: on one
    // line it read too large and sat at the far edge).
    { label: t('מה חושבים\nתושבי העיר?', 'What Locals\nAre Saying'), index: 3, content: <div className="pt-12"><PhoneSummary v={v} /><div className="mt-6"><PhoneReviewList v={v} /></div></div> },
  ];

  return (
    <div className="pb-8">
      {/* The photo, with the logo half over its lower edge. */}
      <div className="relative h-[310px]">
        <div className="relative h-[260px] overflow-hidden bg-gradient-to-b from-[#010A36] to-[#0058B5]">
          {v.cover && <CoverPhoto src={sized(v.cover, 430)} alt={v.name} />}
          <div className="absolute inset-0 bg-gradient-to-t from-black/40 to-transparent" />
          {!v.cover && <span className="absolute inset-0 flex items-center justify-center"><Reserve size={60} color="rgba(255,255,255,0.25)" /></span>}
          <div className="absolute start-3 top-[7px]"><BackButton fallback={href('/business/')} label={t('חזרה', 'Back')} /></div>
          <ShareMenu title={v.name} he={he} nativeFirst className="!absolute end-3 top-[7px]">
            <span className="flex size-10 items-center justify-center rounded-full bg-white"><Export size={20} color="#3D3D3D" /></span>
          </ShareMenu>
          {v.photos.length > 0 && <div className="absolute bottom-3.5 end-[13px]"><ShowAllPhotos phone label={t('הצג את כל התמונות', 'Show all photos')} /></div>}
        </div>
        {/* The logo whole in its circle: a square one fills it with no white
            ring (the client, TestFlight 11 Oct), a wide one is not cropped to
            its middle letters (29 Oct); a soft shadow parts it from the photo. */}
        <span className={`absolute start-4 top-[210px] flex size-[100px] items-center justify-center overflow-hidden rounded-full shadow-[0_2px_12px_rgba(0,0,0,0.18)] ${b.logo_url ? 'bg-white' : 'bg-gradient-to-br from-[#0058B5] to-[#010A36]'}`}>
          {b.logo_url ? <img src={sized(b.logo_url, 100)} alt="" className="size-full object-contain" /> : <Shop size={36} color="rgba(255,255,255,0.6)" />}
        </span>
        {kosher && (
          <span className="absolute end-[15px] top-[276px] flex items-center gap-1.5 rounded-md border border-line bg-white px-2 py-1.5 text-sm font-medium text-midblue">
            <Verify size={14} color="#123A72" />{he ? kosher : 'Kosher'}
          </span>
        )}
      </div>

      <div className="mt-3 px-4">
        <h1 className="font-nunito text-[28px] font-semibold leading-tight text-black">{v.heading}</h1>
        <p className="mt-1.5 text-sm text-[#6D6D6D]">{v.kind ?? b.short_description ?? b.full_description ?? ''}</p>
        <div className="mt-4"><GroupStrip placement="business" members={v.members} lang={v.lang} /></div>
      </div>

      <div className="mt-4 flex items-center px-4 text-sm">
        {count === 0 ? <span className="text-[#6D6D6D]">{t('אין דירוג עדיין', 'Not rated yet')}</span> : (
          <><Star1 size={16} color="#FFC107" variant="Bold" /><span className="ms-1.5 font-medium text-black">{(b.rating ?? 0).toFixed(1)}</span><span className="ms-1 text-[#6D6D6D]">({count})</span></>
        )}
        {v.hours.length > 0 && <PhoneOpenStatus hours={v.hours} lang={v.lang} />}
        <span className="flex-1" />
        <AppAction label={t('לייק', 'Like')} className="flex min-h-[44px] items-center gap-1.5 font-medium text-[#6D6D6D]">
          <Like1 size={20} color="#6D6D6D" />{v.likes > 0 && v.likes}
        </AppAction>
      </div>

      <p className="mt-4 flex items-center gap-2 px-4 text-sm text-[#6D6D6D]">
        <Location size={16} color="#888888" className="shrink-0" /><span className="truncate">{place}</span>
      </p>
      {b.neighborhood_id && neighborhood && (
        <Link href={href(`/neighborhood/${b.neighborhood_id}/`)} className="mx-4 mt-2 flex items-center gap-2 text-sm font-medium text-midblue">
          <Buildings2 size={16} color="#123A72" /><span className="truncate">{neighborhood}</span><ArrowLeft2 size={14} color="#123A72" className="ltr:-scale-x-100" />
        </Link>
      )}

      {/* The phone and the website lead, as labelled buttons, the phone the
          solid one; directions and the rest are circles at the end (the
          client, 29 Oct: directions had stood out more than calling). With
          neither a phone nor a website (a park), directions is the button.
          Each only where the business has one. */}
      <div className="mt-7 flex flex-wrap items-center gap-2 px-4">
        {v.tel && (
          <TrackedLink stat="call" href={`tel:${v.tel}`} newTab={false} className={pill}>
            <Call size={16} color="currentColor" />{t('התקשרו', 'Call')}
          </TrackedLink>
        )}
        {v.website && (
          <TrackedLink stat="website" href={webLink(v.website)} className={v.tel ? outlinePill : pill}>
            <Global size={16} color="currentColor" />{t('לאתר', 'Website')}
          </TrackedLink>
        )}
        {directions && !v.tel && !v.website && (
          <TrackedLink stat="directions" href={directions} className={pill}>
            <DirectionMark size={16} className="text-white" />{t('ניווט', 'Get Directions')}
          </TrackedLink>
        )}
        <span className="flex-1" />
        {directions && (v.tel || v.website) && (
          <TrackedLink stat="directions" href={directions} className={circle} label={t('ניווט', 'Get Directions')}>
            <DirectionMark size={20} className="text-turquoise" />
          </TrackedLink>
        )}
        {v.owner && <MessageBusiness lang={v.lang} businessId={v.b.id} ownerId={v.owner} className={circle}><MessageText size={20} color="#17A9D0" /></MessageBusiness>}
        {v.wa && <TrackedLink stat="whatsapp" href={`https://wa.me/${v.wa}`} className={circle} label="WhatsApp"><Messages2 size={20} color="#17A9D0" /></TrackedLink>}
        {v.instagram && <TrackedLink stat="instagram" href={webLink(v.instagram)} className={circle} label="Instagram"><Instagram size={20} color="#17A9D0" /></TrackedLink>}
      </div>

      <div className="mt-4"><PhoneTabs tabs={tabs} /></div>
    </div>
  );
}

/** Overview: About and the hours, the gallery strip, the reviews. */
function PhoneOverview({ v }: { v: View }) {
  const { t, he } = v;
  const byDay = new Map(v.hours.map((h) => [h.day, h]));
  const days: Record<number, [string, string]> = { 1: ['יום שני', 'Mon'], 2: ['יום שלישי', 'Tue'], 3: ['יום רביעי', 'Wed'], 4: ['יום חמישי', 'Thu'], 5: ['יום שישי', 'Fri'], 6: ['שבת', 'Sat'], 7: ['יום ראשון', 'Sun'] };
  return (
    <>
      <section className="mx-4 border-b border-line py-6">
        <PhoneHeading level={2} className={phoneTitle}>{t(`אודות ${v.name}`, `About ${v.name}`)}</PhoneHeading>
        {v.about && <div className="mt-3"><ExpandableText text={v.about} more={t('הצג עוד', 'See more')} less={t('הצג פחות', 'See less')} className="text-sm leading-[1.6] text-[#3D3D3D]" /></div>}
        {v.hours.length > 0 ? (
          <>
            <PhoneHeading level={3} className={`mt-6 ${phoneTitle}`}>{t('שעות פתיחה', 'Working Hours')}</PhoneHeading>
            <ul className="mt-5 flex flex-col gap-5">
              {[1, 2, 3, 4, 5, 6, 7].map((d) => {
                const h = byDay.get(d);
                const closed = !h || !h.open || !h.close;
                return (
                  <li key={d} className="flex justify-between text-sm font-medium text-[#3D3D3D]">
                    <span>{days[d][he ? 0 : 1]}</span>
                    <span dir="ltr" className={closed ? 'text-[#F21C1C]' : ''}>{closed ? t('סגור', 'Closed') : `${h!.open} - ${closing(h!.close!)}`}</span>
                  </li>
                );
              })}
            </ul>
          </>
        ) : v.hoursText ? (
          <>
            <PhoneHeading level={3} className={`mt-6 ${phoneTitle}`}>{t('שעות פתיחה', 'Opening hours')}</PhoneHeading>
            <div className="mt-3"><HoursLines text={v.hoursText} he={he} /></div>
          </>
        ) : v.b.google_place_id ? <GoogleHours placeId={v.b.google_place_id} lang={v.lang} phone /> : null}
      </section>
      {v.faq.items.length > 0 && <Faq v={v} phone />}
      {v.photos.length > 0 && (
        <section className="border-b border-line py-6">
          <PhoneHeading level={2} className={`px-4 ${phoneTitle}`}>{t('גלריית העסק', 'Business Gallery')}</PhoneHeading>
          <div className="mt-4 flex gap-2.5 overflow-x-auto px-4 [scrollbar-width:none]">
            {v.photos.map((_, i) => <PhotoThumb key={i} index={i} width={100} className="size-[100px] rounded-lg" />)}
          </div>
        </section>
      )}
      <section className="border-b border-line py-6">
        <PhoneHeading level={2} className={`px-4 ${phoneTitle}`}>{t('מה חושבים תושבי העיר?', 'What Locals Are Saying')}</PhoneHeading>
        <div className="mt-4"><PhoneSummary v={v} /></div>
        <div className="mt-6"><PhoneReviewList v={v} /></div>
      </section>
    </>
  );
}

/** The score and its spread; "Not rated yet" when nobody has rated it. */
function PhoneSummary({ v }: { v: View }) {
  const { t } = v;
  const total = v.reviews.length;
  if (!total) return <p className="px-4 py-2 text-sm text-[#6D6D6D]">{t('אין דירוג עדיין', 'Not rated yet')}</p>;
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
            <Star1 size={12} color="#FFC107" variant="Bold" className="ms-2" />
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
      {[1, 2, 3, 4, 5].map((i) => <Star1 key={i} size={size} color={i <= value ? '#FFC107' : '#D1D1D1'} variant="Bold" />)}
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

function PhonePhotos({ v }: { v: View }) {
  if (!v.photos.length) {
    return (
      <div className="flex flex-col items-center px-4 py-8">
        <span className="flex size-16 items-center justify-center rounded-full bg-[#F5F5F5]"><Gallery size={28} color="#6D6D6D" /></span>
        <p className="mt-4 text-base font-semibold text-[#1F1F1F]">{v.t('אין עדיין תמונות', 'No photos yet')}</p>
      </div>
    );
  }
  return (
    <div className="grid grid-cols-3 gap-2 p-4 min-[732px]:grid-cols-4">
      {v.photos.map((_, i) => <PhotoThumb key={i} index={i} width={240} className="aspect-square w-full rounded-[10px]" />)}
    </div>
  );
}
