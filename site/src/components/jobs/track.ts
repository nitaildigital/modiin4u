import { browserDb } from '@/lib/supabase';

/** Counts a tap on "call", WhatsApp or e-mail for a job (the client, 21 Dec),
 *  in analytics as `job_apply_click` and in the database
 *  (record_job_apply, 00101), so a business can be told how many people
 *  were sent to it. */
export function trackApply(jobId: string, kind: 'call' | 'whatsapp' | 'email', placement: string) {
  const gtag = (window as unknown as { gtag?: (...a: unknown[]) => void }).gtag;
  gtag?.('event', 'job_apply_click', { job_id: jobId, method: kind, placement, page_path: location.pathname });
  void browserDb().rpc('record_job_apply', { p_job: jobId, p_kind: kind }).then(() => undefined, () => undefined);
}
