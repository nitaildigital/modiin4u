'use client';
import { useEffect, useRef, useState } from 'react';
import { browserDb } from '@/lib/supabase';

/** What the pop-up prints about the deal, worked out on the server. */
export type RedeemInfo = {
  business: string | null; logo: string | null; title: string;
  /** "27.12.2026, 23:00", or null for a deal with no end. */
  until: string | null;
  /** The terms, a line each. */
  terms: string[];
};

type Words = Record<'button' | 'ended' | 'close' | 'copy' | 'copied' | 'code' | 'validUntil' | 'terms' | 'useCode' | 'showScreen' | 'failed' | 'closedNow' | 'loading', string>;

/** "למימוש ההטבה": until the app is live, a resident takes a deal from its
 *  page (the client, 21 Dec) — no login, no SMS. The click opens a pop-up
 *  with the coupon code, or, for a deal without one, a screen to show at the
 *  business, and is counted (web_redeem_offer, 00100). The code is asked for
 *  only then, so the page's own HTML does not carry it. [ended] shows the
 *  button as spent: "ההטבה הסתיימה". */
export function RedeemButton({ offerId, info, words, ended, className = '' }: {
  offerId: string; info: RedeemInfo; words: Words; ended: boolean; className?: string;
}) {
  const [open, setOpen] = useState(false);
  const [state, setState] = useState<'loading' | 'open' | 'closed' | 'failed'>('loading');
  const [code, setCode] = useState<string | null>(null);
  const [copied, setCopied] = useState(false);
  const closeRef = useRef<HTMLButtonElement>(null);
  const base = `flex h-12 w-full items-center justify-center rounded-[60px] px-6 text-base font-semibold leading-6 ${className}`;

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape') setOpen(false); };
    document.addEventListener('keydown', onKey);
    const overflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    closeRef.current?.focus();
    return () => { document.removeEventListener('keydown', onKey); document.body.style.overflow = overflow; };
  }, [open]);

  if (ended) {
    return <button type="button" disabled className={`${base} cursor-not-allowed bg-[#E5E5E5] text-[#6D6D6D]`}>{words.ended}</button>;
  }

  async function start() {
    setOpen(true);
    setState('loading');
    setCopied(false);
    const { data, error } = await browserDb().rpc('web_redeem_offer', { p_offer: offerId });
    const row = (Array.isArray(data) ? data[0] : data) as { open: boolean; code: string | null } | null;
    if (error || !row) { setState('failed'); return; }
    if (!row.open) { setState('closed'); return; }
    setCode(row.code);
    setState('open');
  }

  async function copy() {
    if (!code) return;
    try {
      await navigator.clipboard.writeText(code);
    } catch {
      const area = document.createElement('textarea');
      area.value = code; document.body.appendChild(area); area.select();
      document.execCommand('copy'); area.remove();
    }
    setCopied(true);
    setTimeout(() => setCopied(false), 2000);
  }

  return (
    <>
      <button type="button" onClick={start} className={`${base} bg-midblue text-white hover:opacity-90`}>{words.button}</button>
      {open && (
        <div className="fixed inset-0 z-[70] flex items-end justify-center bg-black/50 desk:items-center" onClick={() => setOpen(false)}>
          <div role="dialog" aria-modal="true" aria-label={info.title} onClick={(e) => e.stopPropagation()}
            className="max-h-[90vh] w-full max-w-md overflow-y-auto rounded-t-2xl bg-white p-6 desk:rounded-2xl">
            <div className="flex items-center gap-3">
              {info.logo && <img src={info.logo} alt="" className="size-12 shrink-0 rounded-full border border-line bg-white object-contain" />}
              <div className="min-w-0 flex-1">
                {info.business && <p className="truncate text-sm text-[#6D6D6D]">{info.business}</p>}
                <h2 className="text-lg font-semibold leading-snug text-[#1C1C1E]">{info.title}</h2>
              </div>
            </div>

            {state === 'loading' && <p className="mt-6 text-center text-sm text-[#6D6D6D]">{words.loading}</p>}
            {state === 'failed' && <p role="alert" className="mt-6 text-center text-sm text-[#C0392B]">{words.failed}</p>}
            {state === 'closed' && <p role="alert" className="mt-6 text-center text-base font-semibold text-[#C0392B]">{words.closedNow}</p>}
            {state === 'open' && (
              <>
                <div className="mt-6 rounded-xl border border-dashed border-midblue bg-[#EEF3FB] p-5 text-center">
                  {code ? (
                    <>
                      <p className="text-xs font-medium text-[#6D6D6D]">{words.code}</p>
                      <p dir="ltr" className="mt-2 break-all font-nunito text-4xl font-bold tracking-wider text-midblue">{code}</p>
                      <button type="button" onClick={copy}
                        className="mt-4 h-10 rounded-[60px] border border-midblue bg-white px-6 text-sm font-medium text-midblue">
                        {copied ? words.copied : words.copy}
                      </button>
                    </>
                  ) : (
                    <p className="text-xl font-semibold text-midblue">{words.showScreen}</p>
                  )}
                </div>
                {code && <p className="mt-3 text-center text-sm text-[#3D3D3D]">{words.useCode}</p>}
                {info.until && (
                  <p className="mt-4 text-sm text-[#3D3D3D]"><span className="font-semibold">{words.validUntil}</span> {info.until}</p>
                )}
                {info.terms.length > 0 && (
                  <div className="mt-4">
                    <p className="text-sm font-semibold text-[#1F1F1F]">{words.terms}</p>
                    <ul className="mt-1 text-sm leading-[1.5] text-[#6D6D6D]">
                      {info.terms.map((l, i) => <li key={i} className="flex"><span className="w-[18px] shrink-0 text-center">•</span><span>{l}</span></li>)}
                    </ul>
                  </div>
                )}
              </>
            )}
            <button ref={closeRef} type="button" onClick={() => setOpen(false)}
              className="mt-6 h-11 w-full rounded-[60px] border border-line text-base font-medium text-[#3D3D3D]">{words.close}</button>
          </div>
        </div>
      )}
    </>
  );
}
