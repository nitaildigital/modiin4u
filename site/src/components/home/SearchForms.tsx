'use client';
import { SearchNormal1 } from 'iconsax-react';
import { SearchCombobox } from '@/components/search/SearchCombobox';
import { SearchOverlay } from '@/components/search/SearchOverlay';
import { AskButton } from './AskButton';

/** The hero's bar (web_home_screen.dart, _buildSearchBar): 751 × 70, the
 *  glass, the words, and Ask at the end. Typing shows results under it;
 *  Ask opens the chat. */
export function HeroSearch({ lang, placeholder, ask }: { lang: 'he' | 'en'; placeholder: string; ask: string }) {
  return (
    <SearchCombobox lang={lang} placeholder={placeholder}
      className="mx-auto w-[751px] max-w-[calc(100%-48px)]"
      barClassName="h-[70px] gap-3 rounded-[50px] bg-white ps-6 pe-3"
      inputClassName="h-full text-base leading-[1.21] text-[#1F1F1F] placeholder:text-[#4F4F4F]"
      before={<img src="/web/home/search.svg" alt="" width={24} height={24} className="size-6 shrink-0" />}
      after={<AskButton label={ask}
        className="flex h-[46px] shrink-0 items-center gap-2 rounded-[60px] bg-[linear-gradient(155.6deg,#010928_11%,#00C4DC_95%)] px-10 text-base font-semibold leading-6 text-white" />} />
  );
}

/** The phone's bar (home_screen.dart, _buildHeader): tapping it searches, on
 *  a screen of its own; Ask opens the chat (the client, 30 Nov — the bar had
 *  opened the chat, and the search hid behind its small magnifier). */
export function PhoneSearch({ lang, placeholder, ask }: { lang: 'he' | 'en'; placeholder: string; ask: string }) {
  return (
    <div className="mx-4 flex h-12 items-center rounded-[50px] bg-white">
      <SearchOverlay lang={lang} placeholder={placeholder}
        triggerClassName="flex h-12 min-w-0 flex-1 items-center gap-2.5 rounded-s-[50px] ps-4 text-start text-[#6D6D6D]">
        <SearchNormal1 aria-hidden size={18} color="currentColor" className="shrink-0" />
        <span className="truncate text-sm">{placeholder}</span>
      </SearchOverlay>
      <AskButton label={ask}
        className="m-[5px] flex shrink-0 items-center gap-2 rounded-[60px] bg-[linear-gradient(135deg,#010928_20%,#00C4DC_90%)] px-4 py-[7px] text-base font-semibold leading-[1.21] text-white" />
    </div>
  );
}
