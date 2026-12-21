'use client';
import { createContext, useContext, useEffect, useRef, useState, type ReactNode } from 'react';
import { Danger, EmojiHappy, EmojiSad, Like1, MessageText1, Archive, TickCircle } from 'iconsax-react';
import type { Lang } from '@/lib/i18n';
import type { Poll, ReactionKind, Reactions } from '@/lib/data/articles';
import { anonRpc } from '@/lib/rest';
import { deviceId, keepReaction, keepVote, useOwn } from '@/lib/own';
import { toggleSaved, useSaved, type Saved } from '@/lib/saved';
import { WhatsAppMark } from '@/components/business/icons';

// What a reader does on a story without an account (the client's spec, 15
// Dec): react, answer its poll, share it and keep it.

type Ctx = {
  lang: Lang; counts: Reactions; mine: string | undefined;
  react: (kind: ReactionKind) => void; say: (text: string) => void; articleId: string;
};
const EngageContext = createContext<Ctx | null>(null);
const useEngage = () => useContext(EngageContext)!;

/** Holds the story's reactions, so that the bar's Like and the row at the
 *  end are one thing; and the short messages at the foot of the page. */
export function Engage({ articleId, counts: first, lang, children }: { articleId: string; counts: Reactions; lang: Lang; children: ReactNode }) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  const [counts, setCounts] = useState(first);
  const [message, setMessage] = useState<string | null>(null);
  const timer = useRef<ReturnType<typeof setTimeout> | null>(null);
  const turn = useRef(0);
  const mine = useOwn().react?.[articleId];
  useEffect(() => () => { if (timer.current) clearTimeout(timer.current); }, []);

  const say = (text: string) => {
    setMessage(text);
    if (timer.current) clearTimeout(timer.current);
    timer.current = setTimeout(() => setMessage(null), 3500);
  };

  // One reaction to a story: another takes its place, the same one again
  // takes it back. Drawn at once, then as the database counts.
  const react = async (kind: ReactionKind) => {
    const now = mine === kind ? null : kind;
    const before = { counts, mine };
    const my = ++turn.current;
    setCounts((c) => {
      const next = { ...c };
      if (mine && mine in next) next[mine as ReactionKind] = Math.max(0, next[mine as ReactionKind] - 1);
      if (now) next[now] += 1;
      return next;
    });
    const visitor = deviceId();
    keepReaction(articleId, now);
    const { data, error } = await anonRpc<Reactions>('react_to_article', { p_article: articleId, p_kind: now, p_visitor: visitor });
    // A later tap answers for itself.
    if (my !== turn.current) return;
    if (data) { setCounts(data); return; }
    setCounts(before.counts);
    keepReaction(articleId, before.mine ?? null);
    say(error?.message.includes('too-many') ? t('יותר מדי תגובות מהרשת הזו. נסו שוב מאוחר יותר', 'Too many from this network. Try again later') : t('לא נשמר. נסו שוב', 'Not saved. Try again'));
  };

  // The page may be older than the reader's own tap: theirs is never zero.
  const shown = mine && mine in counts ? { ...counts, [mine]: Math.max(1, counts[mine as ReactionKind]) } : counts;

  return (
    <EngageContext.Provider value={{ lang, counts: shown, mine, react, say, articleId }}>
      {children}
      {message && (
        <div role="status" className="fixed inset-x-0 bottom-[calc(var(--bars)+8px)] z-[60] flex justify-center px-4 desk:bottom-8">
          <p className="max-w-[90vw] break-words rounded-xl bg-[#323232] px-5 py-3.5 text-sm text-white shadow-lg">{message}</p>
        </div>
      )}
    </EngageContext.Provider>
  );
}

const KINDS: [ReactionKind, string, string, typeof Like1][] = [
  ['like', 'אהבתי', 'Liked it', Like1],
  ['happy', 'משמח', 'Happy', EmojiHappy],
  ['surprised', 'מפתיע', 'Surprising', Danger],
  ['disappointed', 'מאכזב', 'Let down', EmojiSad],
];

/** "מה דעתכם על הכתבה?": the four reactions, each with its count once it
 *  has one. */
