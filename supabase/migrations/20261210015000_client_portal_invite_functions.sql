-- CELEBRAH FESTSHOW — funções transacionais para convites de acesso do contratante.
-- Aplicação somente em Supabase local/CI. As Edge Functions chamam estas rotinas
-- com service_role após validar o JWT do usuário no servidor.

-- Permite reativar uma associação já revogada sem duplicar o acesso ao mesmo evento.
create index if not exists client_portal_invites_creator_created_idx
  on private.client_portal_invites (created_by, created_at desc);

alter table private.client_event_access
  drop constraint if exists client_event_access_tenant_id_event_id_user_id_key;
create unique index if not exists client_event_access_one_active_user_event_uidx
  on private.client_event_access (tenant_id, event_id, user_id)
  where revoked_at is null;

create or replace function public.portal_create_client_invite(
  p_actor_user_id uuid,
  p_tenant_id uuid,
  p_client_id uuid,
  p_event_id uuid,
  p_email text,
  p_raw_token text,
  p_expires_in interval default interval '7 days'
)
returns table(invite_id uuid, raw_token text, expires_at timestamptz)
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_email text := lower(btrim(coalesce(p_email, '')));
  v_client_email text;
  v_invite_id uuid;
  v_expires_at timestamptz;
begin
  if p_actor_user_id is null or p_tenant_id is null or p_client_id is null or p_event_id is null
     or v_email = '' or position('@' in v_email) < 2
     or p_raw_token is null or length(p_raw_token) <> 64
     or p_raw_token !~ '^[0-9a-f]{64}$' then
    raise exception using errcode = '22023', message = 'invalid_invite_request';
  end if;
  if p_expires_in is null or p_expires_in < interval '1 hour' or p_expires_in > interval '30 days' then
    raise exception using errcode = '22023', message = 'invalid_invite_expiry';
  end if;

  if not exists (
    select 1
    from public.memberships m
    join public.tenants t on t.id = m.tenant_id
    where m.tenant_id = p_tenant_id
      and m.user_id = p_actor_user_id
      and m.role in ('owner', 'admin', 'operator')
      and t.status = 'active'
  ) then
    raise exception using errcode = '42501', message = 'not_authorized';
  end if;

  -- Proteção de abuso por identidade de equipe; teto operacional não é limite comercial.
  perform pg_advisory_xact_lock(hashtextextended('client-portal-invite-rate:' || p_actor_user_id::text, 0));
  if (select count(*) from private.client_portal_invites i
      where i.created_by = p_actor_user_id
        and i.created_at > now() - interval '1 hour') >= 30 then
    raise exception using errcode = 'P0001', message = 'invite_rate_limited';
  end if;

  select lower(btrim(c.email))
    into v_client_email
  from public.events e
  join public.clients c
    on c.tenant_id = e.tenant_id and c.id = e.client_id
  where e.tenant_id = p_tenant_id
    and e.client_id = p_client_id
    and e.id = p_event_id
    and e.status <> 'cancelled'
  for update of e;

  if not found or v_client_email is null or v_client_email <> v_email then
    raise exception using errcode = 'P0001', message = 'client_event_email_mismatch';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    p_tenant_id::text || ':' || p_event_id::text || ':' || v_email, 0
  ));

  -- Um novo link invalida todos os links pendentes anteriores do mesmo evento/e-mail.
  update private.client_portal_invites i
    set revoked_at = now()
  where i.tenant_id = p_tenant_id
    and i.event_id = p_event_id
    and i.email_normalized = v_email
    and i.used_at is null
    and i.revoked_at is null;

  v_expires_at := now() + p_expires_in;

  insert into private.client_portal_invites
    (tenant_id, client_id, event_id, email_normalized, token_hash, expires_at, created_by)
  values
    (p_tenant_id, p_client_id, p_event_id, v_email,
     encode(sha256(convert_to(p_raw_token, 'UTF8')), 'hex'),
     v_expires_at, p_actor_user_id)
  returning id into v_invite_id;

  insert into public.activity_logs (tenant_id, actor_user_id, entity_type, entity_id, action, details)
  values (p_tenant_id, p_actor_user_id, 'client_portal_invite', v_invite_id, 'created',
          jsonb_build_object('event_id', p_event_id));

  return query select v_invite_id, p_raw_token, v_expires_at;
end;
$$;

create or replace function public.portal_accept_client_invite(
  p_user_id uuid,
  p_raw_token text
)
returns table(access_id uuid, tenant_id uuid, client_id uuid, event_id uuid, already_accepted boolean)
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_user_email text;
  v_invite private.client_portal_invites%rowtype;
  v_access_id uuid;
