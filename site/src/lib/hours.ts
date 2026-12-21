import type { Lang } from '@/lib/i18n';

// Opening hours, from either place the panel keeps them: the day-by-day
// table, or the hours as written — most businesses have only those. One
// reading of them for the page, its structured data and every card.

export type HoursRow = { day_of_week: number | null; open_time: string | null; close_time: string | null };
/** One opening of one day: 0 = Sunday … 6 = Saturday, "HH:MM". */
export type Opening = { day: number; open: string; close: string };
/** The week's openings in minutes from Sunday 00:00, [from, to), in order,
 *  each once; an opening past midnight runs on into the next day. */
export type Spans = [number, number][];

const DAY = 24 * 60;
const WEEK = 7 * DAY;
const HE_DAYS: Record<string, number> = { 'ראשון': 0, 'שני': 1, 'שלישי': 2, 'רביעי': 3, 'חמישי': 4, 'שישי': 5, 'שבת': 6 };
const SHORT_DAYS: Record<string, number> = { 'א': 0, 'ב': 1, 'ג': 2, 'ד': 3, 'ה': 4, 'ו': 5, 'ש': 6 };
// A day as the lines write it: "ראשון", or "א׳" / "א'".
const DAY_TOKEN = "ראשון|שני|שלישי|רביעי|חמישי|שישי|שבת|[אבגדהוש][׳']";
const LINE = new RegExp(`^(?:יום )?(${DAY_TOKEN})(?:\\s*[–-]\\s*(?:יום )?(${DAY_TOKEN}))?:?\\s*(.+)$`);
const dayOf = (token: string): number => HE_DAYS[token] ?? SHORT_DAYS[token[0]];

/** The hours as written (hours_text), only when every line is a day, or a
 *  run of days ("יום ראשון–חמישי", "א׳-ה׳"), as Google's listing writes it —
 *  "יום ראשון12:00–23:00", "יום שישי 9:00–14:00, 17:00–22:00", "יום שבת
 *  סגור", "יום שבת פתוח 24 שעות" — and each day appears once. Anything else
 *  (a holiday note, Ensō's "יום שבת1") is not guessed at: null. [days] are
 *  the days the text names, the closed ones included. */
export function readHoursText(text: string | null | undefined): { days: Set<number>; openings: Opening[] } | null {
  if (!text?.trim()) return null;
  const days = new Set<number>();
  const openings: Opening[] = [];
  for (const raw of text.split('\n')) {
    const line = raw.replace(/[‎‏ \r]/g, ' ').trim();
    if (!line) continue;
    const m = LINE.exec(line);
    if (!m) return null;
    const from = dayOf(m[1]);
    const to = m[2] ? dayOf(m[2]) : from;
    if (to < from) return null;
    const rest = m[3].trim();
    const times: [string, string][] = [];
    if (rest !== 'סגור') {
      if (/^(פתוח )?24 שעות$/.test(rest)) times.push(['00:00', '23:59']);
      else {
        for (const part of rest.split(/\s*,\s*/)) {
          const r = /^(\d{1,2}:\d{2})\s*[–-]\s*(\d{1,2}:\d{2})$/.exec(part);
          if (!r) return null;
          const open = r[1].padStart(5, '0'), close = r[2].padStart(5, '0');
          if (+open.slice(0, 2) > 23 || +close.slice(0, 2) > 24) return null;
          times.push([open, close]);
        }
      }
    }
    for (let day = from; day <= to; day++) {
      if (days.has(day)) return null;
      days.add(day);
      for (const [open, close] of times) openings.push({ day, open, close });
    }
  }
  return days.size ? { days, openings } : null;
}

type Source = { business_hours?: HoursRow[] | null; hours_text?: string | null };

/** The whole week's openings, day by day, or null where the hours are not
 *  known for every day — a status worked out from half a week would call a
 *  day nobody wrote about "closed". */
export function weekOf(b: Source): Opening[] | null {
  const rows = (b.business_hours ?? []).filter((h) => h.day_of_week != null && h.day_of_week >= 0 && h.day_of_week <= 6);
  if (rows.length) {
    return rows.filter((h) => h.open_time && h.close_time)
      .map((h) => ({ day: h.day_of_week!, open: h.open_time!.slice(0, 5), close: h.close_time!.slice(0, 5) }));
  }
  const text = readHoursText(b.hours_text);
  return text && text.days.size === 7 ? text.openings : null;
}

