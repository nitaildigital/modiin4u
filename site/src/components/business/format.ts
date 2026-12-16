import { ownPhoto } from '@/lib/photos';
import type { Lang } from '@/lib/i18n';

const HEBREW = /[֐-׿]/;

/** Text from the directory reads in its own direction, whatever the page
 *  does: Hebrew right to left, anything else left to right. */
export function dirOf(s: string): 'rtl' | 'ltr' {
  return HEBREW.test(s) ? 'rtl' : 'ltr';
}

/** Two letters for an avatar, from the first two names. */
export function initials(name: string): string {
  const parts = name.trim().split(/\s+/);
  if (parts.length >= 2 && parts[0] && parts[1]) return parts[0][0] + parts[1][0];
  return name ? name[0] : '?';
}

const HE_MONTHS = ['ינואר', 'פברואר', 'מרץ', 'אפריל', 'מאי', 'יוני', 'יולי', 'אוגוסט', 'ספטמבר', 'אוקטובר', 'נובמבר', 'דצמבר'];
const EN_MONTHS = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

/** "12 בספטמבר 2026" / "September 12, 2026", as the review rows print it,
 *  on Israel's calendar. */
export function reviewDate(iso: string | null | undefined, lang: Lang): string {
  if (!iso) return '';
  const parts = new Intl.DateTimeFormat('en-GB', { timeZone: 'Asia/Jerusalem', day: 'numeric', month: 'numeric', year: 'numeric' })
    .formatToParts(new Date(iso));
  const get = (t: string) => Number(parts.find((p) => p.type === t)?.value ?? 0);
  const d = get('day'), m = get('month'), y = get('year');
  if (!m) return '';
  return lang === 'he' ? `${d} ב${HE_MONTHS[m - 1]} ${y}` : `${EN_MONTHS[m - 1]} ${d}, ${y}`;
}

/** The kosher certificate as it reads on screen, or null for none. */
export function kosherLabel(level: string | null): string | null {
  switch (level) {
    case 'rabbanut': return 'רבנות';
    case 'mehadrin': return 'מהדרין';
    case 'badatz': return 'בד״ץ';
    case 'other': return 'כשר';
    default: return null;
  }
}

/** "21:30" in Hebrew; "9:30 PM" in English, as the design prints it. */
export function clock(time: string, lang: Lang): string {
  if (lang === 'he') return time;
  const [hs, m = '00'] = time.split(':');
  const h = (Number(hs) || 0) % 24;
  return `${h % 12 === 0 ? 12 : h % 12}:${m} ${h >= 12 ? 'PM' : 'AM'}`;
}

/** A closing time as printed: midnight ends the day, so "24:00", not "00:00". */
export function closing(time: string): string {
  return time === '00:00' ? '24:00' : time;
}

/** "₪32" for whole shekels, "₪32.50" otherwise; null for no fixed price. */
export function price(agorot: number | null): string | null {
  if (agorot == null) return null;
  return agorot % 100 === 0 ? `₪${agorot / 100}` : `₪${(agorot / 100).toFixed(2)}`;
}

/** An address as typed, ready to open: the scheme added where it is missing. */
export function webLink(url: string): string {
  return /^https?:\/\//i.test(url) ? url : `https://${url}`;
}

/** A website as the card prints it: no scheme, no www, no trailing slash. */
export function shownUrl(url: string): string {
  return url.replace(/^https?:\/\/(www\.)?/i, '').replace(/\/$/, '');
}

/** A stored photo at about the size it is drawn, twice over for a sharp
 *  screen (sizedPhotoUrl): a 4 MB cover reaches a 200-pixel thumbnail as a
 *  few kilobytes. Made by the site itself (ownPhoto). */
export function sized(url: string, width: number): string {
  return ownPhoto(url, width * 2) ?? url;
}
