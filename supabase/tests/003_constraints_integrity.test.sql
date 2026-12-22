
-- CELEBRAH FESTSHOW — testes de integridade referencial e constraints.
-- Executar somente em Supabase LOCAL, após aplicar todas as migrations.
-- Fixtures sintéticas; a transação é revertida ao final.

begin;
select plan(26);

insert into public.tenants (id, name, slug) values
 ('33333333-3333-4333-8333-333333333331', 'Tenant FK A', 'tenant-fk-a'),
 ('44444444-4444-4444-8444-444444444441', 'Tenant FK B', 'tenant-fk-b');

insert into public.clients (id, tenant_id, full_name) values
 ('33333333-0000-4000-8000-000000000001', '33333333-3333-4333-8333-333333333331', 'Cliente FK A'),
 ('44444444-0000-4000-8000-000000000001', '44444444-4444-4444-8444-444444444441', 'Cliente FK B');

insert into public.orders (id, tenant_id, client_id, subtotal_cents, total_cents) values
 ('44444444-2222-4222-8222-222222222222', '44444444-4444-4444-8444-444444444441', '44444444-0000-4000-8000-000000000001', 0, 0);

insert into public.events (id, tenant_id, client_id, title) values
 ('33333333-1111-4111-8111-111111111111', '33333333-3333-4333-8333-333333333331', '33333333-0000-4000-8000-000000000001', 'Evento A1'),
 ('33333333-2222-4222-8222-222222222222', '33333333-3333-4333-8333-333333333331', '33333333-0000-4000-8000-000000000001', 'Evento A2'),
 ('44444444-1111-4111-8111-111111111111', '44444444-4444-4444-8444-444444444441', '44444444-0000-4000-8000-000000000001', 'Evento B1');

insert into public.guests (id, tenant_id, event_id, full_name, invitation_code_hash) values
 ('33333333-aaaa-4aaa-8aaa-aaaaaaaaaaa1', '33333333-3333-4333-8333-333333333331', '33333333-1111-4111-8111-111111111111', 'Convidado A1', 'hash-guest-a1'),
 ('33333333-aaaa-4aaa-8aaa-aaaaaaaaaaa2', '33333333-3333-4333-8333-333333333331', '33333333-2222-4222-8222-222222222222', 'Convidado A2', 'hash-guest-a2'),
 ('44444444-aaaa-4aaa-8aaa-aaaaaaaaaaa1', '44444444-4444-4444-8444-444444444441', '44444444-1111-4111-8111-111111111111', 'Convidado B1', 'hash-guest-b1');

select throws_ok(
 $$insert into public.events (tenant_id, client_id, title) values ('33333333-3333-4333-8333-333333333331', '44444444-0000-4000-8000-000000000001', 'Evento cruzado')$$,
 '23503', null, 'evento não pode referenciar cliente de outro tenant');

select throws_ok(
 $$insert into public.orders (tenant_id, client_id, subtotal_cents, total_cents) values ('33333333-3333-4333-8333-333333333331', '44444444-0000-4000-8000-000000000001', 0, 0)$$,
 '23503', null, 'pedido não pode referenciar cliente de outro tenant');

select throws_ok(
 $$insert into public.orders (tenant_id, client_id, event_id, subtotal_cents, total_cents) values ('33333333-3333-4333-8333-333333333331', '33333333-0000-4000-8000-000000000001', '44444444-1111-4111-8111-111111111111', 0, 0)$$,
 '23503', null, 'pedido não pode referenciar evento de outro tenant');

select throws_ok(
 $$insert into public.order_items (tenant_id, order_id, item_name_snapshot, quantity, unit_price_cents, total_price_cents) values ('33333333-3333-4333-8333-333333333331', '44444444-2222-4222-8222-222222222222', 'Item cruzado', 1, 100, 100)$$,
 '23503', null, 'item não pode referenciar pedido de outro tenant');

select throws_ok(
 $$insert into public.invitations (tenant_id, event_id, title, slug) values ('33333333-3333-4333-8333-333333333331', '44444444-1111-4111-8111-111111111111', 'Convite cruzado', 'convite-cruzado')$$,
 '23503', null, 'convite não pode referenciar evento de outro tenant');

select throws_ok(
 $$insert into public.guests (tenant_id, event_id, full_name) values ('33333333-3333-4333-8333-333333333331', '44444444-1111-4111-8111-111111111111', 'Convidado cruzado')$$,
 '23503', null, 'convidado não pode referenciar evento de outro tenant');

