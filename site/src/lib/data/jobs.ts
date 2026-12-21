import { cache } from 'react';
import { db } from '@/lib/supabase';
import type { Lang } from '@/lib/i18n';
import { telNumber, waNumber } from '@/lib/contact';
import { isUuid } from '@/lib/params';

/** A job opening as the site shows it (jobs, 00052 / 00069): the open ones
 *  only — status active and not past expires_at, which is also all the
 *  database lets a visitor read. */
export type Job = {
  id: string; slug: string | null; title: string; description: string | null; responsibilities: string | null; requirements: string | null;
  job_type: string | null; scope: string | null; experience: string | null; schedule: string | null; location: string | null;
  salary_min: number | null; salary_max: number | null; salary_period: string | null; hours: string | null;
  image_url: string | null; images: string[] | null;
  for_youth: boolean | null; for_students: boolean | null; no_experience: boolean | null; shift_work: boolean | null;
  contact_name: string | null; contact_phone: string | null; contact_whatsapp: string | null; contact_email: string | null;
  apply_by_call: boolean | null; apply_by_whatsapp: boolean | null; apply_by_email: boolean | null; apply_by_form: boolean | null;
  published_at: string | null; expires_at: string | null; created_at: string | null; updated_at: string | null;
  is_featured: boolean | null; boosted_until: string | null; promoted_until: string | null;
  businesses: { id: string; slug: string | null; name: string; name_en: string | null; logo_url: string | null; cover_url: string | null; address: string | null } | null;
  categories: { name: string | null; name_en: string | null } | null;
  neighborhoods: { id: string; name: string | null; name_en: string | null } | null;
};

const COLS = 'id,slug,title,description,responsibilities,requirements,job_type,scope,experience,schedule,location,salary_min,salary_max,salary_period,hours,'
  + 'image_url,images,for_youth,for_students,no_experience,shift_work,contact_name,contact_phone,contact_whatsapp,contact_email,'
  + 'apply_by_call,apply_by_whatsapp,apply_by_email,apply_by_form,published_at,expires_at,created_at,updated_at,is_featured,boosted_until,promoted_until,'
  + 'businesses(id,slug,name,name_en,logo_url,cover_url,address),categories(name,name_en),neighborhoods(id,name,name_en)';

const open = () => `expires_at.is.null,expires_at.gt.${new Date().toISOString()}`;

const later = (iso: string | null) => !!iso && Date.parse(iso) > Date.now();

/** The open jobs: the promoted first, then the boosted and featured, then
 *  the newest (the client, 21 Dec). */
export const openJobs = cache(async (): Promise<Job[]> => {
  const { data } = await db.from('jobs').select(COLS).eq('status', 'active').or(open())
    .order('published_at', { ascending: false, nullsFirst: false }).limit(200);
  const rank = (j: Job) => (later(j.promoted_until) ? 0 : later(j.boosted_until) || j.is_featured ? 1 : 2);
  return ((data ?? []) as unknown as Job[]).sort((a, b) => rank(a) - rank(b));
});

/** One open job by its slug, or by its id (the address it had before the
 *  slugs, which the page sends on); null when it is closed, expired or not
 *  there. */
export const jobByKey = cache(async (key: string): Promise<Job | null> => {
  if (!key.trim()) return null;
  const { data } = await db.from('jobs').select(COLS).eq(isUuid(key) ? 'id' : 'slug', key).eq('status', 'active').or(open()).maybeSingle();
  return (data as unknown as Job) ?? null;
});

/** A job that has ended or was closed, as far as the page may say it: its
 *  title and its business (job_ended, 00101); null when there is no such job. */
export const jobEnded = cache(async (key: string): Promise<{ title: string; business_name: string | null; business_slug: string | null } | null> => {
  if (!key.trim()) return null;
  const { data } = await db.rpc('job_ended', { p_key: key }).then((r) => r, () => ({ data: null }));
  const row = (Array.isArray(data) ? data[0] : data) as { title: string; business_name: string | null; business_slug: string | null } | null;
  return row ?? null;
});

