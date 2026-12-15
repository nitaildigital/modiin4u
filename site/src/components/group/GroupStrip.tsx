import { CONTACT } from '@/lib/config';
import type { Lang } from '@/lib/i18n';
import { tr } from '@/lib/i18n';
import { FACES } from './faces';
import { GroupLink } from './GroupLink';

const LOGO = 'M24 12.073C24 5.405 18.627 0 12 0S0 5.405 0 12.073C0 18.1 4.388 23.094 10.125 24v-8.437H7.078v-3.49h3.047V9.413c0-3.026 1.792-4.697 4.533-4.697 1.312 0 2.686.236 2.686.236v2.97h-1.513c-1.491 0-1.956.93-1.956 1.874v2.25h3.328l-.532 3.49h-2.796V24C19.612 23.094 24 18.1 24 12.073z';

/** "Join the residents' Facebook group", under the headline of a story and
 *  the name of a business (the client's brief, 15 Dec). Part of the page,
 *  drawn by the server at a fixed height, so nothing moves as it loads; its
 *  look and movement are `.m4u-gstrip` in globals.css. */
export function GroupStrip({ placement, members, lang }: { placement: 'article' | 'business'; members: number; lang: Lang }) {
  const t = tr(lang);
  const k = Math.floor(members / 1000);
  const he = k > 0 ? `${k} אלף` : String(members);
  const en = k > 0 ? `${k}K` : String(members);
  return (
    <GroupLink url={CONTACT.facebookGroup} placement={placement}
      label={t('הצטרפות לקבוצת הפייסבוק מודיעין מודיעינים (נפתח בחלון חדש)', 'Join the Modiin Modiinim Facebook group (opens in a new tab)')}>
      <span className="m4u-gstrip__people" aria-hidden="true">
        <span className="m4u-gstrip__logo"><svg viewBox="0 0 24 24"><path fill="#0866FF" d={LOGO} /></svg></span>
        {FACES[placement].map((face, i) => <span key={i} className="m4u-gstrip__face">{face}</span>)}
        <span className="m4u-gstrip__count" dir="ltr">+{en}</span>
      </span>
      <span className="m4u-gstrip__text">
        <span className="m4u-gstrip__title">
          {placement === 'article'
            ? t('רוצים לדעת ראשונים?', 'Want to know first?')
            : t('מחפשים המלצות מתושבים?', 'Looking for local tips?')}
        </span>
        <span className="m4u-gstrip__sub">{t(`${he} תושבים במודיעין מודיעינים`, `${en} residents in Modiin Modiinim`)}</span>
      </span>
      <span className="m4u-gstrip__btn">
        {t('הצטרפו', 'Join')}
        <svg className="m4u-gstrip__arrow" viewBox="0 0 16 16" aria-hidden="true"><path d="M10 3 5 8l5 5" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" /></svg>
      </span>
    </GroupLink>
  );
}
