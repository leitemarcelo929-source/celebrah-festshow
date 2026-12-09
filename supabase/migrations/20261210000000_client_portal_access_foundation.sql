-- CELEBRAH FESTSHOW — fundação do acesso individual do contratante ao evento.
-- Somente Supabase local/CI. Nenhum ambiente remoto é alterado.
-- O portal será mediado por Edge Functions; authenticated não recebe acesso ao schema private.

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;
grant usage on schema private to service_role;

-- Garante que o convite/associação sempre aponte para o evento do cliente indicado.
create unique index if not exists events_tenant_client_event_uidx
  on public.events (tenant_id, client_id, id)
  where client_id is not null;

create table private.client_portal_invites (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null,
  client_id uuid not null,
  event_id uuid not null,
  email_normalized text not null
    check (email_normalized = lower(btrim(email_normalized))
       and email_normalized <> ''
       and position('@' in email_normalized) > 1),
  token_hash text not null unique
    check (token_hash ~ '^[0-9a-f]{64}$'),
  expires_at timestamptz not null,
  created_by uuid not null references auth.users(id) on delete restrict,
  created_at timestamptz not null default now(),
  used_at timestamptz,
  revoked_at timestamptz,
  foreign key (tenant_id, client_id, event_id)
    references public.events (tenant_id, client_id, id) on delete cascade,
  check (used_at is null or revoked_at is null),
  check (expires_at > created_at)
);

create index client_portal_invites_event_idx
  on private.client_portal_invites (tenant_id, event_id, created_at desc);
create index client_portal_invites_expiry_idx
  on private.client_portal_invites (expires_at)
  where used_at is null and revoked_at is null;

create table private.client_event_access (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null,
  client_id uuid not null,
  event_id uuid not null,
  user_id uuid not null references auth.users(id) on delete cascade,
  invite_id uuid not null unique references private.client_portal_invites(id) on delete restrict,
  granted_at timestamptz not null default now(),
  revoked_at timestamptz,
  foreign key (tenant_id, client_id, event_id)
    references public.events (tenant_id, client_id, id) on delete cascade,
  unique (tenant_id, event_id, user_id)
);

create index client_event_access_user_idx
  on private.client_event_access (user_id, event_id)
  where revoked_at is null;

-- Acesso apenas ao backend privilegiado. O navegador nunca recebe grant nessas tabelas.
revoke all on private.client_portal_invites, private.client_event_access
  from public, anon, authenticated;
grant select, insert, update, delete
  on private.client_portal_invites, private.client_event_access
  to service_role;

-- Defesa adicional: RLS ativa mesmo que grants sejam alterados no futuro.
alter table private.client_portal_invites enable row level security;
alter table private.client_event_access enable row level security;

comment on table private.client_portal_invites is
  'Convites de uso único para acesso do contratante a um único evento; token armazenado somente como SHA-256.';
comment on table private.client_event_access is
  'Autorizações individuais de usuário Auth a um único evento; não são memberships da empresa.';