/** Where a job's page is. */
export const jobPath = (j: Pick<Job, 'id' | 'slug'>) => `/jobs/${j.slug?.trim() || j.id}/`;

/** Other open jobs to read next: the same business's first, then the rest
 *  as they are ordered. */
export async function moreJobs(j: Job, most = 6): Promise<Job[]> {
  const all = (await openJobs()).filter((x) => x.id !== j.id);
  const mine = all.filter((x) => x.businesses?.id === j.businesses?.id);
  return [...mine, ...all.filter((x) => !mine.includes(x))].slice(0, most);
}

/** A business's open jobs, newest first, for its page; a failed read shows
 *  none rather than no page. */
export async function jobsOfBusiness(businessId: string): Promise<Job[]> {
  const { data } = await db.from('jobs').select(COLS).eq('business_id', businessId).eq('status', 'active').or(open())
    .order('published_at', { ascending: false, nullsFirst: false }).limit(10).then((r) => r, () => ({ data: null }));
  return (data ?? []) as unknown as Job[];
}

// The labels of the app's Post a Job form (lib/features/jobs/models/job.dart).
const TYPES: Record<string, [string, string]> = {
  full_time: ['משרה מלאה', 'Full-time'], part_time: ['משרה חלקית', 'Part-time'], shifts: ['משמרות', 'Shifts'],
  temporary: ['זמנית', 'Temporary'], freelance: ['פרילנס', 'Freelance'], internship: ['התמחות', 'Internship'],
};
const EXPERIENCE: Record<string, [string, string]> = {
  none: ['ללא ניסיון', 'No experience'], junior: ['שנת ניסיון ומעלה', '1+ year experience'],
  mid: ['3 שנות ניסיון ומעלה', '3+ years experience'], senior: ['5 שנות ניסיון ומעלה', '5+ years experience'],
};
const SCHEDULES: Record<string, [string, string]> = {
  fixed: ['שעות קבועות', 'Fixed hours'], shifts: ['עבודה במשמרות', 'Shift work'], flexible: ['שעות גמישות', 'Flexible hours'],
};
const PERIODS: Record<string, [string, string]> = { hour: ['לשעה', '/hour'], month: ['לחודש', '/month'], year: ['לשנה', '/year'], project: ['לפרויקט', '/project'] };

const pick = (m: Record<string, [string, string]>, v: string | null, lang: Lang) => (v && m[v] ? m[v][lang === 'he' ? 0 : 1] : null);
export const jobType = (j: Job, lang: Lang) => pick(TYPES, j.job_type, lang);
export const jobExperience = (j: Job, lang: Lang) => pick(EXPERIENCE, j.experience, lang);
export const jobSchedule = (j: Job, lang: Lang) => pick(SCHEDULES, j.schedule, lang);

const shekels = (n: number) => '₪' + Math.round(n).toLocaleString('en-US');
/** "₪38–45 לשעה", "₪9,000 לחודש"; null when no pay was entered. */
export function jobSalary(j: Job, lang: Lang): string | null {
  const lo = j.salary_min, hi = j.salary_max;
  if (lo == null && hi == null) return null;
  const amount = lo != null && hi != null && hi !== lo ? `${shekels(lo)}–${shekels(hi).slice(1)}` : shekels((lo ?? hi)!);
  const per = pick(PERIODS, j.salary_period, lang);
  // The amount kept left to right (an isolate), or Hebrew text reverses it:
  // "45–₪38 לשעה" instead of "₪38–45 לשעה".
  const ltr = `\u2066${amount}\u2069`;
  return per ? (lang === 'he' ? `${ltr} ${per}` : `${ltr}${per}`) : ltr;
}

export const jobBusiness = (j: Job, lang: Lang) =>
  j.businesses ? (lang === 'en' && j.businesses.name_en?.trim()) || j.businesses.name : null;

export function jobPlace(j: Job, lang: Lang): string | null {
  const n = j.neighborhoods ? (lang === 'en' && j.neighborhoods.name_en) || j.neighborhoods.name : null;
  return [j.location?.trim(), n].filter(Boolean).join(', ') || j.businesses?.address || null;
}

