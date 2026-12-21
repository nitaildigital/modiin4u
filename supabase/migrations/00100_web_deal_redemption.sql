-- ============================================================
-- Modiin4u — Migration 00100
-- Redeeming a deal on the website, until the app is live
--
-- The client (21 Dec): residents take a deal straight from its page, with no
-- login and no SMS. The button opens the coupon code (`offers.code`) or, for
-- a deal without one, a screen to show at the business. Each click is
-- counted, apart from `claim_count`, which counts the app's claims
-- (00049 works it out from `offer_claims` and would erase a web click).
--
-- `web_redeem_offer` is the one way in: it answers only for a deal that is
-- active and inside its dates, counts the click, and hands back the code. The
-- code is not printed on the page itself.
--
-- Safe to run more than once.
-- ============================================================

create table if not exists public.offer_web_claims (
  id         uuid primary key default gen_random_uuid(),
  offer_id   uuid not null references public.offers(id) on delete cascade,
  created_at timestamptz not null default now()
);

create index if not exists idx_offer_web_claims_offer on public.offer_web_claims (offer_id, created_at desc);

alter table public.offer_web_claims enable row level security;

-- Nobody reads or writes it through the API but the administrators (and the
-- function below, which runs as its owner).
drop policy if exists offer_web_claims_admin_read on public.offer_web_claims;
create policy offer_web_claims_admin_read on public.offer_web_claims
  for select using (is_admin());

grant select on public.offer_web_claims to authenticated;
grant all on public.offer_web_claims to service_role;

-- Counts one click and returns whether the deal is open, and its code (null
-- for a deal that has none).
create or replace function public.web_redeem_offer(p_offer uuid)
returns table (open boolean, code text)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_code text;
begin
  select o.code into v_code
    from offers o
   where o.id = p_offer
     and o.status = 'active'
     and (o.start_at is null or o.start_at <= now())
     and (o.end_at is null or o.end_at > now());
  if not found then
    return query select false, null::text;
    return;
  end if;
  insert into offer_web_claims (offer_id) values (p_offer);
  return query select true, nullif(btrim(v_code), '');
end;
$$;

revoke all on function public.web_redeem_offer(uuid) from public;
grant execute on function public.web_redeem_offer(uuid) to anon, authenticated, service_role;
