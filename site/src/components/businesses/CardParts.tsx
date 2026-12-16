import { WhatsAppMark } from '@/components/business/icons';
import { waNumber } from '@/lib/contact';
import { ownPhoto } from '@/lib/photos';

// What the client's spec of 15 Dec added to every business card, in one
// place for the three cards that draw it (home, directory, restaurants).

/** The business's own logo on the photograph's edge, in place of the round
 *  category badge. Whole, never cropped: many are wide. */
export function CardLogo({ url, className = '' }: { url: string; className?: string }) {
  return (
    <span className={`absolute end-[15px] grid size-14 place-items-center overflow-hidden rounded-xl border border-line bg-white p-1 shadow-[0_2px_8px_rgba(15,22,30,0.10)] ${className}`} aria-hidden>
      <img src={ownPhoto(url, 200) ?? url} alt="" loading="lazy" className="size-full object-contain" />
    </span>
  );
}

/** WhatsApp beside Contact; nothing without a number. */
export function CardWhatsApp({ number, name, lang }: { number: string | null; name: string; lang: 'he' | 'en' }) {
  const wa = waNumber(number);
  if (!wa) return null;
  return (
    <a href={`https://wa.me/${wa}`} target="_blank" rel="noopener" aria-label={`WhatsApp – ${name}`}
      className="relative z-10 flex h-11 items-center gap-1.5 rounded-full border border-[#15803D] px-4 text-sm font-medium text-[#15803D] transition-colors hover:bg-[#15803D]/5">
      <WhatsAppMark size={18} />{lang === 'he' ? 'וואטסאפ' : 'WhatsApp'}
    </a>
  );
}
