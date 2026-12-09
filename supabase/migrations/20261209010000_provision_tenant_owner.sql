-- CELEBRAH FESTSHOW — provisionamento atômico do tenant e primeiro owner.
-- Implementação versionada; ainda exige execução e validação no Supabase local antes de qualquer uso remoto.

create or replace function public.provision_tenant(
  p_name text,
  p_slug text default null
)
returns table (
  tenant_id uuid,
  membership_id uuid,
  assigned_role public.member_role,
  tenant_name text,
  tenant_slug text
)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_user_id uuid;
  v_name text;
  v_slug_source text;
  v_slug text;
  v_tenant_id uuid;
  v_membership_id uuid;
begin
  v_user_id := auth.uid();

  if v_user_id is null then
    raise exception using
      errcode = '42501',
      message = 'Autenticação obrigatória.';
  end if;

  v_name := pg_catalog.btrim(p_name);

  if v_name is null or pg_catalog.length(v_name) < 2 or pg_catalog.length(v_name) > 100 then
    raise exception using
      errcode = '22023',
      message = 'O nome da empresa deve ter entre 2 e 100 caracteres.';
  end if;

  v_slug_source := pg_catalog.coalesce(
    pg_catalog.nullif(pg_catalog.btrim(p_slug), ''),
    v_name
  );

  v_slug_source := pg_catalog.translate(
    pg_catalog.lower(v_slug_source),
    'áàâãäéèêëíìîïóòôõöúùûüçñ',
    'aaaaaeeeeiiiiooooouuuucn'
  );

  v_slug := pg_catalog.btrim(
    pg_catalog.regexp_replace(v_slug_source, '[^a-z0-9]+', '-', 'g'),
    '-'
  );

  if pg_catalog.length(v_slug) < 3
     or pg_catalog.length(v_slug) > 50
     or v_slug !~ '^[a-z0-9]+(-[a-z0-9]+)*$' then
    raise exception using
      errcode = '22023',
      message = 'O identificador deve ter de 3 a 50 caracteres alfanuméricos separados por hífens.';
  end if;

  insert into public.tenants (name, slug)
  values (v_name, v_slug)
  returning id into v_tenant_id;

  insert into public.memberships (tenant_id, user_id, role)
  values (v_tenant_id, v_user_id, 'owner'::public.member_role)
  returning id into v_membership_id;

  insert into public.activity_logs (
    tenant_id,
    actor_user_id,
    entity_type,
    entity_id,
    action,
    details
  )
  values (
    v_tenant_id,
    v_user_id,
    'tenant',
    v_tenant_id,
    'tenant.provisioned',
    pg_catalog.jsonb_build_object('initial_role', 'owner')
  );

  return query
    select
      v_tenant_id,
      v_membership_id,
      'owner'::public.member_role,
      v_name,
      v_slug;

exception
  when unique_violation then
    raise exception using
      errcode = '23505',
      message = 'O identificador escolhido já está em uso.';
end;
$$;

-- A função é a única porta de criação inicial; não conceder execução a anon/PUBLIC.
revoke all on function public.provision_tenant(text, text) from public;
revoke all on function public.provision_tenant(text, text) from anon;
grant execute on function public.provision_tenant(text, text) to authenticated;

comment on function public.provision_tenant(text, text) is
  'Cria atomicamente um tenant e seu primeiro membership owner para auth.uid(); nunca aceita user_id ou role do cliente.';
