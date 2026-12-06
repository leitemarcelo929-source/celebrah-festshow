-- CELEBRAH FESTSHOW — índices de suporte às chaves estrangeiras.
-- Migration aditiva: melhora consultas e operações de cascata sem alterar dados.
-- Aplicada e testada somente em Supabase LOCAL descartável no CI em 06/12/2026; não aplicada a ambiente hospedado.

create index if not exists events_tenant_client_fk_idx
  on public.events (tenant_id, client_id)
  where client_id is not null;

create index if not exists orders_tenant_client_fk_idx
  on public.orders (tenant_id, client_id);

create index if not exists orders_tenant_event_fk_idx
  on public.orders (tenant_id, event_id)
  where event_id is not null;

create index if not exists order_items_tenant_order_fk_idx
  on public.order_items (tenant_id, order_id);

create index if not exists order_items_package_fk_idx
  on public.order_items (package_id)
  where package_id is not null;

create index if not exists order_items_add_on_fk_idx
  on public.order_items (add_on_id)
  where add_on_id is not null;

create index if not exists invitations_tenant_event_fk_idx
  on public.invitations (tenant_id, event_id);

-- guests_tenant_event_rsvp_idx já cobre o prefixo (tenant_id, event_id).

create index if not exists media_assets_tenant_event_fk_idx
  on public.media_assets (tenant_id, event_id)
  where event_id is not null;

create index if not exists reminder_jobs_tenant_event_guest_fk_idx
  on public.reminder_jobs (tenant_id, event_id, guest_id)
  where guest_id is not null;

create index if not exists activity_logs_actor_user_fk_idx
  on public.activity_logs (actor_user_id)
  where actor_user_id is not null;

-- memberships_tenant_user_key já cobre buscas e cascatas iniciadas por tenant_id.