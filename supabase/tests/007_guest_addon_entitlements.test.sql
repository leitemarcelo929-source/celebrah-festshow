-- CELEBRAH FESTSHOW — testes da capacidade inicial e adicionais de convidados.
-- Fixtures sintéticas; executar somente em Supabase local/CI.
begin;
select plan(34);

insert into auth.users
  (id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
values
  ('11111111-1111-4111-8111-111111111111', 'authenticated', 'authenticated', 'guest-staff@test.invalid', '', now(), now(), now()),
  ('22222222-2222-4222-8222-222222222222', 'authenticated', 'authenticated', 'guest-client@test.invalid', '', now(), now(), now()),
  ('88888888-8888-4888-8888-888888888888', 'authenticated', 'authenticated', 'guest-viewer@test.invalid', '', now(), now(), now());

insert into public.tenants (id, name, slug)
values ('33333333-3333-4333-8333-333333333333', 'Tenant Guest Limit QA', 'tenant-guest-limit-qa');
insert into public.memberships (tenant_id, user_id, role)
values ('33333333-3333-4333-8333-333333333333',
        '11111111-1111-4111-8111-111111111111', 'owner'),
       ('33333333-3333-4333-8333-333333333333',
        '88888888-8888-4888-8888-888888888888', 'viewer');
insert into public.clients (id, tenant_id, full_name, email)
values ('44444444-4444-4444-8444-444444444444',
        '33333333-3333-4333-8333-333333333333', 'Cliente Guest Limit QA', 'guest-client@test.invalid');
insert into public.events (id, tenant_id, client_id, title)
values ('55555555-5555-4555-8555-555555555555',
        '33333333-3333-4333-8333-333333333333',
        '44444444-4444-4444-8444-444444444444', 'Evento Guest Limit QA');

update public.service_packages set status='active' where code='ESSENCIAL';
insert into public.orders (id, tenant_id, client_id, event_id, status)
values ('66666666-6666-4666-8666-666666666666',
        '33333333-3333-4333-8333-333333333333',
        '44444444-4444-4444-8444-444444444444',
        '55555555-5555-4555-8555-555555555555', 'draft');
insert into public.order_items
  (tenant_id, order_id, package_id, item_name_snapshot, quantity, unit_price_cents, total_price_cents)
select '33333333-3333-4333-8333-333333333333',
       '66666666-6666-4666-8666-666666666666', id, 'Essencial Guest Limit QA', 1, 20000, 20000
from public.service_packages where code='ESSENCIAL';
update public.orders set status='paid'
where id='66666666-6666-4666-8666-666666666666';

insert into private.client_portal_invites
  (id, tenant_id, client_id, event_id, email_normalized, token_hash, expires_at, used_at, created_by)
values ('77777777-7777-4777-8777-777777777777',
        '33333333-3333-4333-8333-333333333333',
        '44444444-4444-4444-8444-444444444444',
        '55555555-5555-4555-8555-555555555555',
        'guest-client@test.invalid', repeat('7',64), now()+interval '7 days', now(),
        '11111111-1111-4111-8111-111111111111');
insert into private.client_event_access
  (tenant_id, client_id, event_id, user_id, invite_id)
values ('33333333-3333-4333-8333-333333333333',
        '44444444-4444-4444-8444-444444444444',
        '55555555-5555-4555-8555-555555555555',
        '22222222-2222-4222-8222-222222222222',
        '77777777-7777-4777-8777-777777777777');

select has_table('private', 'event_guest_entitlements',
  'fonte privada de limite inicial por evento existe');
select has_table('private', 'event_guest_addons',
  'histórico privado de adicionais existe');
select ok(not has_table_privilege('authenticated', 'private.event_guest_entitlements', 'SELECT'),
  'contratante não consulta diretamente o contrato de capacidade');

select lives_ok(
  $$create temporary table entitlement_initial on commit drop as
    select * from public.portal_get_client_guest_entitlement(
      '22222222-2222-4222-8222-222222222222',
      '55555555-5555-4555-8555-555555555555')$$,
  'portal inicializa o snapshot do pacote pago');
select is((select base_limit from entitlement_initial), 100,
  'pacote inclui 100 convidados contratados');
select is((select bonus_limit from entitlement_initial), 20,
  'Meta CELEBRAH concede 20 convidados bônus');
select is((select total_limit from entitlement_initial), 120,
  'limite inicial total é 120 (100 +20 bônus)');
select is((select base_price_cents from entitlement_initial), 20000,
  'preço-base é congelado a partir do item do pedido');

select lives_ok(
  $$insert into public.guests (tenant_id,event_id,full_name,party_size)
    select '33333333-3333-4333-8333-333333333333',
           '55555555-5555-4555-8555-555555555555',
           'Convidado ' || n, 5
    from generate_series(1,120) n$$,
  '120 registros podem ser cadastrados; 100 incluídos +20 bônus; party_size não multiplica a contagem');
select throws_ok(
  $$select * from public.portal_create_client_guest(
    '22222222-2222-4222-8222-222222222222',
    '55555555-5555-4555-8555-555555555555',
    'Convidado 121', null, null)$$,
  'P0001', 'guest_limit_reached',
  '121º convidado é bloqueado sem adicional ativo');

select lives_ok(
  $$create temporary table addon_30 on commit drop as
    select * from public.portal_request_client_guest_addon(
      '22222222-2222-4222-8222-222222222222',
      '55555555-5555-4555-8555-555555555555', 30)$$,
  'contratante pode solicitar bloco adicional de 30');
select is((select calculated_price_cents from addon_30), 6000,
  'bloco de 30 cobra 100% do valor proporcional');
select lives_ok(
  $$create temporary table addon_50 on commit drop as
    select * from public.portal_request_client_guest_addon(
      '22222222-2222-4222-8222-222222222222',
      '55555555-5555-4555-8555-555555555555', 50)$$,
  'contratante pode solicitar bloco adicional de 50');
select is((select calculated_price_cents from addon_50), 8500,
  'bloco de 50 aplica desconto de 15%');
select lives_ok(
  $$create temporary table addon_100 on commit drop as
    select * from public.portal_request_client_guest_addon(
      '22222222-2222-4222-8222-222222222222',
      '55555555-5555-4555-8555-555555555555', 100)$$,
  'contratante pode solicitar bloco adicional de 100');
select is((select calculated_price_cents from addon_100), 14000,
  'bloco de 100 aplica desconto de 30%');
select lives_ok(
  $$create temporary table addon_500 on commit drop as
    select * from public.portal_request_client_guest_addon(
      '22222222-2222-4222-8222-222222222222',
      '55555555-5555-4555-8555-555555555555', 500)$$,
  'contratante pode solicitar quantidade personalizada acima de 100');
select is((select calculated_price_cents from addon_500), 70000,
  'quantidade personalizada de 500 aplica desconto de 30%');
select is((select discount_percent from private.event_guest_addons
  where id=(select addon_id from addon_500)), 30,
  'quantidades acima de 100 mantêm desconto de 30%');

select is((select count(*)::integer from public.portal_list_pending_client_guest_addons(
  '11111111-1111-4111-8111-111111111111')), 4,
  'equipe autorizada visualiza as solicitações pendentes');
select throws_ok(
  $test$select * from public.portal_list_pending_client_guest_addons(
    '88888888-8888-4888-8888-888888888888')$test$,
  '42501', 'not_authorized',
  'membro viewer não pode consultar solicitações comerciais');

select is((select total_limit from public.portal_get_client_guest_entitlement(
  '22222222-2222-4222-8222-222222222222',
  '55555555-5555-4555-8555-555555555555')), 120,
  'solicitações pendentes não liberam capacidade');
select ok(not has_function_privilege('authenticated',
  'public.portal_activate_client_guest_addon(uuid,uuid,uuid,uuid)', 'EXECUTE'),
  'contratante não pode ativar o próprio adicional');
select throws_ok(
  $test$select public.portal_activate_client_guest_addon(
    '88888888-8888-4888-8888-888888888888',
    '33333333-3333-4333-8333-333333333333',
    '55555555-5555-4555-8555-555555555555',
    (select addon_id from addon_30))$test$,
  '42501', 'not_authorized',
  'membro viewer não pode ativar adicional');

select lives_ok(
  $test$select public.portal_activate_client_guest_addon(
    '11111111-1111-4111-8111-111111111111',
    '33333333-3333-4333-8333-333333333333',
    '55555555-5555-4555-8555-555555555555',
    (select addon_id from addon_30))$test$,
  'equipe autorizada confirma e ativa o bloco contratado');

select is((select total_limit from public.portal_get_client_guest_entitlement(
  '22222222-2222-4222-8222-222222222222',
  '55555555-5555-4555-8555-555555555555')), 150,
  'ativação do bloco de 30 eleva o limite para 150');
select lives_ok(
  $$do $fill$
    declare i integer;
    begin
      for i in 121..150 loop
        perform 1 from public.portal_create_client_guest(
          '22222222-2222-4222-8222-222222222222',
          '55555555-5555-4555-8555-555555555555',
          'Convidado ' || i, null, null);
      end loop;
    end
  $fill$;$$,
  'cadastro prossegue até o novo limite de 150');
select throws_ok(
  $$select * from public.portal_create_client_guest(
    '22222222-2222-4222-8222-222222222222',
    '55555555-5555-4555-8555-555555555555',
    'Convidado 151', null, null)$$,
  'P0001', 'guest_limit_reached',
  '151º convidado é bloqueado sem novo adicional');


select lives_ok(
  $test$select public.portal_activate_client_guest_addon(
    '11111111-1111-4111-8111-111111111111',
    '33333333-3333-4333-8333-333333333333',
    '55555555-5555-4555-8555-555555555555',
    (select addon_id from addon_50))$test$,
  'equipe autorizada ativa também o bloco de 50');
select is((select total_limit from public.portal_get_client_guest_entitlement(
  '22222222-2222-4222-8222-222222222222',
  '55555555-5555-4555-8555-555555555555')), 200,
  'blocos ativos de 30 e 50 somam 80 ao limite inicial');
select lives_ok(
  $test$select public.portal_activate_client_guest_addon(
    '11111111-1111-4111-8111-111111111111',
    '33333333-3333-4333-8333-333333333333',
    '55555555-5555-4555-8555-555555555555',
    (select addon_id from addon_100))$test$,
  'equipe autorizada ativa também o bloco de 100');
select is((select total_limit from public.portal_get_client_guest_entitlement(
  '22222222-2222-4222-8222-222222222222',
  '55555555-5555-4555-8555-555555555555')), 300,
  'blocos ativos de 30, 50 e 100 somam 180 ao limite inicial');
select lives_ok(
  $test$select public.portal_activate_client_guest_addon(
    '11111111-1111-4111-8111-111111111111',
    '33333333-3333-4333-8333-333333333333',
    '55555555-5555-4555-8555-555555555555',
    (select addon_id from addon_500))$test$,
  'equipe autorizada ativa o adicional personalizado de 500');
select is((select total_limit from public.portal_get_client_guest_entitlement(
  '22222222-2222-4222-8222-222222222222',
  '55555555-5555-4555-8555-555555555555')), 800,
  'limite cumulativo final soma 100 contratados +20 bônus +680 adicionais');

select * from finish();
rollback;
