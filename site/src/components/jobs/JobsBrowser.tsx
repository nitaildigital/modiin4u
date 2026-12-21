'use client';
import { useMemo, useState } from 'react';
import Link from 'next/link';
import { Briefcase, Call, Location, MoneySend, SearchNormal1 } from 'iconsax-react';
import type { Lang } from '@/lib/i18n';
import type { JobCardData } from '@/lib/data/jobs';
import { trackApply } from './track';

type Words = { search: string; type: string; allTypes: string; hood: string; allHoods: string; shifts: string; youth: string; students: string; noExp: string; none: string; clear: string; jobs: string; isNew: string; call: string };

/** The list of jobs with its search and filters (the client, 21 Dec): free
 *  text, kind of job, shifts, youth, students, no experience, neighbourhood.
 *  Every job is in the page's HTML; the filters only hide cards. */
export function JobsBrowser({ jobs, types, lang, words }: {
  jobs: JobCardData[]; types: { key: string; label: string }[]; lang: Lang; words: Words;
}) {
  const [q, setQ] = useState('');
  const [type, setType] = useState('');
  const [hood, setHood] = useState('');
  const [on, setOn] = useState<Record<string, boolean>>({});
  const hoods = useMemo(() => {
    const m = new Map<string, string>();
    for (const j of jobs) if (j.hood && j.hoodName) m.set(j.hood, j.hoodName);
    return [...m];
  }, [jobs]);
  const shown = jobs.filter((j) =>
    (!q.trim() || j.search.includes(q.trim().toLowerCase()))
    && (!type || j.jobType === type) && (!hood || j.hood === hood)
    && (!on.shift || j.shift) && (!on.youth || j.youth) && (!on.students || j.students) && (!on.noExp || j.noExperience));
  const filtered = !!(q || type || hood || Object.values(on).some(Boolean));
  const chip = (key: string, label: string) => (
    <button key={key} type="button" aria-pressed={!!on[key]} onClick={() => setOn((o) => ({ ...o, [key]: !o[key] }))}
      className={`h-9 shrink-0 rounded-full border px-4 text-sm font-medium ${on[key] ? 'border-midblue bg-midblue text-white' : 'border-line bg-white text-[#3D3D3D]'}`}>{label}</button>
  );
  const select = 'h-11 min-w-0 flex-1 rounded-xl border border-line bg-white px-3 text-sm text-[#1C1C1E] outline-none focus:border-midblue';

  return (
    <div>
      <div className="flex items-center gap-2 rounded-full border border-line bg-white px-4">
        <SearchNormal1 aria-hidden size={18} color="#6D6D6D" className="shrink-0" />
        <input type="search" value={q} onChange={(e) => setQ(e.target.value)} placeholder={words.search} aria-label={words.search}
          className="h-12 min-w-0 flex-1 bg-transparent text-base outline-none placeholder:text-[#6D6D6D]" />
      </div>
      <div className="mt-3 flex gap-2">
        <select value={type} onChange={(e) => setType(e.target.value)} aria-label={words.type} className={select}>
          <option value="">{words.allTypes}</option>
          {types.map((t) => <option key={t.key} value={t.key}>{t.label}</option>)}
        </select>
        {hoods.length > 0 && (
          <select value={hood} onChange={(e) => setHood(e.target.value)} aria-label={words.hood} className={select}>
            <option value="">{words.allHoods}</option>
            {hoods.map(([id, name]) => <option key={id} value={id}>{name}</option>)}
          </select>
        )}
      </div>
      <div className="-mx-4 mt-3 flex gap-2 overflow-x-auto px-4 pb-1 [scrollbar-width:none] desk:mx-0 desk:flex-wrap desk:px-0">
        {chip('shift', words.shifts)}{chip('youth', words.youth)}{chip('students', words.students)}{chip('noExp', words.noExp)}
      </div>
      <p className="mt-4 text-sm text-gray-text" aria-live="polite">
        {shown.length} {words.jobs}
        {filtered && <button type="button" onClick={() => { setQ(''); setType(''); setHood(''); setOn({}); }} className="ms-3 font-medium text-midblue">{words.clear}</button>}
      </p>
      {shown.length === 0 ? (
        <p className="mt-6 rounded-2xl border border-line px-6 py-10 text-center text-sm text-gray-text">{words.none}</p>
      ) : (
        <ul className="mt-4 grid grid-cols-1 gap-4 md:grid-cols-2 desk:grid-cols-3">
          {shown.map((j) => <li key={j.id} className="min-w-0"><JobCard j={j} words={words} /></li>)}
        </ul>
      )}
    </div>
  );
}

