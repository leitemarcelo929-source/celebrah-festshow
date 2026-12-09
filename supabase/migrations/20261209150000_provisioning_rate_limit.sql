-- CELEBRAH FESTSHOW — limite atômico de provisionamento por usuário.
-- Contador privado no PostgreSQL; sem fornecedor externo e sem IP bruto.

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to service_role;

create table private.provisioning_rate_limits (
  user_id uuid primary key references auth.users(id) on delete cascade,
  window_started_at timestamptz not null,
  request_count integer not null check (request_count between 1 and 21),
  updated_at timestamptz not null
);

alter table private.provisioning_rate_limits enable row level security;
revoke all on table private.provisioning_rate_limits from public, anon, authenticated, service_role;

create or replace function private.check_provisioning_rate_limit(
  p_user_id uuid,
  p_limit integer default 5,
  p_window_seconds integer default 900
)
returns table (allowed boolean, retry_after_seconds integer, remaining integer)
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_now timestamptz;
  v_window_started_at timestamptz;
  v_request_count integer;
begin
  if p_user_id is null or p_limit is null or p_limit < 1 or p_limit > 20
     or p_window_seconds is null or p_window_seconds < 1 or p_window_seconds > 3600 then
    raise exception 'Parâmetros de limite inválidos.' using errcode = '22023';
  end if;
  if not exists (select 1 from auth.users u where u.id = p_user_id) then
    raise exception 'Solicitante inválido.' using errcode = '28000';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(p_user_id::text, 731)
  );
  v_now := pg_catalog.clock_timestamp();

  insert into private.provisioning_rate_limits as current_limit
    (user_id, window_started_at, request_count, updated_at)
  values (p_user_id, v_now, 1, v_now)
  on conflict (user_id) do update set
    window_started_at = case
      when current_limit.window_started_at <= v_now - pg_catalog.make_interval(secs => p_window_seconds)
      then v_now else current_limit.window_started_at end,
    request_count = case
      when current_limit.window_started_at <= v_now - pg_catalog.make_interval(secs => p_window_seconds)
      then 1 else least(current_limit.request_count + 1, p_limit + 1) end,
    updated_at = v_now
  returning current_limit.window_started_at, current_limit.request_count
  into v_window_started_at, v_request_count;

  return query select
    v_request_count <= p_limit,
    case when v_request_count > p_limit then greatest(
      1,
      pg_catalog.ceil(pg_catalog.extract(epoch from (
        v_window_started_at + pg_catalog.make_interval(secs => p_window_seconds) - v_now
      )))::integer
    ) else 0 end,
    greatest(0, p_limit - v_request_count);
end;
$$;

revoke all on function private.check_provisioning_rate_limit(uuid, integer, integer)
  from public, anon, authenticated;
grant execute on function private.check_provisioning_rate_limit(uuid, integer, integer)
  to service_role;

comment on function private.check_provisioning_rate_limit(uuid, integer, integer) is
  'Limite fixo e atômico por usuário para provisionamento; somente backend service_role pode executar.';
