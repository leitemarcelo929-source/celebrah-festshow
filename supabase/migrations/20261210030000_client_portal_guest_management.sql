-- CELEBRAH FESTSHOW — CRUD seguro de convidados no escopo de evento contratado.
-- Contratantes operam somente por Edge Function; sem grants diretos nas tabelas public.

create or replace function public.portal_list_client_guests(
  p_user_id uuid,
  p_event_id uuid
)
returns table(
  guest_id uuid,
  full_name text,
  phone text,
  email text,
  rsvp text,
  responded_at timestamptz,
  created_at timestamptz,
  updated_at timestamptz
)
language sql
security definer
set search_path = pg_catalog, public, private
as $$
  select g.id, g.full_name, g.phone, g.email, g.rsvp::text,
         g.responded_at, g.created_at, g.updated_at
  from private.client_event_access a
  join public.events e
    on e.tenant_id = a.tenant_id and e.client_id = a.client_id and e.id = a.event_id
  join public.tenants t on t.id = a.tenant_id
  join public.guests g
    on g.tenant_id = a.tenant_id and g.event_id = a.event_id
  where a.user_id = p_user_id
    and a.event_id = p_event_id
    and a.revoked_at is null
    and t.status = 'active'
    and e.status <> 'cancelled'
  order by lower(g.full_name), g.id;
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
  v_name text := btrim(coalesce(p_full_name, ''));
  v_phone text := nullif(btrim(coalesce(p_phone, '')), '');
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
  v_guest_id uuid;
begin
  if p_user_id is null or p_event_id is null or v_name = '' or length(v_name) > 160
     or (v_phone is not null and length(v_phone) > 40)
     or (v_email is not null and (length(v_email) > 254 or position('@' in v_email) < 2)) then
    raise exception using errcode = '22023', message = 'invalid_guest_data';
  end if;

  select a.tenant_id into v_tenant_id
  from private.client_event_access a
  join public.events e on e.tenant_id=a.tenant_id and e.client_id=a.client_id and e.id=a.event_id
  join public.tenants t on t.id=a.tenant_id
  where a.user_id=p_user_id and a.event_id=p_event_id
    and a.revoked_at is null and t.status='active' and e.status <> 'cancelled'
  for update of a;

  if not found then
    raise exception using errcode = 'P0001', message = 'event_not_available';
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

create or replace function public.portal_update_client_guest(
  p_user_id uuid,
  p_event_id uuid,
  p_guest_id uuid,
  p_full_name text,
  p_phone text default null,
  p_email text default null
)
returns table(guest_id uuid, full_name text, phone text, email text, rsvp text, updated_at timestamptz)
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_tenant_id uuid;
  v_name text := btrim(coalesce(p_full_name, ''));
  v_phone text := nullif(btrim(coalesce(p_phone, '')), '');
  v_email text := nullif(lower(btrim(coalesce(p_email, ''))), '');
  v_guest_id uuid;
begin
  if p_user_id is null or p_event_id is null or p_guest_id is null or v_name = '' or length(v_name) > 160
     or (v_phone is not null and length(v_phone) > 40)
     or (v_email is not null and (length(v_email) > 254 or position('@' in v_email) < 2)) then
    raise exception using errcode = '22023', message = 'invalid_guest_data';
  end if;

  select a.tenant_id into v_tenant_id
  from private.client_event_access a
  join public.events e on e.tenant_id=a.tenant_id and e.client_id=a.client_id and e.id=a.event_id
  join public.tenants t on t.id=a.tenant_id
  where a.user_id=p_user_id and a.event_id=p_event_id
    and a.revoked_at is null and t.status='active' and e.status <> 'cancelled'
  for update of a;

  if not found then
    raise exception using errcode = 'P0001', message = 'event_not_available';
  end if;

  update public.guests g
    set full_name=v_name, phone=v_phone, email=v_email
  where g.id=p_guest_id and g.tenant_id=v_tenant_id and g.event_id=p_event_id
  returning g.id into v_guest_id;

  if not found then
    raise exception using errcode = 'P0001', message = 'guest_not_available';
  end if;

  insert into public.activity_logs (tenant_id, actor_user_id, entity_type, entity_id, action, details)
  values (v_tenant_id, p_user_id, 'guest', v_guest_id, 'updated',
          jsonb_build_object('event_id', p_event_id));

  return query
    select g.id,g.full_name,g.phone,g.email,g.rsvp::text,g.updated_at
    from public.guests g where g.tenant_id=v_tenant_id and g.id=v_guest_id;
end;
$$;

create or replace function public.portal_delete_client_guest(
  p_user_id uuid,
  p_event_id uuid,
  p_guest_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_tenant_id uuid;
begin
  if p_user_id is null or p_event_id is null or p_guest_id is null then
    raise exception using errcode = '22023', message = 'invalid_guest_request';
  end if;

  select a.tenant_id into v_tenant_id
  from private.client_event_access a
  join public.events e on e.tenant_id=a.tenant_id and e.client_id=a.client_id and e.id=a.event_id
  join public.tenants t on t.id=a.tenant_id
  where a.user_id=p_user_id and a.event_id=p_event_id
    and a.revoked_at is null and t.status='active' and e.status <> 'cancelled'
  for update of a;

  if not found then
    raise exception using errcode = 'P0001', message = 'event_not_available';
  end if;

  delete from public.guests g
  where g.id=p_guest_id and g.tenant_id=v_tenant_id and g.event_id=p_event_id;

  if not found then
    raise exception using errcode = 'P0001', message = 'guest_not_available';
  end if;

  insert into public.activity_logs (tenant_id, actor_user_id, entity_type, entity_id, action, details)
  values (v_tenant_id, p_user_id, 'guest', p_guest_id, 'deleted',
          jsonb_build_object('event_id', p_event_id));
  return true;
end;
$$;

revoke all on function public.portal_list_client_guests(uuid,uuid)
  from public, anon, authenticated;
revoke all on function public.portal_create_client_guest(uuid,uuid,text,text,text)
  from public, anon, authenticated;
revoke all on function public.portal_update_client_guest(uuid,uuid,uuid,text,text,text)
  from public, anon, authenticated;
revoke all on function public.portal_delete_client_guest(uuid,uuid,uuid)
  from public, anon, authenticated;

grant execute on function public.portal_list_client_guests(uuid,uuid) to service_role;
grant execute on function public.portal_create_client_guest(uuid,uuid,text,text,text) to service_role;
grant execute on function public.portal_update_client_guest(uuid,uuid,uuid,text,text,text) to service_role;
grant execute on function public.portal_delete_client_guest(uuid,uuid,uuid) to service_role;

comment on function public.portal_list_client_guests(uuid,uuid) is
  'Backend-only: lists guest contact fields and RSVP state for the contractor active event access.';
comment on function public.portal_create_client_guest(uuid,uuid,text,text,text) is
  'Backend-only: creates a pending guest in the contractor active event; does not accept RSVP or internal fields.';
comment on function public.portal_update_client_guest(uuid,uuid,uuid,text,text,text) is
  'Backend-only: updates only guest name, phone and email; RSVP remains controlled by the invitee.';
comment on function public.portal_delete_client_guest(uuid,uuid,uuid) is
  'Backend-only: deletes a guest only from the contractor active event.';