const mins = (s: string) => { const [h, m] = s.split(':'); return Number(h) * 60 + Number(m); };

/** [weekOf] as the live status reads it; null when the hours are unknown or
 *  the week has no opening at all (nothing to say it opens at). */
export function spansOf(b: Source): Spans | null {
  const all = (weekOf(b) ?? []).map(({ day, open, close }): [number, number] => {
    const from = mins(open);
    // 23:59 is how a whole day is written; a closing time at or before the
    // opening one is the next day's.
    let to = close === '23:59' ? DAY : mins(close);
    if (to <= from) to += DAY;
    return [day * DAY + from, day * DAY + to];
  }).sort((a, b2) => a[0] - b2[0]);
  const out: Spans = [];
  for (const s of all) {
    const last = out[out.length - 1];
    if (last && s[0] <= last[1]) last[1] = Math.max(last[1], s[1]);
    else out.push([s[0], s[1]]);
  }
  return out.length ? out : null;
}

/** Now in Modi'in, in minutes from Sunday 00:00. */
export function weekMinute(at = new Date()): number {
  const parts = new Intl.DateTimeFormat('en-GB', { timeZone: 'Asia/Jerusalem', weekday: 'short', hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }).formatToParts(at);
  const get = (t: string) => parts.find((p) => p.type === t)?.value ?? '';
  const day = Math.max(0, ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'].indexOf(get('weekday')));
  return day * DAY + Number(get('hour')) * 60 + Number(get('minute'));
}

/** Whether it is open at [now] (weekMinute), with the minute it closes, or
 *  the minute it next opens — counted on past the end of the week, and null
 *  for a place that never closes. */
export function statusAt(spans: Spans, now: number): { open: true; until: number | null } | { open: false; from: number } {
  for (const at of [now, now + WEEK]) {
    const s = spans.find(([from, to]) => at >= from && at < to);
    if (!s) continue;
    // Saturday night running on into Sunday: the last opening and the first
    // are one.
    let until = s[1];
    if (until >= WEEK && spans[0][0] <= until - WEEK) until = Math.max(until, spans[0][1] + WEEK);
    until -= at - now;
    return { open: true, until: until - now >= WEEK - 1 ? null : until };
  }
  const next = spans.find(([from]) => from > now) ?? [spans[0][0] + WEEK, 0];
  return { open: false, from: next[0] };
}

export const isOpenAt = (spans: Spans | null, now: number) => !!spans && statusAt(spans, now).open;

/** "21:30"; "9:30 PM" in English. A closing at midnight is "24:00". */
function clockOf(minute: number, lang: Lang, closing = false): string {
  const m = minute % DAY;
  const h = Math.floor(m / 60), mm = String(m % 60).padStart(2, '0');
  if (lang === 'en') return `${h % 12 === 0 ? 12 : h % 12}:${mm} ${h >= 12 ? 'PM' : 'AM'}`;
  return closing && m === 0 ? '24:00' : `${String(h).padStart(2, '0')}:${mm}`;
}

const DAYS_HE = ['ביום ראשון', 'ביום שני', 'ביום שלישי', 'ביום רביעי', 'ביום חמישי', 'ביום שישי', 'בשבת'];
const DAYS_EN = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

/** The line's two halves (the client's spec, 15 Dec): "פתוח עכשיו" and
 *  "עד 24:00", or "סגור" and "נפתח ב-12:00", naming the day when that is
 *  not today. */
export function statusWords(spans: Spans, now: number, lang: Lang): { open: boolean; state: string; detail: string } {
  const s = statusAt(spans, now);
  const he = lang === 'he';
  if (s.open) {
    const soon = s.until != null && s.until - now < DAY;
    return { open: true, state: he ? 'פתוח עכשיו' : 'Open now', detail: soon ? `${he ? 'עד' : 'until'} ${clockOf(s.until!, lang, true)}` : '' };
  }
  const ahead = Math.floor(s.from / DAY) - Math.floor(now / DAY);
  const time = clockOf(s.from, lang);
  const day = Math.floor(s.from / DAY) % 7;
  const when = ahead === 0 ? (he ? '' : 'at ') : ahead === 1 ? (he ? 'מחר ' : 'tomorrow at ') : he ? `${DAYS_HE[day]} ` : `${DAYS_EN[day]} at `;
  return { open: false, state: he ? 'סגור' : 'Closed', detail: he ? `נפתח ${when}ב-${time}` : `opens ${when}${time}` };
}
