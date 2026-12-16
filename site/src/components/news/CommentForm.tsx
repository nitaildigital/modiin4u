'use client';
import { useState } from 'react';
import type { Lang } from '@/lib/i18n';
import { anonRpc } from '@/lib/rest';
import { keepName, useOwn } from '@/lib/own';
import { refusal } from '@/lib/write-errors';

/** "מה אתם חושבים?": always there under a story, with no account (the
 *  client, 16 Dec). The name is asked once writing starts; the comment is
 *  shown after the panel approves it. */
export function CommentForm({ articleId, lang }: { articleId: string; lang: Lang }) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  const known = useOwn().name ?? '';
  const [typed, setTyped] = useState<string | null>(null);
  const [text, setText] = useState('');
  const [open, setOpen] = useState(false);
  const [state, setState] = useState<'idle' | 'sending' | 'sent'>('idle');
  const [error, setError] = useState<string | null>(null);
  const name = typed ?? known;

  const send = async (e: React.FormEvent) => {
    e.preventDefault();
    setOpen(true);
    if (text.trim().length < 2) { setError(t('כתבו תגובה', 'Write a comment')); return; }
    if (name.trim().length < 2) { setError(t('כתבו את השם שלכם', 'Enter your name')); return; }
    setError(null);
    setState('sending');
    const { error: failed } = await anonRpc('add_web_comment', { p_article: articleId, p_name: name, p_text: text });
    if (failed) { setState('idle'); setError(refusal(failed.message, t)); return; }
    keepName(name.trim());
    setText('');
    setOpen(false);
    setState('sent');
  };

  // 16 px, or an iPhone zooms the page in as the field is tapped.
  const field = 'w-full bg-transparent text-base text-ink outline-none placeholder:text-[#6D6D6D]';
  return (
    <form onSubmit={send} className="max-w-[640px]">
      <div className={`border border-line bg-white focus-within:border-midblue ${open ? 'rounded-2xl p-3' : 'flex items-center gap-2 rounded-full py-1 pe-1 ps-4'}`}>
        <textarea value={text} rows={open ? 3 : 1} maxLength={2000} dir={text ? 'auto' : undefined} aria-label={t('התגובה שלכם', 'Your comment')}
          placeholder={t('מה אתם חושבים?', 'What do you think?')}
          onFocus={() => { setOpen(true); setState((s) => (s === 'sent' ? 'idle' : s)); }} onChange={(e) => setText(e.target.value)}
          className={`${field} block resize-none text-start leading-6`} />
        {open && (
          <input value={name} onChange={(e) => setTyped(e.target.value)} maxLength={60} dir={name ? 'auto' : undefined} autoComplete="name"
            aria-label={t('השם שלכם', 'Your name')} placeholder={t('השם שלכם', 'Your name')}
            className={`${field} mt-2 h-11 border-t border-line text-start`} />
        )}
        <span className={open ? 'mt-2 flex items-center justify-between gap-3' : 'contents'}>
          {open && <span className="text-xs text-[#5F5E5A]">{t('התגובה תופיע באתר אחרי אישור', 'Shown on the site once approved')}</span>}
          <button type="submit" disabled={state === 'sending'} className="h-11 shrink-0 rounded-full bg-midblue px-5 text-sm font-medium text-white disabled:opacity-60">
            {state === 'sending' ? t('שולח…', 'Sending…') : t('שליחה', 'Send')}
          </button>
        </span>
      </div>
      {error && <p role="alert" className="mt-2 text-sm text-[#C81E1E]">{error}</p>}
      {state === 'sent' && <p role="status" className="mt-2 text-sm font-medium text-[#15803D]">{t('תודה! התגובה התקבלה ותופיע אחרי אישור.', 'Thank you! Your comment will appear once approved.')}</p>}
    </form>
  );
}
