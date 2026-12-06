-- CELEBRAH FESTSHOW — núcleo multiempresa (MVP)
-- Aplicada somente em Supabase local descartável no CI em 06/12/2026; não aplicada a projeto remoto/produção.
-- Acesso público a RSVP/convites deverá ocorrer por Edge Functions com tokens opacos,
-- nunca por políticas anon diretamente nas tabelas operacionais.

create type public.member_role as enum ('owner', 'admin', 'operator', 'viewer');
create type public.event_status as enum ('draft', 'in_preparation', 'published', 'completed', 'cancelled');
create type public.rsvp_status as enum ('pending', 'confirmed', 'declined', 'maybe');
create type public.order_status as enum ('draft', 'awaiting_payment', 'paid', 'in_production', 'delivered', 'cancelled', 'refunded');

create table public.tenants (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique,
  status text not null default 'active' check (status in ('active','suspended','closed')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.memberships (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role public.member_role not null default 'viewer',
  created_at timestamptz not null default now(),
  unique (tenant_id, user_id),
  unique (tenant_id, id)
);

create table public.clients (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  full_name text not null,
  email text,
  phone text,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, id)
);

create table public.events (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  client_id uuid,
  title text not null,
  event_type text,
  theme text,
  starts_at timestamptz,
  ends_at timestamptz,
  venue_name text,
  venue_address text,
  venue_maps_url text,
  status public.event_status not null default 'draft',
  internal_notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, id),
  check (ends_at is null or starts_at is null or ends_at >= starts_at),
  constraint events_client_same_tenant_fk
    foreign key (tenant_id, client_id) references public.clients(tenant_id, id)
);

create table public.service_packages (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  description text,
  status text not null default 'draft' check (status in ('draft','testing','active','retired')),
  base_price_cents integer check (base_price_cents is null or base_price_cents >= 0),
  currency char(3) not null default 'BRL',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.add_on_services (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  description text,
  status text not null default 'draft' check (status in ('draft','testing','active','retired')),
  base_price_cents integer check (base_price_cents is null or base_price_cents >= 0),
  currency char(3) not null default 'BRL',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  client_id uuid not null,
  event_id uuid,
  status public.order_status not null default 'draft',
  subtotal_cents integer not null default 0 check (subtotal_cents >= 0),
  discount_cents integer not null default 0 check (discount_cents >= 0),
  total_cents integer not null default 0 check (total_cents >= 0),
  currency char(3) not null default 'BRL',
  payment_terms text,
  due_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, id),
  foreign key (tenant_id, client_id) references public.clients(tenant_id, id),
  check (discount_cents <= subtotal_cents),
  check (total_cents = subtotal_cents - discount_cents),
  foreign key (tenant_id, event_id) references public.events(tenant_id, id)
);

create table public.order_items (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  order_id uuid not null,
  package_id uuid references public.service_packages(id),
  add_on_id uuid references public.add_on_services(id),
  item_name_snapshot text not null,
  quantity integer not null default 1 check (quantity > 0),
  unit_price_cents integer not null check (unit_price_cents >= 0),
  total_price_cents integer not null check (total_price_cents >= 0),
  created_at timestamptz not null default now(),
  foreign key (tenant_id, order_id) references public.orders(tenant_id, id) on delete cascade,
  check (num_nonnulls(package_id, add_on_id) <= 1),
  check (total_price_cents::bigint = quantity::bigint * unit_price_cents::bigint)
);

create table public.invitations (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  event_id uuid not null,
  title text not null,
  slug text not null,
  status text not null default 'draft' check (status in ('draft','preview','published','archived')),
  public_token_hash text,
  content_json jsonb not null default '{}'::jsonb,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, id),
  unique (tenant_id, slug),
  foreign key (tenant_id, event_id) references public.events(tenant_id, id)
);

