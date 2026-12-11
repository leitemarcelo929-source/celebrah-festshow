-- CELEBRAH FESTSHOW — leitura mínima e isolada dos eventos do contratante.
-- Todas as consultas passam por função backend-only; nenhum acesso direto às tabelas é concedido.

create or replace function public.portal_list_client_events(
  p_user_id uuid,
  p_event_id uuid default null
)
returns table(
  event_id uuid,
  title text,
  event_type text,
  theme text,
  starts_at timestamptz,
  ends_at timestamptz,
  venue_name text,
  venue_address text,
  venue_maps_url text,
  status text,
  client_name text,
  total_guests bigint,
  confirmed_guests bigint,
  declined_guests bigint,
  maybe_guests bigint,
  pending_guests bigint
)
language sql
security definer
set search_path = pg_catalog, public, private
as $$
  select
    e.id,
    e.title,
    e.event_type,
    e.theme,
    e.starts_at,
    e.ends_at,
    e.venue_name,
    e.venue_address,
    e.venue_maps_url,
    e.status::text,
    c.full_name,
    coalesce(stats.total_guests, 0),
    coalesce(stats.confirmed_guests, 0),
    coalesce(stats.declined_guests, 0),
    coalesce(stats.maybe_guests, 0),
    coalesce(stats.pending_guests, 0)
  from private.client_event_access a
  join public.events e
    on e.tenant_id = a.tenant_id and e.client_id = a.client_id and e.id = a.event_id
  join public.clients c
    on c.tenant_id = a.tenant_id and c.id = a.client_id
  join public.tenants t on t.id = a.tenant_id
  left join lateral (
    select
      count(*)::bigint as total_guests,
      count(*) filter (where g.rsvp = 'confirmed')::bigint as confirmed_guests,
      count(*) filter (where g.rsvp = 'declined')::bigint as declined_guests,
      count(*) filter (where g.rsvp = 'maybe')::bigint as maybe_guests,
      count(*) filter (where g.rsvp = 'pending')::bigint as pending_guests
    from public.guests g
    where g.tenant_id = e.tenant_id and g.event_id = e.id
  ) stats on true
  where a.user_id = p_user_id
    and a.revoked_at is null
    and t.status = 'active'
    and e.status <> 'cancelled'
    and (p_event_id is null or e.id = p_event_id)
  order by e.starts_at nulls last, e.id;
$$;

revoke all on function public.portal_list_client_events(uuid,uuid)
  from public, anon, authenticated;
grant execute on function public.portal_list_client_events(uuid,uuid) to service_role;

comment on function public.portal_list_client_events(uuid,uuid) is
  'Backend-only: returns an explicit allowlist of event fields and RSVP totals for the authenticated contractor active event associations.';
