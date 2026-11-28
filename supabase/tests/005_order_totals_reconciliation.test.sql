-- Reconciliacao automatica do subtotal/total a partir dos itens.
begin;
select plan(11);

insert into auth.users
  (id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
values
  ('dddddddd-dddd-4ddd-8ddd-ddddddddddd1', 'authenticated', 'authenticated', 'totals-owner@test.invalid', '', now(), now(), now());

insert into public.tenants (id, name, slug)
values ('66666666-6666-4666-8666-666666666666', 'Tenant Totais QA', 'tenant-totals-qa');

insert into public.memberships (tenant_id, user_id, role)
values ('66666666-6666-4666-8666-666666666666', 'dddddddd-dddd-4ddd-8ddd-ddddddddddd1', 'owner');

insert into public.clients (id, tenant_id, full_name)
values ('66666666-0000-4000-8000-000000000001', '66666666-6666-4666-8666-666666666666', 'Cliente Totais QA');

insert into public.orders (id, tenant_id, client_id, subtotal_cents, discount_cents, total_cents)
values ('66666666-1111-4111-8111-111111111111', '66666666-6666-4666-8666-666666666666', '66666666-0000-4000-8000-000000000001', 0, 0, 0);

insert into public.order_items
  (id, tenant_id, order_id, item_name_snapshot, quantity, unit_price_cents, total_price_cents)
values
  ('66666666-2222-4222-8222-222222222222', '66666666-6666-4666-8666-666666666666',
   '66666666-1111-4111-8111-111111111111', 'Item A', 2, 100, 200);

select is((select subtotal_cents from public.orders where id = '66666666-1111-4111-8111-111111111111'), 200,
  'inserir item recalcula o subtotal do pedido');
select is((select total_cents from public.orders where id = '66666666-1111-4111-8111-111111111111'), 200,
  'inserir item recalcula o total sem desconto');

select throws_ok(
  $$update public.orders set discount_cents = 50
      where id = '66666666-1111-4111-8111-111111111111'$$,
  '23514', null,
  'alterar somente o desconto sem recalcular o total é rejeitado');
select is((select discount_cents from public.orders where id = '66666666-1111-4111-8111-111111111111'), 0,
  'desconto permanece inalterado após tentativa inconsistente');

update public.orders set discount_cents = 50, total_cents = 150
where id = '66666666-1111-4111-8111-111111111111';
insert into public.order_items
  (id, tenant_id, order_id, item_name_snapshot, quantity, unit_price_cents, total_price_cents)
values
  ('66666666-3333-4333-8333-333333333333', '66666666-6666-4666-8666-666666666666',
   '66666666-1111-4111-8111-111111111111', 'Item B', 1, 100, 100);

select is((select subtotal_cents from public.orders where id = '66666666-1111-4111-8111-111111111111'), 300,
  'subtotal acompanha a soma dos itens e preserva o desconto');
select is((select total_cents from public.orders where id = '66666666-1111-4111-8111-111111111111'), 250,
  'total é recalculado como subtotal menos desconto');
select throws_ok(
  $$update public.orders set subtotal_cents = 999, total_cents = 999
      where id = '66666666-1111-4111-8111-111111111111'$$,
  '23514', null,
  'não é permitido adulterar diretamente subtotal e total do pedido');
select is((select subtotal_cents from public.orders where id = '66666666-1111-4111-8111-111111111111'), 300,
  'pedido preserva o subtotal derivado dos itens após tentativa de adulteração');

delete from public.order_items where id = '66666666-3333-4333-8333-333333333333';
select is((select subtotal_cents from public.orders where id = '66666666-1111-4111-8111-111111111111'), 200,
  'excluir item recalcula o subtotal');

update public.orders set discount_cents = 150, total_cents = 50
where id = '66666666-1111-4111-8111-111111111111';
select throws_ok(
  $$delete from public.order_items where id = '66666666-2222-4222-8222-222222222222'$$,
  '23514', null,
  'exclusão que deixaria desconto maior que subtotal é rejeitada');
select is((select count(*)::int from public.order_items where id = '66666666-2222-4222-8222-222222222222'), 1,
  'item permanece íntegro quando a reconciliação financeira é rejeitada');

select * from finish();
rollback;
