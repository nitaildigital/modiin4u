'use client';
import { useState } from 'react';
import type { Lang } from '@/lib/i18n';
import { anonRpc } from '@/lib/rest';
import { keepName, useOwn } from '@/lib/own';
import { refusal } from '@/lib/write-errors';

/** "היו כאן? דרגו בלחיצה": a tap on a star opens a short form — a name, and
 *  a few words for who wants to (the client, 16 Dec: no account). The review
 *  is shown, and counted in the rating, after the panel approves it. */
export function RateForm({ businessId, lang, className = '' }: { businessId: string; lang: Lang; className?: string }) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  const known = useOwn().name ?? '';
  const [typed, setTyped] = useState<string | null>(null);
  const [stars, setStars] = useState(0);
  const [text, setText] = useState('');
  const [state, setState] = useState<'idle' | 'sending' | 'sent'>('idle');
  const [error, setError] = useState<string | null>(null);
  const name = typed ?? known;

  const send = async (e: React.FormEvent) => {
    e.preventDefault();
    if (name.trim().length < 2) { setError(t('כתבו את השם שלכם', 'Enter your name')); return; }
    setError(null);
    setState('sending');
    const { error: failed } = await anonRpc('add_web_review', { p_business: businessId, p_rating: stars, p_name: name, p_text: text });
    if (failed) { setState('idle'); setError(refusal(failed.message, t)); return; }
    keepName(name.trim());
    setState('sent');
  };

  if (state === 'sent') {
    return <p role="status" className={`rounded-xl bg-section p-4 text-sm font-medium text-[#15803D] ${className}`}>{t('תודה! הביקורת התקבלה ותופיע אחרי אישור.', 'Thank you! Your review will appear once approved.')}</p>;
  }
  // 16 px, or an iPhone zooms the page in as the field is tapped.
  const field = 'w-full rounded-lg border border-line bg-white px-3 text-start text-base text-ink outline-none placeholder:text-[#6D6D6D] focus:border-midblue';
  return (
    <form onSubmit={send} className={`rounded-xl bg-section p-3 ${className}`}>
      <div className="flex flex-wrap items-center justify-between gap-x-4 gap-y-1">
        <div role="radiogroup" aria-label={t('הדירוג שלכם', 'Your rating')} className="flex">
          {[1, 2, 3, 4, 5].map((i) => (
            <button key={i} type="button" role="radio" aria-checked={stars === i} aria-label={t(i === 1 ? 'כוכב אחד' : `${i} כוכבים`, i === 1 ? '1 star' : `${i} stars`)}
              onClick={() => { setStars(i); setError(null); }} className="grid size-11 place-items-center">
              <img src={`/web/business/star24_${i <= stars ? 'full' : 'empty'}.svg`} alt="" width={26} height={26} className="size-[26px]" />
            </button>
          ))}
        </div>
        {stars === 0 && <p className="min-w-[110px] flex-1 px-1 text-[13px] leading-snug text-[#3D3D3D]">{t('היו כאן? דרגו בלחיצה', 'Been here? Tap to rate')}</p>}
      </div>
      {stars > 0 && (
        <div className="mt-2 flex flex-col gap-2 px-1 pb-1">
          <input value={name} onChange={(e) => setTyped(e.target.value)} maxLength={60} dir={name ? 'auto' : undefined} autoComplete="name"
            aria-label={t('השם שלכם', 'Your name')} placeholder={t('השם שלכם', 'Your name')} className={`${field} h-11`} />
          <textarea value={text} onChange={(e) => setText(e.target.value)} rows={3} maxLength={2000} dir={text ? 'auto' : undefined}
            aria-label={t('הביקורת שלכם', 'Your review')} placeholder={t('איך היה? (לא חובה)', 'How was it? (optional)')} className={`${field} block resize-none py-2.5 leading-6`} />
          <div className="flex items-center justify-between gap-3">
            <span className="text-xs text-[#5F5E5A]">{t('הביקורת תופיע באתר אחרי אישור', 'Shown on the site once approved')}</span>
            <button type="submit" disabled={state === 'sending'} className="h-11 shrink-0 rounded-full bg-midblue px-6 text-sm font-medium text-white disabled:opacity-60">
              {state === 'sending' ? t('שולח…', 'Sending…') : t('שליחה', 'Send')}
            </button>
          </div>
        </div>
      )}
      {error && <p role="alert" className="mt-2 px-1 text-sm text-[#C81E1E]">{error}</p>}
    </form>
  );
}
