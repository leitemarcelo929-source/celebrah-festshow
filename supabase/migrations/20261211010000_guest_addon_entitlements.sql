-- CELEBRAH FESTSHOW — limite inicial e blocos adicionais de convidados.
-- Desenvolvimento/CI apenas. Não aplicar manualmente em produção.

create unique index if not exists order_items_tenant_id_id_uidx
  on public.order_items(tenant_id, id);

create table private.event_guest_entitlements (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null,
  client_id uuid not null,
  event_id uuid not null,
  base_order_id uuid not null,
  base_order_item_id uuid not null,
  base_guest_limit integer not null default 100 check (base_guest_limit = 100),
  bonus_guest_limit integer not null default 20 check (bonus_guest_limit = 20),
  base_price_snapshot_cents integer not null check (base_price_snapshot_cents >= 0),
  currency char(3) not null default 'BRL' check (currency = 'BRL'),
  created_at timestamptz not null default now(),
  unique (tenant_id, event_id),
  foreign key (tenant_id, client_id) references public.clients(tenant_id, id),
  foreign key (tenant_id, event_id) references public.events(tenant_id, id) on delete cascade,
  foreign key (tenant_id, base_order_id) references public.orders(tenant_id, id),
  foreign key (tenant_id, base_order_item_id) references public.order_items(tenant_id, id)
);

create table private.event_guest_addons (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null,
  event_id uuid not null,
  block_size integer not null check (block_size in (30, 50, 100) or block_size > 100),
  discount_percent integer not null check (discount_percent in (0, 15, 30)),
  base_price_snapshot_cents integer not null check (base_price_snapshot_cents > 0),
  calculated_price_cents integer not null check (calculated_price_cents >= 0),
  currency char(3) not null default 'BRL' check (currency = 'BRL'),
  status text not null default 'requested'
    check (status in ('requested', 'active', 'cancelled')),
  requested_by uuid not null references auth.users(id),
  confirmed_by uuid references auth.users(id),
  confirmed_at timestamptz,
  created_at timestamptz not null default now(),
  foreign key (tenant_id, event_id)
    references private.event_guest_entitlements(tenant_id, event_id) on delete cascade,
  check (
    (block_size = 30 and discount_percent = 0) or
    (block_size = 50 and discount_percent = 15) or
    (block_size >= 100 and discount_percent = 30)
  ),
  check (
    (status = 'active' and confirmed_by is not null and confirmed_at is not null) or
    (status <> 'active' and confirmed_by is null and confirmed_at is null)
  )
);

create index event_guest_addons_active_idx
  on private.event_guest_addons(tenant_id, event_id, status);

alter table private.event_guest_entitlements enable row level security;
alter table private.event_guest_addons enable row level security;
revoke all on private.event_guest_entitlements, private.event_guest_addons
  from public, anon, authenticated;
grant select, insert, update, delete on private.event_guest_entitlements,
  private.event_guest_addons to service_role;

create or replace function private.ensure_event_guest_entitlement(
  p_tenant_id uuid,
  p_client_id uuid,
  p_event_id uuid
)
returns table(
  entitlement_id uuid,
  base_guest_limit integer,
  bonus_guest_limit integer,
  base_price_snapshot_cents integer
)
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_existing private.event_guest_entitlements%rowtype;
  v_order_id uuid;
  v_order_item_id uuid;
  v_base_price integer;
  v_package_count integer;
begin
  select * into v_existing
  from private.event_guest_entitlements e
  where e.tenant_id = p_tenant_id and e.event_id = p_event_id;

  if found then
    return query select v_existing.id, v_existing.base_guest_limit,
                        v_existing.bonus_guest_limit, v_existing.base_price_snapshot_cents;
    return;
  end if;

  select count(*)::integer into v_package_count
  from public.orders o
  join public.order_items oi
    on oi.tenant_id = o.tenant_id and oi.order_id = o.id
  where o.tenant_id = p_tenant_id
    and o.client_id = p_client_id
    and o.event_id = p_event_id
    and o.status in ('paid', 'in_production', 'delivered')
    and oi.package_id is not null
    and oi.add_on_id is null
    and oi.quantity = 1;

  if v_package_count <> 1 then
    raise exception using errcode = 'P0001', message = 'guest_entitlement_not_configured';
  end if;

  select o.id, oi.id, oi.unit_price_cents
    into v_order_id, v_order_item_id, v_base_price
  from public.orders o
  join public.order_items oi
    on oi.tenant_id = o.tenant_id and oi.order_id = o.id
  where o.tenant_id = p_tenant_id
    and o.client_id = p_client_id
    and o.event_id = p_event_id
    and o.status in ('paid', 'in_production', 'delivered')
    and oi.package_id is not null
    and oi.add_on_id is null
    and oi.quantity = 1
  limit 1;

  insert into private.event_guest_entitlements (
    tenant_id, client_id, event_id, base_order_id, base_order_item_id,
    base_guest_limit, bonus_guest_limit, base_price_snapshot_cents
  ) values (
    p_tenant_id, p_client_id, p_event_id, v_order_id, v_order_item_id, 100, 20, v_base_price
  )
  on conflict (tenant_id, event_id) do nothing;

  select * into v_existing
  from private.event_guest_entitlements e
  where e.tenant_id = p_tenant_id and e.event_id = p_event_id;

  return query select v_existing.id, v_existing.base_guest_limit,
                      v_existing.bonus_guest_limit, v_existing.base_price_snapshot_cents;