begin
  if p_user_id is null or p_raw_token is null
     or length(p_raw_token) <> 64
     or p_raw_token !~ '^[0-9a-f]{64}$' then
    raise exception using errcode = '22023', message = 'invalid_or_unavailable_invite';
  end if;

  select lower(btrim(u.email))
    into v_user_email
  from auth.users u
  where u.id = p_user_id
    and u.email_confirmed_at is not null;

  if v_user_email is null then
    raise exception using errcode = '42501', message = 'verified_email_required';
  end if;

  select i.* into v_invite
  from private.client_portal_invites i
  join public.events e
    on e.tenant_id = i.tenant_id and e.client_id = i.client_id and e.id = i.event_id
  join public.tenants t on t.id = i.tenant_id
  where i.token_hash = encode(sha256(convert_to(p_raw_token, 'UTF8')), 'hex')
    and e.status <> 'cancelled'
    and t.status = 'active'
  for update of i;

  if not found or v_invite.email_normalized <> v_user_email then
    raise exception using errcode = 'P0001', message = 'invalid_or_unavailable_invite';
  end if;

  -- Retry seguro: a mesma pessoa pode repetir a chamada após uma falha de rede.
  if v_invite.used_at is not null then
    select a.id into v_access_id
    from private.client_event_access a
    where a.invite_id = v_invite.id
      and a.user_id = p_user_id
      and a.revoked_at is null;
    if v_access_id is not null then
      return query select v_access_id, v_invite.tenant_id, v_invite.client_id,
                          v_invite.event_id, true;
      return;
    end if;
    raise exception using errcode = 'P0001', message = 'invalid_or_unavailable_invite';
  end if;

  if v_invite.revoked_at is not null or v_invite.expires_at <= now() then
    raise exception using errcode = 'P0001', message = 'invalid_or_unavailable_invite';
  end if;

  -- Se já existe acesso ativo (reenvio de link), transfere a associação
  -- para o convite novo sem criar uma segunda linha.
  update private.client_event_access a
    set invite_id = v_invite.id,
        granted_at = now()
  where a.tenant_id = v_invite.tenant_id
    and a.event_id = v_invite.event_id
    and a.user_id = p_user_id
    and a.revoked_at is null
  returning a.id into v_access_id;

  -- Se o acesso anterior foi revogado, reativa a mesma linha.
  if v_access_id is null then
    update private.client_event_access a
      set invite_id = v_invite.id,
          granted_at = now(),
          revoked_at = null
    where a.tenant_id = v_invite.tenant_id
      and a.event_id = v_invite.event_id
      and a.user_id = p_user_id
      and a.revoked_at is not null
    returning a.id into v_access_id;
  end if;

  if v_access_id is null then
    insert into private.client_event_access
      (tenant_id, client_id, event_id, user_id, invite_id)
    values
      (v_invite.tenant_id, v_invite.client_id, v_invite.event_id, p_user_id, v_invite.id)
    returning id into v_access_id;
  end if;

  update private.client_portal_invites
    set used_at = now()
  where id = v_invite.id;

  insert into public.activity_logs (tenant_id, actor_user_id, entity_type, entity_id, action, details)
  values (v_invite.tenant_id, p_user_id, 'client_portal_access', v_access_id, 'accepted',
          jsonb_build_object('event_id', v_invite.event_id, 'invite_id', v_invite.id));

  return query select v_access_id, v_invite.tenant_id, v_invite.client_id,
                      v_invite.event_id, false;
end;
$$;

create or replace function public.portal_revoke_client_access(
  p_actor_user_id uuid,
  p_tenant_id uuid,
  p_event_id uuid,
  p_invite_id uuid
)
returns table(invite_revoked boolean, access_revoked boolean)
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_invite private.client_portal_invites%rowtype;
  v_access_changed boolean := false;
  v_invite_changed boolean := false;
begin
  if p_actor_user_id is null or p_tenant_id is null or p_event_id is null or p_invite_id is null then
    raise exception using errcode = '22023', message = 'invalid_revoke_request';
  end if;

  if not exists (
    select 1 from public.memberships m
    join public.tenants t on t.id = m.tenant_id
    where m.tenant_id = p_tenant_id
      and m.user_id = p_actor_user_id
      and m.role in ('owner', 'admin', 'operator')
      and t.status = 'active'
  ) then
    raise exception using errcode = '42501', message = 'not_authorized';
  end if;

  select i.* into v_invite
  from private.client_portal_invites i
  where i.id = p_invite_id
    and i.tenant_id = p_tenant_id
    and i.event_id = p_event_id
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'invite_not_found';
  end if;

  if v_invite.used_at is null and v_invite.revoked_at is null then
    update private.client_portal_invites set revoked_at = now() where id = v_invite.id;
    v_invite_changed := true;
  end if;

  update private.client_event_access a
    set revoked_at = now()
  where a.invite_id = v_invite.id
    and a.revoked_at is null;
  v_access_changed := found;

  if v_invite_changed or v_access_changed then
    insert into public.activity_logs (tenant_id, actor_user_id, entity_type, entity_id, action, details)
    values (p_tenant_id, p_actor_user_id, 'client_portal_access', v_invite.id, 'revoked',
            jsonb_build_object('event_id', p_event_id, 'invite_id', p_invite_id));
  end if;

  return query select v_invite_changed, v_access_changed;
