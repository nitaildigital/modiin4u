-- ============================================================
-- Modiin4u — Migration 00096
-- The order of the businesses in each category
--
-- The client (15 Dec): he sets by hand which businesses open a category's
-- page, each category on its own — 1st in Pizzerias, 3rd in Restaurants.
-- `entity_categories.sort_order` is that place; null, as every link starts,
-- means no place: the business follows the placed ones, promoted first,
-- then in the directory's own order.
--
-- Two functions write it, so that a whole change lands at once or not at
-- all. Both run as the caller (security invoker): the table's own policies
-- decide who may, and the column needs no new grant. The panel calls them;
-- visitors cannot.
--
-- Safe to run more than once.
-- ============================================================

alter table public.entity_categories add column if not exists sort_order integer;

alter table public.entity_categories drop constraint if exists entity_categories_sort_order_positive;
alter table public.entity_categories
  add constraint entity_categories_sort_order_positive check (sort_order is null or sort_order > 0);

comment on column public.entity_categories.sort_order is
  'The place set by hand in this category (1 first); null: after the placed ones, promoted first, then the default order.';

-- The category screen's save: exactly these businesses hold places 1, 2, 3…
-- in the category, in this order, and no other business has one.
create or replace function public.set_category_order(p_category uuid, p_businesses uuid[])
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_ids uuid[] := coalesce(p_businesses, '{}');
  v_set integer;
begin
  if not public.is_admin() then
    raise exception 'admins only' using errcode = '42501';
  end if;
  if (select count(distinct x) from unnest(v_ids) x) <> cardinality(v_ids) then
    raise exception 'a business is in the list twice' using errcode = '22023';
  end if;

  -- Two saves of one category follow each other rather than mixing.
  perform pg_advisory_xact_lock(hashtext('category_order'), hashtext(p_category::text));

  update entity_categories set sort_order = null
  where entity_type = 'business' and category_id = p_category
    and sort_order is not null and not (entity_id = any (v_ids));

  -- A main category also lists its sub-categories' businesses. One placed
  -- there needs a link of its own to keep the place on.
  insert into entity_categories (entity_type, entity_id, category_id)
  select 'business', b.id, p_category from businesses b
  where b.id = any (v_ids)
    and not exists (select 1 from entity_categories e
                    where e.entity_type = 'business' and e.entity_id = b.id and e.category_id = p_category);

  update entity_categories e set sort_order = p.place
  from unnest(v_ids) with ordinality as p(id, place)
  where e.entity_type = 'business' and e.category_id = p_category and e.entity_id = p.id;
  get diagnostics v_set = row_count;

  -- Row security refuses an update by matching nothing; say so.
  if v_set <> cardinality(v_ids) then
    raise exception 'the order was not saved' using errcode = '42501';
  end if;
end $$;

-- The business screen's field: this business's place in one category, or
-- null for none. A place already taken is given to this business, and the
-- one there moves down, with those right after it, until a free number.
create or replace function public.set_business_position(p_business uuid, p_category uuid, p_position integer)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_free integer;
  v_set integer;
begin
  if not public.is_admin() then
    raise exception 'admins only' using errcode = '42501';
  end if;
  if p_position is not null and p_position < 1 then
    raise exception 'a position starts at 1' using errcode = '22023';
  end if;

  perform pg_advisory_xact_lock(hashtext('category_order'), hashtext(p_category::text));

  if p_position is not null then
    v_free := p_position;
    while exists (select 1 from entity_categories
                  where entity_type = 'business' and category_id = p_category
                    and entity_id <> p_business and sort_order = v_free) loop
      v_free := v_free + 1;
    end loop;
    update entity_categories set sort_order = sort_order + 1
    where entity_type = 'business' and category_id = p_category
      and entity_id <> p_business and sort_order >= p_position and sort_order < v_free;
  end if;

  update entity_categories set sort_order = p_position
  where entity_type = 'business' and category_id = p_category and entity_id = p_business;
  get diagnostics v_set = row_count;
  if v_set = 0 then
    raise exception 'the position was not saved' using errcode = '42501';
  end if;
end $$;

revoke all on function public.set_category_order(uuid, uuid[]) from public, anon;
revoke all on function public.set_business_position(uuid, uuid, integer) from public, anon;
grant execute on function public.set_category_order(uuid, uuid[]) to authenticated, service_role;
grant execute on function public.set_business_position(uuid, uuid, integer) to authenticated, service_role;

-- The API learns of the new column and functions at once.
notify pgrst, 'reload schema';
