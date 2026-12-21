'use client';
import { SearchNormal1 } from 'iconsax-react';
import { openChat } from '@/components/home/AskButton';
import { SearchCombobox } from './SearchCombobox';
import { SearchOverlay } from './SearchOverlay';

/** The desktop bar (web_search_results_screen.dart, _buildSearchBar): 64
 *  high, the glass, the words, and Search at the end — with the same results
 *  dropping down under it as on the home page. */
export function DeskSearchBox({ q, lang, placeholder, button }: { q: string; lang: 'he' | 'en'; placeholder: string; button: string }) {
  return (
    <SearchCombobox key={q} lang={lang} initial={q} placeholder={placeholder}
      className="max-w-[820px]"
      barClassName="h-16 rounded-[50px] border border-line bg-white shadow-[0_6px_24px_rgba(0,0,0,0.06)]"
      inputClassName="mx-3 h-11 rounded-full bg-section px-6 text-base text-[#1C1C1E] placeholder:text-[#6D6D6D]"
      before={<SearchNormal1 aria-hidden size={20} color="#6D6D6D" className="ms-6 shrink-0" />}
      after={<button type="submit" className="me-2 h-12 shrink-0 rounded-[50px] bg-midblue px-8 text-base font-medium text-white hover:bg-midblue/90">{button}</button>} />
  );
}

/** The phone's pill (search_results_screen.dart): the words searched and
 *  how many were found — tapped, to search again. */
export function PhoneSearchBox({ q, lang, placeholder, count }: { q: string; lang: 'he' | 'en'; placeholder: string; count: string }) {
  return (
    <div className="mx-5 mb-4 mt-2">
      <SearchOverlay key={q} lang={lang} initial={q} placeholder={lang === 'he' ? 'חיפוש במודיעין...' : 'Search in Modiin…'}
        triggerClassName="flex h-12 w-full items-center gap-2.5 rounded-[50px] bg-surface px-4 text-start">
        <SearchNormal1 aria-hidden size={20} color="#888780" className="shrink-0" />
        <span dir="auto" className={`min-w-0 flex-1 truncate font-rubik text-[15px] ${q ? 'text-ink' : 'text-gray-light'}`}>{q || placeholder}</span>
        {count && <span className="shrink-0 font-rubik text-xs text-gray-meta">{count}</span>}
      </SearchOverlay>
    </div>
  );
}

/** Under the results, and where there are none: the AI chat, for what the
 *  search did not turn up (the client, 30 Nov). */
export function AskTheAi({ lang, found, className = '' }: { lang: 'he' | 'en'; found: boolean; className?: string }) {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  return (
    <div className={`flex flex-wrap items-center justify-center gap-x-5 gap-y-3 rounded-2xl bg-section px-5 py-5 text-center ${className}`}>
      <p className="text-[15px] text-ink">
        {found
          ? t('לא מצאתם את מה שחיפשתם?', 'Didn’t find what you were looking for?')
          : t('אפשר לשאול את ה-AI ולכתוב את השאלה בצ׳אט.', 'You can ask the AI and type your question in the chat.')}
      </p>
      <button type="button" onClick={openChat}
        className="flex h-12 items-center gap-2 rounded-full bg-[linear-gradient(135deg,#010928_20%,#00C4DC_130%)] px-6 text-sm font-semibold text-white">
        <img src="/web/home/ai.svg" alt="" width={15} height={18} className="h-[18px] w-[15px]" />
        {t('שאלו את ה-AI', 'Ask the AI')}
      </button>
    </div>
  );
}
