-- CELEBRAH FESTSHOW — catálogo ativo e proteção de snapshots/ciclo de vida dos pedidos.
-- Executar somente em Supabase LOCAL após aplicar todas as migrations.
-- Fixtures sintéticas e transação revertida ao final.

begin;
select plan(16);

insert into auth.users
  (id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
values
  ('cccccccc-cccc-4ccc-8ccc-ccccccccccc1', 'authenticated', 'authenticated', 'catalog-owner@test.invalid', '', now(), now(), now());

insert into public.tenants (id, name, slug)
values ('55555555-5555-4555-8555-555555555555', 'Tenant Catálogo QA', 'tenant-catalog-qa');

insert into public.memberships (tenant_id, user_id, role)
values ('55555555-5555-4555-8555-555555555555', 'cccccccc-cccc-4ccc-8ccc-ccccccccccc1', 'owner');

insert into public.clients (id, tenant_id, full_name)
values ('55555555-0000-4000-8000-000000000001', '55555555-5555-4555-8555-555555555555', 'Cliente Catálogo QA');

insert into public.orders (id, tenant_id, client_id, subtotal_cents, total_cents)
values ('55555555-1111-4111-8111-111111111111', '55555555-5555-4555-8555-555555555555', '55555555-0000-4000-8000-000000000001', 100, 100);

insert into public.service_packages (code, name, status, base_price_cents)
values ('QA_ACTIVE_PACKAGE', 'Pacote ativo QA', 'active', 100),
       ('QA_DRAFT_PACKAGE', 'Pacote rascunho QA', 'draft', 200);

insert into public.add_on_services (code, name, status, base_price_cents)
values ('QA_ACTIVE_ADDON', 'Adicional ativo QA', 'active', 50),
       ('QA_DRAFT_ADDON', 'Adicional rascunho QA', 'draft', 75);

insert into public.order_items
  (id, tenant_id, order_id, package_id, item_name_snapshot, quantity, unit_price_cents, total_price_cents)
select
  '55555555-2222-4222-8222-222222222222',
  '55555555-5555-4555-8555-555555555555',
  '55555555-1111-4111-8111-111111111111',
  id,
  'Pacote QA — snapshot original',
  1,
  100,
  100
from public.service_packages
where code = 'QA_ACTIVE_PACKAGE';

set local role authenticated;
select set_config('request.jwt.claim.sub', 'cccccccc-cccc-4ccc-8ccc-ccccccccccc1', true);

select is((select count(*)::int from public.service_packages where code like 'QA_%'), 1,
  'usuário autenticado vê somente o pacote ativo do catálogo');
select is((select count(*)::int from public.add_on_services where code like 'QA_%'), 1,
  'usuário autenticado vê somente o adicional ativo do catálogo');
reset role;
set local role service_role;
select throws_ok(
  $stmt$insert into public.order_items
      (tenant_id, order_id, package_id, item_name_snapshot, quantity, unit_price_cents, total_price_cents)
    select '55555555-5555-4555-8555-555555555555',
           '55555555-1111-4111-8111-111111111111',
           id, 'Pacote inativo', 1, 200, 200
      from public.service_packages where code = 'QA_DRAFT_PACKAGE'$stmt$,
  '55000', null,
  'pacote em rascunho não pode ser adicionado a um pedido');
set local role authenticated;
select throws_ok(
  $stmt$insert into public.service_packages (code, name, status) values ('QA_FORGED_PACKAGE', 'Tentativa', 'active')$stmt$,
  '42501', null,
  'usuário autenticado não pode inserir itens no catálogo');
update public.service_packages set name = 'Nome adulterado'
where code = 'QA_ACTIVE_PACKAGE';
select is(
  (select name from public.service_packages where code = 'QA_ACTIVE_PACKAGE'),
  'Pacote ativo QA',
  'usuário autenticado não pode alterar catálogo existente');

select throws_ok(
  $stmt$update public.order_items set item_name_snapshot = 'Nome adulterado'
      where id = '55555555-2222-4222-8222-222222222222'$stmt$,
  '55000', null,
  'nome congelado no snapshot do item não pode ser alterado');
select throws_ok(
  $stmt$update public.order_items set unit_price_cents = 999, total_price_cents = 999
      where id = '55555555-2222-4222-8222-222222222222'$stmt$,
  '55000', null,
  'preço congelado no snapshot do item não pode ser alterado');
select lives_ok(
  $stmt$update public.order_items set quantity = 2, total_price_cents = 200
      where id = '55555555-2222-4222-8222-222222222222'$stmt$,
  'quantidade pode ser ajustada enquanto o pedido está em rascunho');
select is(
  (select total_price_cents from public.order_items where id = '55555555-2222-4222-8222-222222222222'),
  200,
  'total do item continua sujeito à constraint quantidade × preço');

reset role;
update public.orders set status = 'paid'
where id = '55555555-1111-4111-8111-111111111111';

set local role authenticated;
select set_config('request.jwt.claim.sub', 'cccccccc-cccc-4ccc-8ccc-ccccccccccc1', true);
select throws_ok(
  $stmt$insert into public.order_items
      (tenant_id, order_id, item_name_snapshot, quantity, unit_price_cents, total_price_cents)
    values ('55555555-5555-4555-8555-555555555555',
            '55555555-1111-4111-8111-111111111111',
            'Item tardio', 1, 50, 50)$stmt$,
  '55000', null,
  'não é possível inserir item depois que o pedido foi pago');
select throws_ok(
  $stmt$update public.order_items set quantity = 3, total_price_cents = 300
      where id = '55555555-2222-4222-8222-222222222222'$stmt$,
  '55000', null,
  'não é possível alterar item depois que o pedido foi pago');
select throws_ok(
  $$delete from public.order_items where id = '55555555-2222-4222-8222-222222222222'$$,
  '55000', null,
  'não é possível remover item depois que o pedido foi pago');
select throws_ok(
  $$update public.orders set status = 'draft'
      where id = '55555555-1111-4111-8111-111111111111'$$,
  '55000', null,
  'pedido pago não pode retornar ao estado de rascunho');
select throws_ok(
  $$delete from public.orders where id = '55555555-1111-4111-8111-111111111111'$$,
  '55000', null,
  'pedido pago não pode ser excluído pelo fluxo comum');

insert into public.orders (id, tenant_id, client_id, subtotal_cents, total_cents)
values ('55555555-3333-4333-8333-333333333333', '55555555-5555-4555-8555-555555555555', '55555555-0000-4000-8000-000000000001', 0, 0);
insert into public.order_items
  (id, tenant_id, order_id, item_name_snapshot, quantity, unit_price_cents, total_price_cents)
values
  ('55555555-4444-4444-8444-444444444444', '55555555-5555-4555-8555-555555555555',
   '55555555-3333-4333-8333-333333333333', 'Item para cascata QA', 1, 25, 25);
select lives_ok(
  $$delete from public.orders where id = '55555555-3333-4333-8333-333333333333'$$,
  'pedido em rascunho pode ser removido com seus itens em cascata');
select is(
  (select count(*)::int from public.order_items where id = '55555555-4444-4444-8444-444444444444'),
  0,
  'itens do pedido em rascunho são removidos pela cascata');

select * from finish();
rollback;
