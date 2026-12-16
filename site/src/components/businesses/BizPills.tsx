/** The two marks any business card may carry on its photograph (the client,
 *  15 Dec): "Sponsored" on a promoted business, so a paid place is labelled
 *  as one, and "Open on Shabbat". Spans, to stand inside a card that is one
 *  link; `className` places them. */
const PILL = 'inline-flex items-center whitespace-nowrap rounded-full font-medium text-white';
const SIZE = { md: 'px-2 py-1.5 text-xs leading-[15px]', sm: 'px-2 py-1 text-[10px] leading-[13px]' };

export function SponsoredPill({ lang, size = 'md', className = '' }: { lang: 'he' | 'en'; size?: keyof typeof SIZE; className?: string }) {
  return <span className={`${PILL} bg-[#1C1C1E]/85 ${SIZE[size]} ${className}`}>{lang === 'he' ? 'ממומן' : 'Sponsored'}</span>;
}

/** The running deal's tag, in the deals' orange (the client's spec, 15 Dec).
 *  It takes the Shabbat mark's place on the photograph. */
export function DealPill({ label, size = 'md', className = '' }: { label: string; size?: keyof typeof SIZE; className?: string }) {
  return <span dir="auto" className={`${PILL} bg-[#C2410C] font-semibold ${SIZE[size]} ${className}`}>{label}</span>;
}

export function ShabbatPill({ lang, size = 'md', className = '' }: { lang: 'he' | 'en'; size?: keyof typeof SIZE; className?: string }) {
  return <span className={`${PILL} bg-[#0033AC] ${SIZE[size]} ${className}`}>{lang === 'he' ? 'פתוח בשבת' : 'Open on Shabbat'}</span>;
}