select throws_ok(
 $$insert into public.reminder_jobs (tenant_id, event_id, guest_id, channel, template_key, scheduled_for) values ('33333333-3333-4333-8333-333333333331', '33333333-1111-4111-8111-111111111111', '33333333-aaaa-4aaa-8aaa-aaaaaaaaaaa2', 'whatsapp', 'qa', now())$$,
 '23503', null, 'lembrete não pode combinar evento e convidado de eventos diferentes');

select throws_ok(
 $$insert into public.orders (tenant_id, client_id, subtotal_cents, discount_cents, total_cents) values ('33333333-3333-4333-8333-333333333331', '33333333-0000-4000-8000-000000000001', 100, 101, 0)$$,
 '23514', null, 'desconto não pode exceder subtotal');

select throws_ok(
 $$insert into public.orders (tenant_id, client_id, subtotal_cents, discount_cents, total_cents) values ('33333333-3333-4333-8333-333333333331', '33333333-0000-4000-8000-000000000001', 1000, 100, 950)$$,
 '23514', null, 'total do pedido deve ser subtotal menos desconto');

insert into public.orders (id, tenant_id, client_id, subtotal_cents, total_cents) values
 ('33333333-5555-4555-8555-555555555555', '33333333-3333-4333-8333-333333333331', '33333333-0000-4000-8000-000000000001', 0, 0);

select throws_ok(
 $$insert into public.order_items (tenant_id, order_id, item_name_snapshot, quantity, unit_price_cents, total_price_cents) values ('33333333-3333-4333-8333-333333333331', '33333333-5555-4555-8555-555555555555', 'Item inválido', 2, 100, 150)$$,
 '23514', null, 'total do item deve ser quantidade vezes preço unitário');

select throws_ok(
 $$insert into public.guests (tenant_id, event_id, full_name, party_size) values ('33333333-3333-4333-8333-333333333331', '33333333-1111-4111-8111-111111111111', 'Acompanhante inválido', 0)$$,
 '23514', null, 'tamanho do grupo deve ser positivo');

select throws_ok(
 $$insert into public.events (tenant_id, title, starts_at, ends_at) values ('33333333-3333-4333-8333-333333333331', 'Evento com datas invertidas', '2027-03-02 12:00:00+00', '2027-03-01 12:00:00+00')$$,
 '23514', null, 'fim do evento não pode anteceder início');

insert into public.invitations (tenant_id, event_id, title, slug, public_token_hash) values
 ('33333333-3333-4333-8333-333333333331', '33333333-1111-4111-8111-111111111111', 'Convite único', 'convite-unico', 'hash-public-token-1');

select throws_ok(
 $$insert into public.invitations (tenant_id, event_id, title, slug, public_token_hash) values ('33333333-3333-4333-8333-333333333331', '33333333-1111-4111-8111-111111111111', 'Convite duplicado', 'convite-duplicado', 'hash-public-token-1')$$,
 '23505', null, 'hash de token público deve ser único');

select throws_ok(
 $$insert into public.guests (tenant_id, event_id, full_name, invitation_code_hash) values ('33333333-3333-4333-8333-333333333331', '33333333-1111-4111-8111-111111111111', 'Hash duplicado', 'hash-guest-a1')$$,
 '23505', null, 'hash de código de convite de convidado deve ser único');

select throws_ok(
 $$insert into public.invitations (tenant_id, event_id, title, slug) values ('33333333-3333-4333-8333-333333333331', '33333333-1111-4111-8111-111111111111', 'Slug duplicado', 'convite-unico')$$,
 '23505', null, 'slug de convite deve ser único dentro do tenant');


-- =========================================================
-- NOVOS TESTES: INTEGRIDADE PEDIDO, EVENTO E CLIENTE
-- =========================================================

insert into public.clients (id, tenant_id, full_name) values
 ('33333333-0000-4000-8000-000000000002',
  '33333333-3333-4333-8333-333333333331',
  'Cliente FK A2');

insert into public.events (id, tenant_id, client_id, title) values
 ('33333333-3333-4333-8333-333333333333',
  '33333333-3333-4333-8333-333333333331',
  '33333333-0000-4000-8000-000000000002',
  'Evento A3'),
 ('33333333-4444-4333-8333-333333333333',
  '33333333-3333-4333-8333-333333333331',
  null,
  'Evento sem cliente');

-- 1. Pedido e evento do mesmo cliente são permitidos.
select lives_ok(
 $$insert into public.orders
   (id, tenant_id, client_id, event_id, subtotal_cents, total_cents)
   values
   ('33333333-5555-4555-8555-555555555551',
    '33333333-3333-4333-8333-333333333331',
    '33333333-0000-4000-8000-000000000001',
    '33333333-1111-4111-8111-111111111111', 0, 0)$$,
 'pedido pode referenciar evento do mesmo cliente');

