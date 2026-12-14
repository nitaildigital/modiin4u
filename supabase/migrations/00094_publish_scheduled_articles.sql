-- ============================================================
-- Modiin4u — Migration 00094
-- Publishing scheduled articles at their time
--
-- Every minute, each scheduled article (00093) whose `published_at` has
-- come is set to published. It is an ordinary change of status, so what
-- publishing does from the panel happens here too: the push notification is
-- queued (queue_publish_push, when the article asks for one) and
-- `updated_at` moves. The time it was published is the time it was set
-- for, which the article keeps.
--
-- Run by pg_cron as the database owner; no one else may call it.
-- Safe to run more than once: the job is replaced by name.
-- ============================================================

create or replace function public.publish_scheduled_articles()
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  n integer;
begin
  update public.articles
     set status = 'published'
   where status = 'scheduled'
     and published_at is not null
     and published_at <= now();
  get diagnostics n = row_count;
  return n;
end;
$$;

revoke all on function public.publish_scheduled_articles() from public, anon, authenticated;

-- Every minute; scheduled again under the same name on a re-run.
select cron.unschedule('publish-scheduled-articles')
 where exists (select 1 from cron.job where jobname = 'publish-scheduled-articles');
select cron.schedule('publish-scheduled-articles', '* * * * *',
  $job$ select public.publish_scheduled_articles(); $job$);
