-- CELEBRAH FESTSHOW — provisionamento atômico de empresa e primeiro owner.
-- Função pública somente no sentido de localização do RPC; EXECUTE restrito a service_role.
-- A Edge Function valida o JWT do usuário antes de chamar este RPC com credencial server-side.

create or replace function public.provision_tenant_secure(
  p_user_id uuid,
  p_name text,
  p_slug text
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
  v_slug text;
  v_tenant_id uuid;
  v_membership_id uuid;
begin
  v_name := pg_catalog.btrim(p_name);
  v_slug := pg_catalog.lower(pg_catalog.btrim(p_slug));

  if p_user_id is null
     or v_name is null
     or pg_catalog.char_length(v_name) < 2
     or pg_catalog.char_length(v_name) > 120
     or v_slug is null
     or pg_catalog.char_length(v_slug) < 3
     or pg_catalog.char_length(v_slug) > 48
     or v_slug !~ '^[a-z0-9]+(-[a-z0-9]+)*$' then
    raise exception 'Dados de empresa inválidos.' using errcode = '22023';
  end if;

  if not exists (select 1 from auth.users u where u.id = p_user_id) then
    raise exception 'Solicitante inválido.' using errcode = '28000';
  end if;

  -- Serializa tentativas concorrentes para o mesmo slug antes da inserção.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(v_slug, 0));

  insert into public.tenants (name, slug)
  values (v_name, v_slug)
  returning id into v_tenant_id;

  insert into public.memberships (tenant_id, user_id, role)
  values (v_tenant_id, p_user_id, 'owner')
  returning id into v_membership_id;

  insert into public.activity_logs (
    tenant_id, actor_user_id, entity_type, entity_id, action, details
  ) values (
    v_tenant_id, p_user_id, 'tenant', v_tenant_id, 'tenant.provisioned',
    pg_catalog.jsonb_build_object('initial_role', 'owner')
  );

  return pg_catalog.jsonb_build_object(
    'tenant_id', v_tenant_id,
    'membership_id', v_membership_id,
    'role', 'owner',
    'name', v_name,
    'slug', v_slug
  );
exception
  when unique_violation then
    raise exception 'Não foi possível provisionar a empresa.' using errcode = 'P0001';
end;
$$;

revoke all on function public.provision_tenant_secure(uuid, text, text) from public, anon, authenticated;
grant execute on function public.provision_tenant_secure(uuid, text, text) to service_role;

comment on function public.provision_tenant_secure(uuid, text, text) is
  'Provisionamento atômico interno. Chamada exclusivamente por backend autenticado; nunca pelo navegador.';