-- 2. Pedido não pode apontar para evento de outro cliente.
select throws_ok(
 $$insert into public.orders
   (tenant_id, client_id, event_id, subtotal_cents, total_cents)
   values
   ('33333333-3333-4333-8333-333333333331',
    '33333333-0000-4000-8000-000000000001',
    '33333333-3333-4333-8333-333333333333', 0, 0)$$,
 '23503', null,
 'pedido não pode referenciar evento de outro cliente');

-- 3. Pedido não pode apontar para evento sem cliente.
select throws_ok(
 $$insert into public.orders
   (tenant_id, client_id, event_id, subtotal_cents, total_cents)
   values
   ('33333333-3333-4333-8333-333333333331',
    '33333333-0000-4000-8000-000000000001',
    '33333333-4444-4333-8333-333333333333', 0, 0)$$,
 '23503', null,
 'pedido não pode referenciar evento sem cliente definido');

-- 4. Pedido sem evento continua permitido.
select lives_ok(
 $$insert into public.orders
   (id, tenant_id, client_id, subtotal_cents, total_cents)
   values
   ('33333333-5555-4555-8555-555555555552',
    '33333333-3333-4333-8333-333333333331',
    '33333333-0000-4000-8000-000000000001', 0, 0)$$,
 'pedido sem evento continua permitido');

-- 5. Pedido em rascunho pode corrigir cliente e evento juntos,
-- desde que permaneça em rascunho.
insert into public.orders
 (id, tenant_id, client_id, event_id, subtotal_cents, total_cents)
values
 ('33333333-5555-4555-8555-555555555553',
  '33333333-3333-4333-8333-333333333331',
  '33333333-0000-4000-8000-000000000001',
  '33333333-1111-4111-8111-111111111111', 0, 0);

select lives_ok(
 $$update public.orders
   set client_id = '33333333-0000-4000-8000-000000000002',
       event_id = '33333333-3333-4333-8333-333333333333'
   where id = '33333333-5555-4555-8555-555555555553'$$,
 'associação pode ser corrigida enquanto pedido permanece em rascunho');

-- 6. Não pode alterar associação e sair do rascunho na mesma operação.
insert into public.orders
 (id, tenant_id, client_id, event_id, subtotal_cents, total_cents)
values
 ('33333333-5555-4555-8555-555555555554',
  '33333333-3333-4333-8333-333333333331',
  '33333333-0000-4000-8000-000000000001',
  '33333333-1111-4111-8111-111111111111', 0, 0);

select throws_ok(
 $$update public.orders
   set event_id = '33333333-2222-4222-8222-222222222222',
       status = 'awaiting_payment'
   where id = '33333333-5555-4555-8555-555555555554'$$,
 '55000', null,
 'pedido não pode alterar associação ao sair do rascunho');

-- Pedido já fora de rascunho para os próximos testes.
insert into public.orders
 (id, tenant_id, client_id, event_id, status, subtotal_cents, total_cents)
values
 ('33333333-5555-4555-8555-555555555556',
  '33333333-3333-4333-8333-333333333331',
  '33333333-0000-4000-8000-000000000001',
  '33333333-1111-4111-8111-111111111111',
  'awaiting_payment', 0, 0);

-- 7. Cliente imutável após sair do rascunho.
select throws_ok(
 $$update public.orders
   set client_id = '33333333-0000-4000-8000-000000000002'
   where id = '33333333-5555-4555-8555-555555555556'$$,
 '55000', null,
 'cliente do pedido não pode mudar após sair do rascunho');

-- 8. Evento imutável após sair do rascunho.
select throws_ok(
 $$update public.orders
   set event_id = '33333333-2222-4222-8222-222222222222'
   where id = '33333333-5555-4555-8555-555555555556'$$,
 '55000', null,
 'evento do pedido não pode mudar após sair do rascunho');

-- 9. Empresa/tenant imutável após sair do rascunho.
select throws_ok(
 $$update public.orders
   set tenant_id = '44444444-4444-4444-8444-444444444441'
   where id = '33333333-5555-4555-8555-555555555556'$$,
 '55000', null,
 'tenant do pedido não pode mudar após sair do rascunho');

-- 10. Preserva a proibição de retornar ao rascunho.
select throws_ok(
 $$update public.orders
   set status = 'draft'
   where id = '33333333-5555-4555-8555-555555555556'$$,
 '55000', null,
 'pedido não pode retornar ao rascunho');

-- 11. Preserva a proibição de excluir pedido fora do rascunho.
select throws_ok(
 $$delete from public.orders
   where id = '33333333-5555-4555-8555-555555555556'$$,
 '55000', null,
 'pedido fora de rascunho não pode ser excluído');

select * from finish();
rollback;
