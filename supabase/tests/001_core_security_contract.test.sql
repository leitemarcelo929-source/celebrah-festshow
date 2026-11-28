-- CELEBRAH FESTSHOW — contrato mínimo de segurança do schema inicial.
-- Executar em ambiente Supabase LOCAL após aplicar as migrations:
--   supabase test db
-- Este arquivo verifica catálogo/ACL/RLS e os índices adicionais de FK.
-- Testes comportamentais de isolamento entre tenants estão em 002_multi_tenant_rls.test.sql.
-- Nenhuma das duas suítes substitui testes de Auth/Storage/Edge Functions ponta a ponta.

begin;

select plan(28);

select has_table('public', 'tenants', 'tenants existe');
select has_table('public', 'memberships', 'memberships existe');
select has_table('public', 'clients', 'clients existe');
select has_table('public', 'events', 'events existe');
select has_table('public', 'service_packages', 'service_packages existe');
select has_table('public', 'add_on_services', 'add_on_services existe');
select has_table('public', 'orders', 'orders existe');
select has_table('public', 'order_items', 'order_items existe');
select has_table('public', 'invitations', 'invitations existe');
select has_table('public', 'guests', 'guests existe');
select has_table('public', 'media_assets', 'media_assets existe');
select has_table('public', 'reminder_jobs', 'reminder_jobs existe');
select has_table('public', 'activity_logs', 'activity_logs existe');

select ok(
  (select count(*) = 13
   from pg_class c
   join pg_namespace n on n.oid = c.relnamespace
   where n.nspname = 'public'
     and c.relkind = 'r'
     and c.relname in (
       'tenants','memberships','clients','events','service_packages',
       'add_on_services','orders','order_items','invitations','guests',
       'media_assets','reminder_jobs','activity_logs'
     )
     and c.relrowsecurity),
  'RLS está habilitada nas 13 tabelas operacionais'
);

select ok(not has_table_privilege('anon', 'public.tenants', 'SELECT'), 'anon não lê tenants');
select ok(not has_table_privilege('anon', 'public.memberships', 'SELECT'), 'anon não lê memberships');
select ok(not has_table_privilege('anon', 'public.clients', 'SELECT'), 'anon não lê clients');
select ok(not has_table_privilege('anon', 'public.events', 'SELECT'), 'anon não lê events');
select ok(not has_table_privilege('anon', 'public.service_packages', 'SELECT'), 'anon não lê service_packages');
select ok(not has_table_privilege('anon', 'public.add_on_services', 'SELECT'), 'anon não lê add_on_services');
select ok(not has_table_privilege('anon', 'public.orders', 'SELECT'), 'anon não lê orders');
select ok(not has_table_privilege('anon', 'public.order_items', 'SELECT'), 'anon não lê order_items');
select ok(not has_table_privilege('anon', 'public.invitations', 'SELECT'), 'anon não lê invitations');
select ok(not has_table_privilege('anon', 'public.guests', 'SELECT'), 'anon não lê guests');
select ok(not has_table_privilege('anon', 'public.media_assets', 'SELECT'), 'anon não lê media_assets');
select ok(not has_table_privilege('anon', 'public.reminder_jobs', 'SELECT'), 'anon não lê reminder_jobs');
select ok(not has_table_privilege('anon', 'public.activity_logs', 'SELECT'), 'anon não lê activity_logs');

select is(
  (select count(*)::int from pg_indexes where schemaname = 'public' and indexname in (
    'events_tenant_client_fk_idx', 'orders_tenant_client_fk_idx',
    'orders_tenant_event_fk_idx', 'order_items_tenant_order_fk_idx',
    'order_items_package_fk_idx', 'order_items_add_on_fk_idx',
    'invitations_tenant_event_fk_idx', 'media_assets_tenant_event_fk_idx',
    'reminder_jobs_tenant_event_guest_fk_idx', 'activity_logs_actor_user_fk_idx'
  )),
  10,
  'os dez índices de suporte às FKs da migration aditiva existem'
);

select * from finish();

rollback;
