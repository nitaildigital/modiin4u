import type { Metadata } from 'next';
import { getLang, tr } from '@/lib/i18n';
import { pageMetadata, breadcrumb, href, wpPage, SITE_NAME } from '@/lib/seo';
import { eventPath } from '@/lib/routes';
import { israelIso } from '@/lib/data/events';
import { sitePage, contentLang } from '@/lib/data/site-pages';
import { faqFromText, faqPage } from '@/lib/faq';
import { SITE_URL } from '@/lib/config';
import { eventCategories, eventCategoryLinks, upcomingEvents } from '@/lib/data/events';
import { JsonLd } from '@/components/JsonLd';
import { EventsHome } from '@/components/events/EventsHome';
import { EventsCategoryBrowser } from '@/components/events/EventsCategoryBrowser';

const PATH = '/events/';
// The page's name, as the website's hero prints it.
const NAME_HE = 'אירועים וחיי לילה במודיעין';
const NAME_EN = 'Events & Nightlife in Modiin';
// The title, heading and description the client set for "אירועים במודיעין"
// (21 Dec): written here, not in the panel, as he asked.
const TITLE_HE = 'אירועים במודיעין: לוח אירועים, הופעות והצגות השבוע | מודיעין בשבילך';
const H1_HE = 'אירועים במודיעין: לוח אירועים, הופעות והצגות השבוע';
const DESCRIPTION_HE = 'כל האירועים במודיעין במקום אחד: הופעות, הצגות לילדים, סדנאות ואירועי העירייה, עם תאריכים, מקומות וכרטיסים. מתעדכן כל שבוע.';

type Props = { searchParams: Promise<Record<string, string | string[] | undefined>> };

export async function generateMetadata(): Promise<Metadata> {
  // A category view (`?category=`) is this page narrowed, so it shares the
  // page's address, title and description.
  return pageMetadata({
    path: PATH,
    title: TITLE_HE,
    description: DESCRIPTION_HE,
    image: SITE_URL + '/web/events/hero.webp',
  });
}

/** The events page (web_events_screen.dart / events_screen.dart): every
 *  upcoming event, as the app lists them. With `?category=all|free|<slug>`
 *  the website opens the category browser (web_events_category_screen.dart)
 *  and the phone its list narrowed to that circle. */
export default async function EventsPage({ searchParams }: Props) {
  const sp = await searchParams;
  const category = typeof sp.category === 'string' ? sp.category.trim() : '';
  const lang = await getLang();
  const t = tr(lang);
  const [events, categories, links] = await Promise.all([upcomingEvents(), eventCategories(), eventCategoryLinks()]);
  // Only the links of the events on the page travel to the browser.
  const byEvent = Object.fromEntries(events.filter((e) => links[e.id]).map((e) => [e.id, links[e.id]]));
  const heading = t(H1_HE, NAME_EN);
  // The intro and the questions the client writes in the panel (the page
  // with the slug "events"): the text before a line "שאלות נפוצות" is the
  // intro, the questions follow it as on a business page (faqFromText).
  const written = await sitePage('events');
  const body = written && contentLang(written, lang);
  const text = body ? faqFromText(body === 'he' ? written.body_he : written.body_en) : null;
  const intro = text?.before || undefined;
  const faq = text?.items ?? [];

  return (
    <>
      <JsonLd data={[
        {
          '@context': 'https://schema.org', '@type': 'ItemList', name: NAME_HE, url: SITE_URL + href(PATH),
          itemListElement: events.map((e, i) => ({
            '@type': 'ListItem', position: i + 1, url: SITE_URL + href(eventPath(e)), name: e.title,
            ...(e.start_date ? { startDate: israelIso(e.start_date, e.is_all_day ? null : e.start_time) } : {}),
          })),
        },
        faqPage(faq),
        breadcrumb([[SITE_NAME, '/'], [NAME_HE, PATH]]),
      ].filter(Boolean)} />
      {category ? (
        <>
          <EventsCategoryBrowser lang={lang} events={events} categories={categories} byEvent={byEvent}
            initialFilter={category} headingOverride={wpPage(PATH)?.h1}
            eventHref={Object.fromEntries(events.map((e) => [e.id, href(eventPath(e))]))} />
          <EventsHome lang={lang} heading={heading} headingIsH1={false} events={events} categories={categories}
            byEvent={byEvent} initialFilter={category} phoneOnly />
        </>
      ) : (
        <EventsHome lang={lang} heading={heading} headingIsH1 intro={intro} events={events} categories={categories}
          byEvent={byEvent} initialFilter="all" />
      )}
      {!category && faq.length > 0 && (
        <section className="wrap pb-16 pt-10">
          <div className="mx-auto max-w-[896px] px-4 desk:px-0">
            <h2 className="font-nunito text-xl font-semibold text-midblue desk:text-2xl">{text!.title}</h2>
            <div className="mt-4 divide-y divide-line border-y border-line desk:mt-6">
              {faq.map((q, i) => (
                <details key={i} className="group">
                  <summary className="flex cursor-pointer list-none items-center justify-between gap-4 py-3.5 desk:py-4 [&::-webkit-details-marker]:hidden">
                    <h3 className="text-sm font-semibold text-[#1F1F1F] desk:text-lg desk:text-black">{q.question}</h3>
                    <span aria-hidden className="shrink-0 text-midblue transition-transform group-open:rotate-180">⌄</span>
                  </summary>
                  <p className="whitespace-pre-line pb-4 text-sm leading-[1.6] text-[#3D3D3D] desk:text-base">{q.answer}</p>
                </details>
              ))}
            </div>
          </div>
        </section>
      )}
    </>
  );
}