/** The marks the app shows on a card: for youth, students, no experience, shifts. */
export function jobFlags(j: Job, lang: Lang): string[] {
  const t = (he: string, en: string) => (lang === 'he' ? he : en);
  return [
    j.for_youth && t('מתאים לנוער', 'Youth jobs'),
    j.for_students && t('מתאים לסטודנטים', 'Students'),
    j.no_experience && t('ללא ניסיון', 'No experience'),
    j.shift_work && t('עבודה במשמרות', 'Shift work'),
  ].filter((x): x is string => !!x);
}

// ─── The list's cards ───

/** What a card prints, worked out on the server so the list's filters can
 *  run in the browser on plain data. */
export type JobCardData = {
  id: string; href: string; title: string; business: string | null; businessHref: string | null;
  logo: string | null; cover: string | null; place: string | null; type: string | null; pay: string | null;
  flags: string[]; posted: string; isNew: boolean; promoted: boolean;
  tel: string | null; wa: string | null; waText: string;
  jobType: string | null; shift: boolean; youth: boolean; students: boolean; noExperience: boolean;
  hood: string | null; hoodName: string | null; search: string;
};

/** "פורסם היום", "פורסם לפני 3 ימים". */
export function postedLabel(iso: string | null, lang: Lang): { text: string; days: number } {
  const he = lang === 'he';
  const day = (d: Date) => d.toLocaleDateString('en-CA', { timeZone: 'Asia/Jerusalem' });
  const days = iso ? Math.max(0, Math.round((Date.parse(day(new Date())) - Date.parse(day(new Date(iso)))) / 86_400_000)) : 0;
  const text = !iso ? '' : days === 0 ? (he ? 'פורסם היום' : 'Posted today')
    : days === 1 ? (he ? 'פורסם אתמול' : 'Posted yesterday')
    : he ? `פורסם לפני ${days} ימים` : `Posted ${days} days ago`;
  return { text, days };
}

export function jobCard(j: Job, lang: Lang): JobCardData {
  const posted = postedLabel(j.published_at || j.created_at, lang);
  const biz = jobBusiness(j, lang);
  const hoodName = j.neighborhoods ? (lang === 'en' && j.neighborhoods.name_en) || j.neighborhoods.name : null;
  const tel = j.apply_by_call ? telNumber(j.contact_phone) : null;
  const wa = j.apply_by_whatsapp ? waNumber(j.contact_whatsapp || j.contact_phone) : null;
  const type = jobType(j, lang);
  return {
    id: j.id, href: jobPath(j), title: j.title, business: biz,
    businessHref: j.businesses ? `/business/${j.businesses.slug || j.businesses.id}/` : null,
    logo: j.businesses?.logo_url ?? null, cover: j.image_url || j.images?.[0] || j.businesses?.cover_url || null,
    place: jobPlace(j, lang), type, pay: jobSalary(j, lang), flags: jobFlags(j, lang),
    posted: posted.text, isNew: !!(j.published_at || j.created_at) && posted.days < 3,
    promoted: later(j.promoted_until) || later(j.boosted_until) || !!j.is_featured,
    tel, wa,
    waText: lang === 'he' ? `שלום, אני פונה לגבי המשרה ${j.title}` : `Hello, I'm writing about the job ${j.title}`,
    jobType: j.job_type, shift: !!j.shift_work || j.job_type === 'shifts' || j.schedule === 'shifts',
    youth: !!j.for_youth, students: !!j.for_students, noExperience: !!j.no_experience || j.experience === 'none',
    hood: j.neighborhoods?.id ?? null, hoodName,
    search: [j.title, biz, j.description, j.location, hoodName].filter(Boolean).join(' ').toLowerCase(),
  };
}

/** The job types the filter offers, with their labels. */
export const JOB_TYPES = Object.entries(TYPES).map(([key, [he, en]]) => ({ key, he, en }));
