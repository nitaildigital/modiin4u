import Link from 'next/link';
import { tr, type Lang } from '@/lib/i18n';
import { href } from '@/lib/seo';
import { shabbatWeek } from '@/lib/data/shabbat';
import { ShabbatWeekPanel } from '@/components/municipal/Shabbat';

/** The coming Shabbat on the home page (the client, 21 Dec): candle lighting,
 *  havdalah and the parasha, the same Hebcal times as the Shabbat page
 *  (shabbatWeek), with a link to it. Hebcal names the coming Shabbat, so once
 *  it ends the card moves on to the next, within the hour the reading is
 *  kept for. Nothing when Hebcal cannot be read: a card without times says
 *  nothing. */
export async function ShabbatCard({ lang }: { lang: Lang }) {
  const week = await shabbatWeek();
  if (!week?.candles || !week.havdalah) return null;
  const t = tr(lang);
  return (
    <section className="wrap mt-5 desk:mt-10">
      <div className="mx-auto max-w-[430px] desk:max-w-[720px]">
        <ShabbatWeekPanel week={week} lang={lang} />
        <p className="mt-3 text-sm font-medium">
          <Link prefetch={false} href={href('/shabat-times-modiin/')} className="text-midblue hover:underline">
            {t('לכל זמני השבת במודיעין ←', "All Shabbat times in Modi'in →")}
          </Link>
        </p>
      </div>
    </section>
  );
}