export function ReactionRow() {
  const { lang, counts, mine, react } = useEngage();
  const he = lang === 'he';
  return (
    <section className="max-w-[640px]">
      <h2 className="text-lg font-semibold text-ink">{he ? 'מה דעתכם על הכתבה?' : 'What do you think of this story?'}</h2>
      <div className="mt-3 grid grid-cols-4 gap-2">
        {KINDS.map(([kind, h, e, Icon]) => {
          const on = mine === kind;
          return (
            <button key={kind} type="button" aria-pressed={on} onClick={() => react(kind)}
              className={`flex min-h-[60px] min-w-0 flex-col items-center justify-center gap-1 rounded-xl border px-1 py-2 text-xs ${on ? 'border-midblue bg-[#E8EEF7] font-semibold text-midblue' : 'border-line bg-white font-medium text-[#3D3D3D] hover:border-midblue'}`}>
              <Icon size={20} color="currentColor" variant={on ? 'Bold' : 'Linear'} />
              <span className="max-w-full whitespace-nowrap">{he ? h : e}{he && counts[kind] > 0 && ` · ${counts[kind]}`}</span>
              {!he && counts[kind] > 0 && <span>{counts[kind]}</span>}
            </button>
          );
        })}
      </div>
    </section>
  );
}

/** The editor's poll: a question with its answers, and how everyone voted
 *  once this device has. A vote stands; there is no second one. */
export function PollCard({ poll, results: first }: { poll: Poll; results: Record<string, number> }) {
  const { lang, say, articleId } = useEngage();
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  const [results, setResults] = useState(first);
  const [busy, setBusy] = useState(false);
  const mine = useOwn().vote?.[poll.id];
  const votes = (id: string) => Math.max(id === mine ? 1 : 0, results[id] ?? 0);
  const total = poll.options.reduce((s, o) => s + votes(o.id), 0);

  const vote = async (option: string) => {
    if (busy) return;
    setBusy(true);
    const { data } = await anonRpc<Record<string, number>>('vote_in_article_poll', { p_article: articleId, p_option: option, p_visitor: deviceId() });
    setBusy(false);
    if (!data) { say(t('ההצבעה לא נשמרה. נסו שוב', 'The vote was not saved. Try again')); return; }
    setResults(data);
    keepVote(poll.id, option);
  };

  return (
    <section className="max-w-[640px] rounded-xl bg-section p-4">
      <p className="text-xs font-semibold text-[#5F5E5A]">{t('סקר תושבים', 'Residents’ poll')}</p>
      <h2 dir="auto" className="mt-1.5 text-start text-base font-semibold text-ink">{poll.question}</h2>
      <ul className="mt-3 flex flex-col gap-2.5" aria-live="polite">
        {poll.options.map((o) => {
          const share = total ? Math.round((votes(o.id) / total) * 100) : 0;
          return (
            <li key={o.id}>
              {mine ? (
                <div className={`relative flex min-h-11 items-center justify-between gap-3 overflow-hidden rounded-lg border bg-white px-3 py-2 text-sm text-ink ${o.id === mine ? 'border-midblue font-semibold' : 'border-line'}`}>
                  <span aria-hidden className={`absolute inset-y-0 start-0 ${o.id === mine ? 'bg-[#DBE6F7]' : 'bg-[#EEEFF2]'}`} style={{ width: `${share}%` }} />
                  <span className="relative flex min-w-0 items-center gap-1.5">
                    <span dir="auto" className="min-w-0 break-words">{o.text}</span>
                    {o.id === mine && <TickCircle size={16} color="#123A72" variant="Bold" className="shrink-0" aria-label={t('הבחירה שלכם', 'Your answer')} />}
                  </span>
                  <span className="relative shrink-0">{share}%</span>
                </div>
              ) : (
                <button type="button" disabled={busy} onClick={() => vote(o.id)}
                  className="flex min-h-11 w-full items-center rounded-lg border border-line bg-white px-3 py-2 text-start text-sm font-medium text-ink hover:border-midblue disabled:opacity-60">
                  <span dir="auto" className="min-w-0 break-words">{o.text}</span>
                </button>
              )}
            </li>
          );
        })}
      </ul>
      {mine && <p className="mt-3 text-xs text-[#5F5E5A]">{total === 1 ? t('הצבעה אחת', '1 vote') : t(`${total.toLocaleString()} הצביעו`, `${total.toLocaleString()} votes`)}</p>}
    </section>
  );
}

