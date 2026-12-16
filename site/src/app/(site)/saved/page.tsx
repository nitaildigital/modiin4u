import type { Metadata } from 'next';
import { getLang, tr } from '@/lib/i18n';
import { pageMetadata, SUFFIX } from '@/lib/seo';
import { SavedView } from '@/components/saved/SavedView';

export async function generateMetadata(): Promise<Metadata> {
  const t = tr(await getLang());
  // Each visitor's own list: nothing for a search engine.
  return pageMetadata({ path: '/saved/', title: t('שמורים', 'Saved') + SUFFIX, noindex: true });
}

/** /saved/ — the businesses this visitor saved, read from their own browser
 *  (lib/saved.ts). */
export default async function SavedPage() {
  const lang = await getLang();
  return (
    <div className="wrap max-w-[760px] pb-10 pt-6 desk:pb-[100px] desk:pt-14">
      <h1 className="font-nunito text-2xl font-semibold text-midblue desk:text-4xl">{tr(lang)('שמורים', 'Saved')}</h1>
      <SavedView lang={lang} />
    </div>
  );
}
