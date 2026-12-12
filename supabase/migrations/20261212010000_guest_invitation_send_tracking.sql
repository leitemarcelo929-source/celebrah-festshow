-- Controle auditável de envio manual do convite pelo portal do contratante.
-- Não envia WhatsApp: registra somente a confirmação manual de que o link foi enviado.

alter table public.guests
  add column invitation_sent_at timestamptz,
  add column invitation_sent_by uuid references auth.users(id) on delete set null;

drop function public.portal_list_client_guests(uuid, uuid);
create function public.portal_list_client_guests(p_user_id uuid, p_event_id uuid)
returns table(
  guest_id uuid, full_name text, phone text, email text, rsvp text,
  responded_at timestamptz, created_at timestamptz, updated_at timestamptz,
  invitation_sent_at timestamptz
)
language sql
security definer
set search_path = pg_catalog, public, private
as $$
  select g.id, g.full_name, g.phone, g.email, g.rsvp::text,
         g.responded_at, g.created_at, g.updated_at, g.invitation_sent_at
  from private.client_event_access a
  join public.events e on e.tenant_id=a.tenant_id and e.client_id=a.client_id and e.id=a.event_id
  join public.tenants t on t.id=a.tenant_id
  join public.guests g on g.tenant_id=a.tenant_id and g.event_id=a.event_id
  where a.user_id=p_user_id and a.event_id=p_event_id
    and a.revoked_at is null and t.status='active' and e.status <> 'cancelled'
  order by lower(g.full_name), g.id;
$$;

create or replace function public.portal_mark_client_guest_invitation_sent(
  p_user_id uuid, p_event_id uuid, p_guest_id uuid
)
returns timestamptz
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_tenant_id uuid;
  v_sent_at timestamptz;
begin
  if p_user_id is null or p_event_id is null or p_guest_id is null then
    raise exception using errcode='22023', message='invalid_guest_request';
  end if;

  select a.tenant_id into v_tenant_id
  from private.client_event_access a
  join public.events e on e.tenant_id=a.tenant_id and e.client_id=a.client_id and e.id=a.event_id
  join public.tenants t on t.id=a.tenant_id
  where a.user_id=p_user_id and a.event_id=p_event_id
    and a.revoked_at is null and t.status='active' and e.status <> 'cancelled'
  for update of a;

  if not found then
    raise exception using errcode='P0001', message='event_not_available';
  end if;

  update public.guests g
    set invitation_sent_at=now(), invitation_sent_by=p_user_id
  where g.id=p_guest_id and g.tenant_id=v_tenant_id and g.event_id=p_event_id
  returning g.invitation_sent_at into v_sent_at;

  if not found then
    raise exception using errcode='P0001', message='guest_not_available';
  end if;

  insert into public.activity_logs(tenant_id,actor_user_id,entity_type,entity_id,action,details)
  values(v_tenant_id,p_user_id,'guest',p_guest_id,'invitation_marked_sent',
         jsonb_build_object('event_id',p_event_id,'sent_at',v_sent_at));

  return v_sent_at;
end;
$$;

revoke all on function public.portal_list_client_guests(uuid,uuid) from public, anon, authenticated;
revoke all on function public.portal_mark_client_guest_invitation_sent(uuid,uuid,uuid) from public, anon, authenticated;
grant execute on function public.portal_list_client_guests(uuid,uuid) to service_role;
grant execute on function public.portal_mark_client_guest_invitation_sent(uuid,uuid,uuid) to service_role;

comment on column public.guests.invitation_sent_at is
  'Timestamp when the contractor manually confirmed sending the invitation link; not provider delivery confirmation.';