/** The phone's bar over the bottom menu: Like and Comments with their
 *  counts, Share on WhatsApp — the widest, and green — and Save. */
export function ArticleBar({ item, url, comments }: { item: Saved; url: string; comments: number }) {
  const { lang, counts, mine, react, say } = useEngage();
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  const saved = useSaved().some((s) => s.id === item.id);
  const cell = 'flex h-12 min-w-12 shrink-0 items-center justify-center gap-1.5 rounded-full px-3 text-sm font-semibold';
  return (
    <div role="group" aria-label={t('פעולות על הכתבה', 'Story actions')}
      className="m4u-actionbar m4u-float fixed inset-x-3.5 bottom-[calc(var(--tabbar)+10px)] z-30 mx-auto flex max-w-[480px] items-center gap-1.5 rounded-full border border-line bg-white p-1.5 shadow-[0_8px_28px_rgba(15,22,30,0.14)] desk:hidden">
      <button type="button" aria-pressed={mine === 'like'} aria-label={t('אהבתי', 'Like')} onClick={() => react('like')}
        className={`${cell} ${mine === 'like' ? 'bg-[#E8EEF7] text-midblue' : 'text-ink'}`}>
        <Like1 aria-hidden size={20} color="currentColor" variant={mine === 'like' ? 'Bold' : 'Linear'} />{counts.like > 0 && counts.like}
      </button>
      <button type="button" aria-label={t('תגובות', 'Comments')} className={`${cell} text-ink`}
        onClick={() => document.getElementById('comments')?.scrollIntoView({ behavior: window.matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' })}>
        <MessageText1 aria-hidden size={20} color="currentColor" />{comments > 0 && comments}
      </button>
      <a href={`https://wa.me/?text=${encodeURIComponent(`${item.name}\n${url}`)}`} target="_blank" rel="noopener" aria-label={t('שיתוף בוואטסאפ', 'Share on WhatsApp')}
        className="flex h-12 min-w-0 flex-1 items-center justify-center gap-2 rounded-full bg-[#15803D] px-3 text-base font-semibold text-white">
        <WhatsAppMark size={22} />{t('שתפו', 'Share')}
      </a>
      <button type="button" aria-pressed={saved} aria-label={t('שמירה', 'Save')} className={`${cell} ${saved ? 'text-midblue' : 'text-ink'}`}
        onClick={() => {
          const now = toggleSaved(item);
          say(now == null ? t('הדפדפן הזה לא מאפשר לשמור', 'This browser does not allow saving')
            : now ? t('נשמר במכשיר הזה. הרשימה בתפריט, תחת „שמורים”', 'Saved on this device. Find it in the menu, under “Saved”')
              : t('הוסר מהשמורים', 'Removed from Saved'));
        }}>
        <Archive aria-hidden size={20} color="currentColor" variant={saved ? 'Bold' : 'Linear'} />
      </button>
    </div>
  );
}

/** How far down the story ([of], an element's id) the reader is: a thin line
 *  along the top of the phone's screen. */
export function ReadingProgress({ of }: { of: string }) {
  const line = useRef<HTMLSpanElement>(null);
  useEffect(() => {
    let frame = 0;
    const draw = () => {
      frame = 0;
      const el = document.getElementById(of);
      if (!el || !line.current) return;
      const box = el.getBoundingClientRect();
      // Full when the story's last line comes into view.
      const way = box.bottom + window.scrollY - window.innerHeight;
      line.current.style.transform = `scaleX(${way <= 0 ? 1 : Math.min(1, Math.max(0, window.scrollY / way))})`;
    };
    const ask = () => { frame ||= requestAnimationFrame(draw); };
    draw();
    window.addEventListener('scroll', ask, { passive: true });
    window.addEventListener('resize', ask);
    return () => { cancelAnimationFrame(frame); window.removeEventListener('scroll', ask); window.removeEventListener('resize', ask); };
  }, [of]);
  return (
    <span aria-hidden className="m4u-float pointer-events-none fixed inset-x-0 top-0 z-[45] h-[3px] desk:hidden">
      <span ref={line} className="block h-full origin-left bg-turquoise rtl:origin-right" style={{ transform: 'scaleX(0)' }} />
    </span>
  );
}
