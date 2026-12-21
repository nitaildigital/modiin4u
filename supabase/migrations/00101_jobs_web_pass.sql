-- ============================================================
-- Modiin4u — Migration 00101
-- The jobs pages on the website: slug addresses, applications counted, and
-- a page for a job that has ended
--
-- The client (21 Dec):
--   * /jobs/<slug>/ instead of /jobs/<id>/. A job gets its slug from its
--     business's and the start of its id (alaesh-modiin-275c12) unless one is
--     written in; the old addresses go on to the new ones.
--   * Each tap on "call" or "WhatsApp" on a job is counted
--     (job_apply_clicks), so businesses can be told how many people were
--     sent to them.
--   * A job past its date, or closed, still opens, and says it is no longer
--     open. Visitors may not read such a row (00052), so job_ended hands
--     back only what the page prints: its title and its business.
--   * The intro and the questions of /jobs/ are the `jobs` information page,
--     written in the panel like the events page (00099).
--
-- Safe to run more than once.
-- ============================================================

-- ─── 1. Slugs ───

alter table public.jobs add column if not exists slug text;

create or replace function public.jobs_set_slug()
returns trigger
language plpgsql
set search_path = public
as $$
begin
  if coalesce(btrim(new.slug), '') = '' then
    new.slug := coalesce((select b.slug from businesses b where b.id = new.business_id), 'job')
                || '-' || substr(replace(new.id::text, '-', ''), 1, 6);
  end if;
  return new;
end;
$$;

drop trigger if exists jobs_set_slug on public.jobs;
create trigger jobs_set_slug
  before insert on public.jobs
  for each row execute function public.jobs_set_slug();

update public.jobs j
   set slug = coalesce((select b.slug from businesses b where b.id = j.business_id), 'job')
              || '-' || substr(replace(j.id::text, '-', ''), 1, 6)
 where coalesce(btrim(j.slug), '') = '';

create unique index if not exists idx_jobs_slug on public.jobs (slug);

-- ─── 2. Applications counted ───

create table if not exists public.job_apply_clicks (
  id         uuid primary key default gen_random_uuid(),
  job_id     uuid not null references public.jobs(id) on delete cascade,
  kind       text not null check (kind in ('call', 'whatsapp', 'email')),
  created_at timestamptz not null default now()
);

create index if not exists idx_job_apply_clicks_job on public.job_apply_clicks (job_id, created_at desc);

alter table public.job_apply_clicks enable row level security;

drop policy if exists job_apply_clicks_read on public.job_apply_clicks;
create policy job_apply_clicks_read on public.job_apply_clicks
  for select using (is_admin());

grant select on public.job_apply_clicks to authenticated;
grant all on public.job_apply_clicks to service_role;

-- Counts one tap, for a job that is open.
create or replace function public.record_job_apply(p_job uuid, p_kind text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_kind not in ('call', 'whatsapp', 'email') then
    return;
  end if;
  insert into job_apply_clicks (job_id, kind)
  select j.id, p_kind from jobs j
   where j.id = p_job and j.status = 'active' and (j.expires_at is null or j.expires_at > now());
end;
$$;

revoke all on function public.record_job_apply(uuid, text) from public;
grant execute on function public.record_job_apply(uuid, text) to anon, authenticated, service_role;

-- ─── 3. A job that has ended ───

create or replace function public.job_ended(p_key text)
returns table (title text, business_name text, business_slug text)
language sql
stable
security definer
set search_path = public
as $$
  select j.title, b.name, b.slug
    from jobs j
    left join businesses b on b.id = j.business_id
   where (j.slug = p_key or j.id::text = p_key)
     and j.status in ('active', 'expired', 'closed')
     and not (j.status = 'active' and (j.expires_at is null or j.expires_at > now()))
   limit 1;
$$;

revoke all on function public.job_ended(text) from public;
grant execute on function public.job_ended(text) to anon, authenticated, service_role;

-- ─── 4. The text of /jobs/ ───

insert into site_pages (slug, title_he, title_en)
values ('jobs', 'דרושים במודיעין', 'Jobs in Modiin')
on conflict (slug) do nothing;