end;
$$;

revoke all on function public.portal_create_client_invite(uuid,uuid,uuid,uuid,text,text,interval)
  from public, anon, authenticated;
revoke all on function public.portal_accept_client_invite(uuid,text)
  from public, anon, authenticated;
revoke all on function public.portal_revoke_client_access(uuid,uuid,uuid,uuid)
  from public, anon, authenticated;

grant execute on function public.portal_create_client_invite(uuid,uuid,uuid,uuid,text,text,interval) to service_role;
grant execute on function public.portal_accept_client_invite(uuid,text) to service_role;
grant execute on function public.portal_revoke_client_access(uuid,uuid,uuid,uuid) to service_role;

comment on function public.portal_create_client_invite(uuid,uuid,uuid,uuid,text,text,interval) is
  'Backend-only: creates a one-time hashed access invite after checking staff membership and client/event/email binding.';
comment on function public.portal_accept_client_invite(uuid,text) is
  'Backend-only: consumes a one-time invite for the verified Auth email and grants access to exactly one event.';
comment on function public.portal_revoke_client_access(uuid,uuid,uuid,uuid) is
  'Backend-only: revokes a pending invite and/or its event-specific access.';
 then
    raise exception using errcode = '22023', message = 'invalid_invite_request';
  end if;
  if p_expires_in < interval '1 hour' or p_expires_in > interval '30 days' then
    raise exception using errcode = '22023', message = 'invalid_invite_expiry';
  end if;

  if not exists (
    select 1
    from public.memberships m
    where m.tenant_id = p_tenant_id
      and m.user_id = p_actor_user_id
      and m.role in ('owner', 'admin', 'operator')
  ) then
    raise exception using errcode = '42501', message = 'not_authorized';
  end if;

  select lower(btrim(c.email))
    into v_client_email
  from public.events e
  join public.clients c
    on c.tenant_id = e.tenant_id and c.id = e.client_id
  where e.tenant_id = p_tenant_id
    and e.client_id = p_client_id
    and e.id = p_event_id
  for update of e;

  if not found or v_client_email is null or v_client_email <> v_email then
    raise exception using errcode = 'P0001', message = 'client_event_email_mismatch';
  end if;

  perform pg_advisory_xact_lock(hashtextextended(
    p_tenant_id::text || ':' || p_event_id::text || ':' || v_email, 0
  ));

  -- Um novo link invalida todos os links pendentes anteriores do mesmo evento/e-mail.
  update private.client_portal_invites i
    set revoked_at = now()
  where i.tenant_id = p_tenant_id
    and i.event_id = p_event_id
    and i.email_normalized = v_email
    and i.used_at is null
    and i.revoked_at is null;

  v_token := replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', '');
  v_expires_at := now() + p_expires_in;

  insert into private.client_portal_invites
    (tenant_id, client_id, event_id, email_normalized, token_hash, expires_at, created_by)
  values
    (p_tenant_id, p_client_id, p_event_id, v_email,
     encode(sha256(convert_to(v_token, 'UTF8')), 'hex'),
     v_expires_at, p_actor_user_id)
  returning id into v_invite_id;

  return query select v_invite_id, v_token, v_expires_at;
end;
$$;

create or replace function public.portal_accept_client_invite(
  p_user_id uuid,
  p_raw_token text
)
returns table(access_id uuid, tenant_id uuid, client_id uuid, event_id uuid, already_accepted boolean)
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_user_email text;
  v_invite private.client_portal_invites%rowtype;
  v_access_id uuid;
