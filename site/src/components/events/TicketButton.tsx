'use client';

/** The button to the page that sells the event's tickets (or takes the
 *  registration), and its count: each click is sent to analytics as
 *  `ticket_click`, so organizers can be told how many people were sent
 *  (the client, 21 Dec). A sold-out event has the button, switched off. */
export function TicketButton({ url, label, soldOut, eventId, slug, placement, className = '' }: {
  url: string; label: string; soldOut: boolean; eventId: string; slug: string; placement: string; className?: string;
}) {
  const base = `flex h-12 w-full items-center justify-center rounded-[60px] px-6 text-base font-semibold leading-6 ${className}`;
  if (soldOut) {
    return <button type="button" disabled className={`${base} cursor-not-allowed bg-[#E5E5E5] text-[#6D6D6D]`}>{label}</button>;
  }
  return (
    <a href={url} target="_blank" rel="noopener" className={`${base} bg-midblue text-white hover:opacity-90`}
      onClick={() => {
        const gtag = (window as unknown as { gtag?: (...a: unknown[]) => void }).gtag;
        gtag?.('event', 'ticket_click', { event_id: eventId, event_slug: slug, placement, page_path: location.pathname, link_url: url });
      }}>
      {label}
    </a>
  );
}