end;
$$;

create or replace function public.portal_get_client_guest_entitlement(
  p_user_id uuid,
  p_event_id uuid
)
returns table(
  base_limit integer,
  bonus_limit integer,
  additional_limit integer,
  total_limit integer,
  registered_guests bigint,
  remaining_guests bigint,
  base_price_cents integer,
  price_30_cents bigint,
  price_50_cents bigint,
  price_100_cents bigint,
  pending_addons integer
)
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_tenant_id uuid;
  v_client_id uuid;
  v_base_limit integer;
  v_bonus_limit integer;
  v_base_price integer;
  v_additional integer;
  v_registered bigint;
  v_pending integer;
begin
  select a.tenant_id, a.client_id into v_tenant_id, v_client_id
  from private.client_event_access a
  join public.events e on e.tenant_id=a.tenant_id and e.client_id=a.client_id and e.id=a.event_id
  join public.tenants t on t.id=a.tenant_id
  where a.user_id=p_user_id and a.event_id=p_event_id
    and a.revoked_at is null and t.status='active' and e.status <> 'cancelled';

  if not found then
    raise exception using errcode = 'P0001', message = 'event_not_available';
  end if;

  perform 1 from public.events e
  where e.tenant_id=v_tenant_id and e.id=p_event_id
  for update;

  select x.base_guest_limit, x.bonus_guest_limit, x.base_price_snapshot_cents
    into v_base_limit, v_bonus_limit, v_base_price
  from private.ensure_event_guest_entitlement(v_tenant_id, v_client_id, p_event_id) x;

  select coalesce(sum(a.block_size),0)::integer into v_additional
  from private.event_guest_addons a
  where a.tenant_id=v_tenant_id and a.event_id=p_event_id and a.status='active';

  select count(*) into v_registered
  from public.guests g
  where g.tenant_id=v_tenant_id and g.event_id=p_event_id;

  select count(*)::integer into v_pending
  from private.event_guest_addons a
  where a.tenant_id=v_tenant_id and a.event_id=p_event_id and a.status='requested';

  return query select
    v_base_limit,
    v_bonus_limit,
    v_additional,
    v_base_limit + v_bonus_limit + v_additional,
    v_registered,
    greatest(v_base_limit + v_bonus_limit + v_additional - v_registered, 0),
    v_base_price,
    case when v_base_price > 0 then round(v_base_price::numeric * 30 / 100)::bigint else null end,
    case when v_base_price > 0 then round(v_base_price::numeric * 50 * 85 / 10000)::bigint else null end,
    case when v_base_price > 0 then round(v_base_price::numeric * 100 * 70 / 10000)::bigint else null end,
    v_pending;
end;
$$;

create or replace function public.portal_request_client_guest_addon(
  p_user_id uuid,
  p_event_id uuid,
  p_block_size integer
)
returns table(addon_id uuid, block_size integer, calculated_price_cents integer, status text)
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_tenant_id uuid;
  v_client_id uuid;
  v_base_limit integer;
  v_bonus_limit integer;
  v_base_price integer;
  v_discount integer;
  v_price integer;
  v_addon_id uuid;
  v_active_additional integer;
  v_registered bigint;
  v_current_limit integer;