create table public.guests (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  event_id uuid not null,
  full_name text not null,
  phone text,
  email text,
  invitation_code_hash text,
  rsvp public.rsvp_status not null default 'pending',
  party_size integer not null default 1 check (party_size > 0),
  responded_at timestamptz,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (tenant_id, id),
  unique (tenant_id, event_id, id),
  foreign key (tenant_id, event_id) references public.events(tenant_id, id) on delete cascade
);

create table public.media_assets (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  event_id uuid,
  storage_bucket text not null,
  storage_path text not null,
  media_type text not null,
  alt_text text,
  is_public boolean not null default false,
  created_at timestamptz not null default now(),
  unique (tenant_id, id),
  unique (storage_bucket, storage_path),
  foreign key (tenant_id, event_id) references public.events(tenant_id, id) on delete cascade
);

create table public.reminder_jobs (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  event_id uuid not null,
  guest_id uuid,
  channel text not null check (channel in ('whatsapp','email')),
  template_key text not null,
  scheduled_for timestamptz not null,
  status text not null default 'queued' check (status in ('queued','processing','sent','failed','cancelled')),
  attempts integer not null default 0 check (attempts >= 0),
  last_error text,
  provider_message_id text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (tenant_id, event_id) references public.events(tenant_id, id) on delete cascade,
  foreign key (tenant_id, event_id, guest_id)
    references public.guests(tenant_id, event_id, id) on delete cascade
);

create table public.activity_logs (
  id bigint generated always as identity primary key,
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  actor_user_id uuid references auth.users(id) on delete set null,
  entity_type text not null,
  entity_id uuid,
  action text not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create unique index invitations_public_token_hash_uidx on public.invitations(public_token_hash) where public_token_hash is not null;
create unique index guests_invitation_code_hash_uidx on public.guests(invitation_code_hash) where invitation_code_hash is not null;
create index memberships_user_tenant_idx on public.memberships(user_id, tenant_id);
create index clients_tenant_name_idx on public.clients(tenant_id, full_name);
create index events_tenant_date_idx on public.events(tenant_id, starts_at);
create index orders_tenant_status_idx on public.orders(tenant_id, status);
create index guests_event_rsvp_idx on public.guests(tenant_id, event_id, rsvp);
create index reminder_jobs_due_idx on public.reminder_jobs(status, scheduled_for) where status = 'queued';
create index activity_logs_tenant_created_idx on public.activity_logs(tenant_id, created_at desc);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger tenants_set_updated_at before update on public.tenants
for each row execute function public.set_updated_at();
create trigger clients_set_updated_at before update on public.clients
for each row execute function public.set_updated_at();
create trigger events_set_updated_at before update on public.events
for each row execute function public.set_updated_at();
create trigger service_packages_set_updated_at before update on public.service_packages
for each row execute function public.set_updated_at();
create trigger add_on_services_set_updated_at before update on public.add_on_services
for each row execute function public.set_updated_at();
create trigger orders_set_updated_at before update on public.orders
for each row execute function public.set_updated_at();
create trigger invitations_set_updated_at before update on public.invitations
for each row execute function public.set_updated_at();
create trigger guests_set_updated_at before update on public.guests
for each row execute function public.set_updated_at();
create trigger reminder_jobs_set_updated_at before update on public.reminder_jobs
for each row execute function public.set_updated_at();


-- Catálogo interno inicial: rascunhos sem preço e sem disponibilidade comercial.
insert into public.service_packages (code, name, description, status) values
  ('ARTE_DIGITAL', 'Arte Digital', 'Convite digital em imagem para compartilhamento.', 'draft'),
  ('ESSENCIAL', 'Essencial', 'Página personalizada com informações principais do evento.', 'draft'),
  ('INTERATIVO', 'Interativo', 'Convite online com recursos interativos a validar.', 'draft'),
  ('RSVP', 'RSVP', 'Convite com confirmação de presença, sujeito a testes.', 'draft'),
  ('COMPLETO', 'Completo', 'Experiência ampliada de organização do evento.', 'draft'),
  ('PREMIUM', 'Premium', 'Projeto exclusivo sob escopo e avaliação técnica.', 'draft');

insert into public.add_on_services (code, name, description, status) values
  ('MINI_FILME', 'Mini Filme', 'Adicional audiovisual em avaliação.', 'draft'),
  ('CONVITE_ANIMADO', 'Convite Animado', 'Versão animada do convite em avaliação.', 'draft'),
  ('GALERIA_FOTOS', 'Galeria de Fotos', 'Galeria digital vinculada ao evento.', 'draft'),
  ('AGRADECIMENTO_DIGITAL', 'Agradecimento Digital', 'Peça digital de agradecimento pós-evento.', 'draft');

-- RLS habilitada em todas as tabelas expostas no schema public.
alter table public.tenants enable row level security;
alter table public.memberships enable row level security;
alter table public.clients enable row level security;
alter table public.events enable row level security;
alter table public.service_packages enable row level security;
alter table public.add_on_services enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.invitations enable row level security;
alter table public.guests enable row level security;
alter table public.media_assets enable row level security;
alter table public.reminder_jobs enable row level security;
alter table public.activity_logs enable row level security;

-- Remover privilégios herdados/defaults do papel público nas tabelas operacionais.
revoke all on table
  public.tenants, public.memberships, public.clients, public.events,
  public.service_packages, public.add_on_services, public.orders,
  public.order_items, public.invitations, public.guests, public.media_assets,
  public.reminder_jobs, public.activity_logs
from anon;

grant usage on schema public to authenticated;
grant select, insert, update, delete on
  public.tenants, public.memberships, public.clients, public.events,
  public.service_packages, public.add_on_services, public.orders,
  public.order_items, public.invitations, public.guests, public.media_assets,
  public.reminder_jobs, public.activity_logs
to authenticated;

-- A conta só enxerga o próprio vínculo. Criação/gestão de vínculos é server-side.
create policy memberships_select_self on public.memberships
for select to authenticated
using (user_id = (select auth.uid()));

create policy tenants_select_member on public.tenants
for select to authenticated
using (
  id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()))
);