export function JobCard({ j, words }: { j: JobCardData; words: Pick<Words, 'isNew' | 'call'> }) {
  return (
    <article className="flex h-full min-w-0 flex-col overflow-hidden rounded-2xl border border-line bg-white">
      <Link prefetch={false} href={j.href} className="block min-w-0 flex-1">
        <span className="relative block h-36 bg-gradient-to-r from-[#0058B5] to-[#010A36]">
          {j.cover && <img src={j.cover} alt="" loading="lazy" className="size-full object-cover" />}
          {j.isNew && <span className="absolute start-3 top-3 rounded-full bg-orange px-3 py-1 text-xs font-semibold text-white">{words.isNew}</span>}
        </span>
        <span className="relative block p-4">
          <span className="absolute -top-7 end-4 flex size-12 items-center justify-center overflow-hidden rounded-xl border-2 border-white bg-[#E7ECF7]">
            {j.logo ? <img src={j.logo} alt="" loading="lazy" className="size-full object-cover" /> : <Briefcase aria-hidden size={22} color="#123A72" />}
          </span>
          {j.business && <span dir="auto" className="block truncate pe-14 text-sm text-[#4F4F4F]">{j.business}</span>}
          <span dir="auto" className="mt-1 line-clamp-2 break-words font-nunito text-lg font-semibold leading-snug text-navy">{j.title}</span>
          <span className="mt-2 flex flex-wrap items-center gap-x-4 gap-y-1 text-[13px] text-[#6D6D6D]">
            {j.place && <span className="flex min-w-0 max-w-full items-center gap-1"><Location aria-hidden size={14} color="#6D6D6D" className="shrink-0" /><span className="truncate">{j.place}</span></span>}
            {j.pay && <span className="flex items-center gap-1" dir="auto"><MoneySend aria-hidden size={14} color="#6D6D6D" />{j.pay}</span>}
          </span>
          {(j.type || j.flags.length > 0) && (
            <span className="mt-2.5 flex flex-wrap gap-1.5">
              {j.type && <span className="rounded-full bg-midblue/10 px-2.5 py-1 text-[11px] font-semibold text-midblue">{j.type}</span>}
              {j.flags.map((f) => <span key={f} className="rounded-full bg-[#F1F6FD] px-2.5 py-1 text-[11px] font-medium text-midblue">{f}</span>)}
            </span>
          )}
          {j.posted && <span className="mt-3 block text-xs text-[#8A8A8A]">{j.posted}</span>}
        </span>
      </Link>
      {(j.tel || j.wa) && (
        <div className="flex gap-2 border-t border-line p-3">
          {j.tel && (
            <a href={`tel:${j.tel}`} onClick={() => trackApply(j.id, 'call', 'card')}
              className="flex h-10 flex-1 items-center justify-center gap-2 rounded-full border border-midblue text-sm font-medium text-midblue">
              <Call aria-hidden size={16} color="currentColor" />{words.call}
            </a>
          )}
          {j.wa && (
            <a href={`https://wa.me/${j.wa}?text=${encodeURIComponent(j.waText)}`} target="_blank" rel="noopener" onClick={() => trackApply(j.id, 'whatsapp', 'card')}
              className="flex h-10 flex-1 items-center justify-center gap-2 rounded-full bg-[#25D366] text-sm font-medium text-white">WhatsApp</a>
          )}
        </div>
      )}
    </article>
  );
}