begin
  if p_block_size is null or p_block_size < 30 or (p_block_size not in (30, 50, 100) and p_block_size <= 100) then
    raise exception using errcode = '22023', message = 'invalid_guest_addon_size';
  end if;

  select a.tenant_id, a.client_id into v_tenant_id, v_client_id
  from private.client_event_access a
  join public.events e on e.tenant_id=a.tenant_id and e.client_id=a.client_id and e.id=a.event_id
  join public.tenants t on t.id=a.tenant_id
  where a.user_id=p_user_id and a.event_id=p_event_id
    and a.revoked_at is null and t.status='active' and e.status <> 'cancelled';

  if not found then
    raise exception using errcode = 'P0001', message = 'event_not_available';
  end if;

  perform 1 from public.events e
  where e.tenant_id=v_tenant_id and e.id=p_event_id
  for update;

  select x.base_guest_limit, x.bonus_guest_limit, x.base_price_snapshot_cents
    into v_base_limit, v_bonus_limit, v_base_price
  from private.ensure_event_guest_entitlement(v_tenant_id, v_client_id, p_event_id) x;

  if v_base_price <= 0 then
    raise exception using errcode = 'P0001', message = 'guest_addon_price_not_configured';
  end if;

  select coalesce(sum(a.block_size),0)::integer into v_active_additional
  from private.event_guest_addons a
  where a.tenant_id=v_tenant_id and a.event_id=p_event_id and a.status='active';

  v_current_limit := v_base_limit + v_bonus_limit + v_active_additional;

  select count(*) into v_registered
  from public.guests g
  where g.tenant_id=v_tenant_id and g.event_id=p_event_id;

  if v_registered < v_current_limit then
    raise exception using errcode = 'P0001', message = 'guest_limit_not_reached';
  end if;

  v_discount := case p_block_size when 30 then 0 when 50 then 15 else 30 end;
  v_price := round(v_base_price::numeric * p_block_size * (100-v_discount) / 10000)::integer;

  insert into private.event_guest_addons (
    tenant_id, event_id, block_size, discount_percent,
    base_price_snapshot_cents, calculated_price_cents, requested_by
  ) values (
    v_tenant_id, p_event_id, p_block_size, v_discount,
    v_base_price, v_price, p_user_id
  ) returning id into v_addon_id;

  return query select v_addon_id, p_block_size, v_price, 'requested'::text;
end;
$$;

create or replace function public.portal_list_pending_client_guest_addons(
  p_actor_user_id uuid
)
returns table(
  addon_id uuid,
  tenant_id uuid,
  event_id uuid,
  client_name text,
  event_title text,
  block_size integer,
  discount_percent integer,
  calculated_price_cents integer,
  requested_at timestamptz,
  requested_by_email text
)
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
begin
  if p_actor_user_id is null or not exists (
    select 1
    from public.memberships m
    join public.tenants t on t.id=m.tenant_id
    where m.user_id=p_actor_user_id
      and m.role in ('owner','admin','operator')
      and t.status='active'
  ) then
    raise exception using errcode = '42501', message = 'not_authorized';
  end if;

  return query
    select a.id, a.tenant_id, a.event_id,
           c.full_name, e.title, a.block_size, a.discount_percent,
           a.calculated_price_cents, a.created_at, u.email::text
    from private.event_guest_addons a
    join public.events e on e.tenant_id=a.tenant_id and e.id=a.event_id
    join public.clients c on c.tenant_id=e.tenant_id and c.id=e.client_id
    join public.tenants t on t.id=a.tenant_id and t.status='active'
    left join auth.users u on u.id=a.requested_by
    join public.memberships m on m.tenant_id=a.tenant_id
      and m.user_id=p_actor_user_id and m.role in ('owner','admin','operator')
    where a.status='requested'
    order by a.created_at asc;
end;
$$;

