'use client';
import type { ReactNode } from 'react';
import { trackApply } from './track';

export type ApplyWay = { kind: 'call' | 'whatsapp' | 'email'; label: string; href: string };

/** The ways to apply, each counted when tapped (trackApply). */
export function ApplyLinks({ jobId, ways, placement, className = '', itemClass, icons }: {
  jobId: string; ways: ApplyWay[]; placement: string; className?: string; itemClass: string; icons?: Partial<Record<ApplyWay['kind'], ReactNode>>;
}) {
  return (
    <div className={className}>
      {ways.map((w) => (
        <a key={w.kind} href={w.href} className={itemClass} onClick={() => trackApply(jobId, w.kind, placement)}
          {...(w.kind === 'whatsapp' ? { target: '_blank', rel: 'noopener' } : {})}>
          {icons?.[w.kind]}{w.label}
        </a>
      ))}
    </div>
  );
}
