'use client';
import type { Lang } from '@/lib/i18n';
import { statusWords, type Spans } from '@/lib/hours';
import { useWeekMinute } from '@/lib/useWeekMinute';

/** "פתוח עכשיו · עד 24:00" in green, "סגור · נפתח ב-12:00" in grey, from the
 *  opening hours; nothing where they are not known. [dark] for over a
 *  photograph, [short] for only the first half. */
export function LiveStatus({ hours, lang, dark = false, short = false, className = '' }: {
  hours: Spans | null; lang: Lang; dark?: boolean; short?: boolean; className?: string;
}) {
  const now = useWeekMinute();
  if (!hours || now == null) return null;
  const { open, state, detail } = statusWords(hours, now, lang);
  const color = open ? (dark ? 'text-[#4ADE80]' : 'text-[#15803D]') : dark ? 'text-white/85' : 'text-[#5F5E5A]';
  return (
    <span className={`inline-flex min-w-0 items-center gap-1.5 ${color} ${className}`}>
      {(dark || short) && <span aria-hidden className="size-2 shrink-0 rounded-full bg-current" />}
      <span className="truncate"><span className="font-semibold">{state}</span>{!short && detail && ` · ${detail}`}</span>
    </span>
  );
}