create or replace function public.portal_activate_client_guest_addon(
  p_actor_user_id uuid,
  p_tenant_id uuid,
  p_event_id uuid,
  p_addon_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_role public.member_role;
  v_status text;
begin
  select m.role into v_role
  from public.memberships m
  join public.tenants t on t.id=m.tenant_id and t.status='active'
  where m.tenant_id=p_tenant_id and m.user_id=p_actor_user_id
    and m.role in ('owner','admin','operator');

  if not found then
    raise exception using errcode = '42501', message = 'not_authorized';
  end if;

  perform 1 from public.events e
  where e.tenant_id=p_tenant_id and e.id=p_event_id and e.status <> 'cancelled'
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'event_not_available';
  end if;

  select a.status into v_status
  from private.event_guest_addons a
  where a.id=p_addon_id and a.tenant_id=p_tenant_id and a.event_id=p_event_id
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'guest_addon_not_available';
  end if;

  if v_status = 'active' then return true; end if;
  if v_status <> 'requested' then
    raise exception using errcode = 'P0001', message = 'guest_addon_not_pending';
  end if;

  update private.event_guest_addons
  set status='active', confirmed_by=p_actor_user_id, confirmed_at=now()
  where id=p_addon_id;

  insert into public.activity_logs
    (tenant_id, actor_user_id, entity_type, entity_id, action, details)
  values
    (p_tenant_id, p_actor_user_id, 'guest_addon', p_addon_id, 'activated',
     jsonb_build_object('event_id', p_event_id));

  return true;
end;
$$;

create or replace function public.portal_create_client_guest(
  p_user_id uuid,
  p_event_id uuid,
  p_full_name text,
  p_phone text default null,
  p_email text default null
)
returns table(guest_id uuid, full_name text, phone text, email text, rsvp text, created_at timestamptz)
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_tenant_id uuid;
  v_client_id uuid;
  v_name text := btrim(coalesce(p_full_name, ''));
  v_phone text := nullif(btrim(coalesce(p_phone, '')), '');
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
  v_guest_id uuid;
  v_base_limit integer;
  v_bonus_limit integer;
  v_base_price integer;
  v_additional integer;
  v_registered bigint;
  v_limit integer;
begin
  if p_user_id is null or p_event_id is null or v_name = '' or length(v_name) > 160
     or (v_phone is not null and length(v_phone) > 40)
     or (v_email is not null and (length(v_email) > 254 or position('@' in v_email) < 2)) then
    raise exception using errcode = '22023', message = 'invalid_guest_data';
  end if;

  select a.tenant_id, a.client_id into v_tenant_id, v_client_id
  from private.client_event_access a
  join public.events e
    on e.tenant_id=a.tenant_id and e.client_id=a.client_id and e.id=a.event_id
  join public.tenants t on t.id=a.tenant_id
  where a.user_id=p_user_id and a.event_id=p_event_id
    and a.revoked_at is null and t.status='active' and e.status <> 'cancelled'
  for update of a;

  if not found then
    raise exception using errcode = 'P0001', message = 'event_not_available';
  end if;

  perform 1 from public.events e
  where e.tenant_id=v_tenant_id and e.id=p_event_id and e.status <> 'cancelled'
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'event_not_available';
  end if;

  select x.base_guest_limit, x.bonus_guest_limit, x.base_price_snapshot_cents
    into v_base_limit, v_bonus_limit, v_base_price
  from private.ensure_event_guest_entitlement(v_tenant_id, v_client_id, p_event_id) x;

  select coalesce(sum(a.block_size),0)::integer into v_additional
  from private.event_guest_addons a
  where a.tenant_id=v_tenant_id and a.event_id=p_event_id and a.status='active';

  v_limit := v_base_limit + v_bonus_limit + v_additional;

  select count(*) into v_registered
  from public.guests g
  where g.tenant_id=v_tenant_id and g.event_id=p_event_id;

  if v_registered >= v_limit then
    raise exception using errcode = 'P0001', message = 'guest_limit_reached';
  end if;

  insert into public.guests (tenant_id,event_id,full_name,phone,email)
  values (v_tenant_id,p_event_id,v_name,v_phone,v_email)
  returning id into v_guest_id;

  insert into public.activity_logs (tenant_id, actor_user_id, entity_type, entity_id, action, details)
  values (v_tenant_id, p_user_id, 'guest', v_guest_id, 'created',
          jsonb_build_object('event_id', p_event_id));

  return query
    select g.id,g.full_name,g.phone,g.email,g.rsvp::text,g.created_at
    from public.guests g where g.tenant_id=v_tenant_id and g.id=v_guest_id;
end;
$$;

revoke all on function private.ensure_event_guest_entitlement(uuid,uuid,uuid)
  from public, anon, authenticated, service_role;
revoke all on function public.portal_get_client_guest_entitlement(uuid,uuid)
  from public, anon, authenticated;
revoke all on function public.portal_request_client_guest_addon(uuid,uuid,integer)
  from public, anon, authenticated;
revoke all on function public.portal_list_pending_client_guest_addons(uuid)
  from public, anon, authenticated;
revoke all on function public.portal_activate_client_guest_addon(uuid,uuid,uuid,uuid)
  from public, anon, authenticated;
revoke all on function public.portal_create_client_guest(uuid,uuid,text,text,text)
  from public, anon, authenticated;

grant execute on function public.portal_get_client_guest_entitlement(uuid,uuid) to service_role;
grant execute on function public.portal_request_client_guest_addon(uuid,uuid,integer) to service_role;
grant execute on function public.portal_list_pending_client_guest_addons(uuid) to service_role;
grant execute on function public.portal_activate_client_guest_addon(uuid,uuid,uuid,uuid) to service_role;
grant execute on function public.portal_create_client_guest(uuid,uuid,text,text,text) to service_role;

comment on table private.event_guest_entitlements is
  'Immutable snapshot of the paid base package with 100 contracted guests and 20 CELEBRAH bonus guests (120 initial total) for an event.';
comment on table private.event_guest_addons is
  'Audited guest add-on requests and confirmations; only active blocks increase event capacity.';
comment on function public.portal_create_client_guest(uuid,uuid,text,text,text) is
  'Backend-only guest create; serializes on event row and enforces the active 120-plus-addons allowance.';