-- Catálogo é global e apenas leitura para usuários autenticados.
create policy service_packages_read on public.service_packages
for select to authenticated using (status = 'active');
create policy add_on_services_read on public.add_on_services
for select to authenticated using (status = 'active');

-- Dados operacionais: leitura para membros; escrita para owner/admin/operator.
create policy clients_read_member on public.clients
for select to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid())));
create policy clients_write_staff on public.clients
for all to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')))
with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

create policy events_read_member on public.events
for select to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid())));
create policy events_write_staff on public.events
for all to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')))
with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

create policy orders_read_member on public.orders
for select to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid())));
create policy orders_write_staff on public.orders
for all to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')))
with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

create policy order_items_read_member on public.order_items
for select to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid())));
create policy order_items_write_staff on public.order_items
for all to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')))
with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

create policy invitations_read_member on public.invitations
for select to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid())));
create policy invitations_write_staff on public.invitations
for all to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')))
with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

create policy guests_read_member on public.guests
for select to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid())));
create policy guests_write_staff on public.guests
for all to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')))
with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

create policy media_assets_read_member on public.media_assets
for select to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid())));
create policy media_assets_write_staff on public.media_assets
for all to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')))
with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

create policy reminder_jobs_read_member on public.reminder_jobs
for select to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid())));
create policy reminder_jobs_write_staff on public.reminder_jobs
for all to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')))
with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

create policy activity_logs_read_admin on public.activity_logs
for select to authenticated
using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin')));
-- Logs devem ser gravados por lógica server-side; não há política de INSERT para o cliente.

-- Não existe política anon. Convites públicos e respostas RSVP serão processados por Edge Functions
-- que validam token, estado de publicação, limite de tentativas e origem antes de acessar os dados.