begin
  if p_user_id is null or p_raw_token is null
     or length(p_raw_token) <> 64
     or p_raw_token !~ '^[0-9a-f]{64}$' then
    raise exception using errcode = '22023', message = 'invalid_or_unavailable_invite';
  end if;

  select lower(btrim(u.email))
    into v_user_email
  from auth.users u
  where u.id = p_user_id
    and u.email_confirmed_at is not null;

  if v_user_email is null then
    raise exception using errcode = '42501', message = 'verified_email_required';
  end if;

  select i.* into v_invite
  from private.client_portal_invites i
  where i.token_hash = encode(sha256(convert_to(p_raw_token, 'UTF8')), 'hex')
  for update;

  if not found or v_invite.email_normalized <> v_user_email then
    raise exception using errcode = 'P0001', message = 'invalid_or_unavailable_invite';
  end if;

  -- Retry seguro: a mesma pessoa pode repetir a chamada após uma falha de rede.
  if v_invite.used_at is not null then
    select a.id into v_access_id
    from private.client_event_access a
    where a.invite_id = v_invite.id
      and a.user_id = p_user_id
      and a.revoked_at is null;
    if v_access_id is not null then
      return query select v_access_id, v_invite.tenant_id, v_invite.client_id,
                          v_invite.event_id, true;
      return;
    end if;
    raise exception using errcode = 'P0001', message = 'invalid_or_unavailable_invite';
  end if;

  if v_invite.revoked_at is not null or v_invite.expires_at <= now() then
    raise exception using errcode = 'P0001', message = 'invalid_or_unavailable_invite';
  end if;

  -- Se já existe acesso ativo (reenvio de link), transfere a associação
  -- para o convite novo sem criar uma segunda linha.
  update private.client_event_access a
    set invite_id = v_invite.id,
        granted_at = now()
  where a.tenant_id = v_invite.tenant_id
    and a.event_id = v_invite.event_id
    and a.user_id = p_user_id
    and a.revoked_at is null
  returning a.id into v_access_id;

  -- Se o acesso anterior foi revogado, reativa a mesma linha.
  if v_access_id is null then
    update private.client_event_access a
      set invite_id = v_invite.id,
          granted_at = now(),
          revoked_at = null
    where a.tenant_id = v_invite.tenant_id
      and a.event_id = v_invite.event_id
      and a.user_id = p_user_id
      and a.revoked_at is not null
    returning a.id into v_access_id;
  end if;

  if v_access_id is null then
    insert into private.client_event_access
      (tenant_id, client_id, event_id, user_id, invite_id)
    values
      (v_invite.tenant_id, v_invite.client_id, v_invite.event_id, p_user_id, v_invite.id)
    returning id into v_access_id;
  end if;

  update private.client_portal_invites
    set used_at = now()
  where id = v_invite.id;

  return query select v_access_id, v_invite.tenant_id, v_invite.client_id,
                      v_invite.event_id, false;
end;
$$;

create or replace function public.portal_revoke_client_access(
  p_actor_user_id uuid,
  p_tenant_id uuid,
  p_event_id uuid,
  p_invite_id uuid
)
returns table(invite_revoked boolean, access_revoked boolean)
language plpgsql
security definer
set search_path = pg_catalog, public, private
as $$
declare
  v_invite private.client_portal_invites%rowtype;
  v_access_changed boolean := false;
  v_invite_changed boolean := false;
begin
  if p_actor_user_id is null or p_tenant_id is null or p_event_id is null or p_invite_id is null then
    raise exception using errcode = '22023', message = 'invalid_revoke_request';
  end if;

  if not exists (
    select 1 from public.memberships m
    join public.tenants t on t.id = m.tenant_id
    where m.tenant_id = p_tenant_id
      and m.user_id = p_actor_user_id
      and m.role in ('owner', 'admin', 'operator')
      and t.status = 'active'
  ) then
    raise exception using errcode = '42501', message = 'not_authorized';
  end if;

  select i.* into v_invite
  from private.client_portal_invites i
  where i.id = p_invite_id
    and i.tenant_id = p_tenant_id
    and i.event_id = p_event_id
  for update;

  if not found then
    raise exception using errcode = 'P0001', message = 'invite_not_found';
  end if;

  if v_invite.used_at is null and v_invite.revoked_at is null then
    update private.client_portal_invites set revoked_at = now() where id = v_invite.id;
    v_invite_changed := true;
  end if;

  update private.client_event_access a
    set revoked_at = now()
  where a.invite_id = v_invite.id
    and a.revoked_at is null;
  v_access_changed := found;

  return query select v_invite_changed, v_access_changed;
end;
$$;

revoke all on function public.portal_create_client_invite(uuid,uuid,uuid,uuid,text,text,interval)
  from public, anon, authenticated;
revoke all on function public.portal_accept_client_invite(uuid,text)
  from public, anon, authenticated;
revoke all on function public.portal_revoke_client_access(uuid,uuid,uuid,uuid)
  from public, anon, authenticated;

grant execute on function public.portal_create_client_invite(uuid,uuid,uuid,uuid,text,text,interval) to service_role;
grant execute on function public.portal_accept_client_invite(uuid,text) to service_role;
grant execute on function public.portal_revoke_client_access(uuid,uuid,uuid,uuid) to service_role;

comment on function public.portal_create_client_invite(uuid,uuid,uuid,uuid,text,text,interval) is
  'Backend-only: creates a one-time hashed access invite after checking staff membership and client/event/email binding.';
comment on function public.portal_accept_client_invite(uuid,text) is
  'Backend-only: consumes a one-time invite for the verified Auth email and grants access to exactly one event.';
comment on function public.portal_revoke_client_access(uuid,uuid,uuid,uuid) is
  'Backend-only: revokes a pending invite and/or its event-specific access.';
