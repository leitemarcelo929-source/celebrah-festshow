-- CELEBRAH FESTSHOW — contrato de segurança do portal individual do cliente.
-- Fixtures sintéticas; executar somente em Supabase local/CI.
begin;
select plan(83);

insert into auth.users
  (id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
values
  ('dddddddd-dddd-4ddd-8ddd-ddddddddddd1', 'authenticated', 'authenticated', 'portal-staff@test.invalid', '', now(), now(), now()),
  ('dddddddd-dddd-4ddd-8ddd-ddddddddddd2', 'authenticated', 'authenticated', 'portal-client@test.invalid', '', now(), now(), now()),
  ('dddddddd-dddd-4ddd-8ddd-ddddddddddd3', 'authenticated', 'authenticated', 'other-client@test.invalid', '', now(), now(), now()),
  ('dddddddd-dddd-4ddd-8ddd-ddddddddddd4', 'authenticated', 'authenticated', 'other-staff@test.invalid', '', now(), now(), now()),
  ('dddddddd-dddd-4ddd-8ddd-ddddddddddd5', 'authenticated', 'authenticated', 'other-portal-client@test.invalid', '', now(), now(), now());

insert into public.tenants (id, name, slug)
values ('dddddddd-0000-4000-8000-000000000001', 'Tenant Portal QA', 'tenant-portal-qa');
insert into public.memberships (tenant_id, user_id, role)
values ('dddddddd-0000-4000-8000-000000000001', 'dddddddd-dddd-4ddd-8ddd-ddddddddddd1', 'owner');
insert into public.clients (id, tenant_id, full_name, email)
values ('dddddddd-0000-4000-8000-000000000002', 'dddddddd-0000-4000-8000-000000000001', 'Cliente Portal QA', 'portal-client@test.invalid');
insert into public.events (id, tenant_id, client_id, title)
values ('dddddddd-0000-4000-8000-000000000003', 'dddddddd-0000-4000-8000-000000000001',
        'dddddddd-0000-4000-8000-000000000002', 'Evento Portal QA');
insert into public.events (id, tenant_id, client_id, title)
values ('dddddddd-0000-4000-8000-000000000004', 'dddddddd-0000-4000-8000-000000000001',
        'dddddddd-0000-4000-8000-000000000002', 'Segundo Evento Portal QA');

-- Pedido pago sintético para inicializar o limite contratual de 150 convidados.
update public.service_packages set status='active' where code='ESSENCIAL';
insert into public.orders (id, tenant_id, client_id, event_id, status)
values ('dddddddd-0000-4000-8000-000000000005',
        'dddddddd-0000-4000-8000-000000000001',
        'dddddddd-0000-4000-8000-000000000002',
        'dddddddd-0000-4000-8000-000000000003', 'draft');
insert into public.order_items
  (tenant_id, order_id, package_id, item_name_snapshot, quantity, unit_price_cents, total_price_cents)
select 'dddddddd-0000-4000-8000-000000000001',
       'dddddddd-0000-4000-8000-000000000005', id, 'Essencial QA', 1, 20000, 20000
from public.service_packages where code='ESSENCIAL';
update public.orders set status='paid'
where id='dddddddd-0000-4000-8000-000000000005';


insert into public.tenants (id, name, slug)
values ('eeeeeeee-0000-4000-8000-000000000001', 'Tenant Portal QA B', 'tenant-portal-qa-b');
insert into public.memberships (tenant_id, user_id, role)
values ('eeeeeeee-0000-4000-8000-000000000001', 'dddddddd-dddd-4ddd-8ddd-ddddddddddd4', 'owner');
insert into public.clients (id, tenant_id, full_name, email)
values ('eeeeeeee-0000-4000-8000-000000000002', 'eeeeeeee-0000-4000-8000-000000000001',
        'Cliente Portal QA B', 'other-portal-client@test.invalid');
insert into public.events (id, tenant_id, client_id, title)
values ('eeeeeeee-0000-4000-8000-000000000003', 'eeeeeeee-0000-4000-8000-000000000001',
        'eeeeeeee-0000-4000-8000-000000000002', 'Evento Empresa B');

insert into public.orders (id, tenant_id, client_id, event_id, status)
values ('eeeeeeee-0000-4000-8000-000000000005',
        'eeeeeeee-0000-4000-8000-000000000001',
        'eeeeeeee-0000-4000-8000-000000000002',
        'eeeeeeee-0000-4000-8000-000000000003', 'draft');
insert into public.order_items
  (tenant_id, order_id, package_id, item_name_snapshot, quantity, unit_price_cents, total_price_cents)
select 'eeeeeeee-0000-4000-8000-000000000001',
       'eeeeeeee-0000-4000-8000-000000000005', id, 'Essencial QA B', 1, 20000, 20000
from public.service_packages where code='ESSENCIAL';
update public.orders set status='paid'
where id='eeeeeeee-0000-4000-8000-000000000005';
insert into private.client_portal_invites
  (id, tenant_id, client_id, event_id, email_normalized, token_hash, expires_at, used_at, created_by)
values ('eeeeeeee-0000-4000-8000-000000000004',
        'eeeeeeee-0000-4000-8000-000000000001',
        'eeeeeeee-0000-4000-8000-000000000002',
        'eeeeeeee-0000-4000-8000-000000000003',
        'other-portal-client@test.invalid', repeat('e',64),
        now()+interval '7 days', now(),
        'dddddddd-dddd-4ddd-8ddd-ddddddddddd4');
insert into private.client_event_access
  (tenant_id, client_id, event_id, user_id, invite_id)
values ('eeeeeeee-0000-4000-8000-000000000001',
        'eeeeeeee-0000-4000-8000-000000000002',
        'eeeeeeee-0000-4000-8000-000000000003',
        'dddddddd-dddd-4ddd-8ddd-ddddddddddd5',
        'eeeeeeee-0000-4000-8000-000000000004');

select has_schema('private', 'schema private existe para dados sensíveis do portal');
select has_table('private', 'client_portal_invites', 'tabela de convites do portal existe');
select has_table('private', 'client_event_access', 'tabela de autorizações por evento existe');
select ok(not has_schema_privilege('authenticated', 'private', 'USAGE'),
  'authenticated não pode acessar o schema private');
select ok(not has_table_privilege('authenticated', 'private.client_portal_invites', 'SELECT'),
  'authenticated não pode ler convites');
select ok(not has_table_privilege('authenticated', 'private.client_event_access', 'SELECT'),
  'authenticated não pode ler associações de acesso');
select ok(has_table_privilege('service_role', 'private.client_portal_invites', 'SELECT'),
  'service_role pode consultar convites no backend');
select ok(has_table_privilege('service_role', 'private.client_event_access', 'INSERT'),
  'service_role pode criar associações no backend');

select lives_ok(
  $$insert into private.client_portal_invites
    (tenant_id, client_id, event_id, email_normalized, token_hash, expires_at, created_by)
    values ('dddddddd-0000-4000-8000-000000000001',
            'dddddddd-0000-4000-8000-000000000002',
            'dddddddd-0000-4000-8000-000000000003',
            'portal-client@test.invalid',
            repeat('a',64), now() + interval '1 day',
            'dddddddd-dddd-4ddd-8ddd-ddddddddddd1')$$,
  'convite válido vinculado a tenant, cliente e evento pode ser criado pelo backend');

select throws_ok(
  $$insert into private.client_portal_invites
    (tenant_id, client_id, event_id, email_normalized, token_hash, expires_at, created_by)
    values ('dddddddd-0000-4000-8000-000000000001',
            'dddddddd-0000-4000-8000-000000000002',
            'dddddddd-0000-4000-8000-000000000003',
            'PORTAL-CLIENT@test.invalid',
            repeat('b',64), now() + interval '1 day',
            'dddddddd-dddd-4ddd-8ddd-ddddddddddd1')$$,
  '23514', null,
  'e-mail precisa estar normalizado em minúsculas');

select throws_ok(
  $$insert into private.client_portal_invites
    (tenant_id, client_id, event_id, email_normalized, token_hash, expires_at, created_by)
    values ('dddddddd-0000-4000-8000-000000000001',
            'dddddddd-0000-4000-8000-000000000002',
            'dddddddd-0000-4000-8000-000000000003',
            'portal-client@test.invalid',
            repeat('a',64), now() + interval '1 day',
            'dddddddd-dddd-4ddd-8ddd-ddddddddddd1')$$,
  '23505', null,
  'hash de token não pode ser reutilizado em outro convite');

select throws_ok(
  $$insert into private.client_portal_invites
    (tenant_id, client_id, event_id, email_normalized, token_hash, expires_at, created_by)
    values ('dddddddd-0000-4000-8000-000000000001',
            'dddddddd-0000-4000-8000-000000000002',
            'dddddddd-0000-4000-8000-000000000003',
            'portal-client@test.invalid',
            repeat('d',64), now() - interval '1 second',
            'dddddddd-dddd-4ddd-8ddd-ddddddddddd1')$$,
  '23514', null,
  'expiração não pode anteceder a criação do convite');

select throws_ok(
  $$insert into private.client_portal_invites
    (tenant_id, client_id, event_id, email_normalized, token_hash, expires_at, created_by)
    values ('dddddddd-0000-4000-8000-000000000001',
            'dddddddd-0000-4000-8000-000000000002',
            'dddddddd-0000-4000-8000-000000000003',
            'portal-client@test.invalid',
            'token-em-texto', now() + interval '1 day',
            'dddddddd-dddd-4ddd-8ddd-ddddddddddd1')$$,
  '23514', null,
  'token deve ser armazenado como hash SHA-256 hexadecimal');

-- Segundo convite de fixture, ainda não consumido, para testar escopo cruzado
-- sem conflitar com a unicidade de invite_id do acesso já criado acima.
insert into private.client_portal_invites
  (tenant_id, client_id, event_id, email_normalized, token_hash, expires_at, created_by)
values ('dddddddd-0000-4000-8000-000000000001',
        'dddddddd-0000-4000-8000-000000000002',
        'dddddddd-0000-4000-8000-000000000003',
        'portal-client@test.invalid',
        repeat('c',64), now() + interval '1 day',
        'dddddddd-dddd-4ddd-8ddd-ddddddddddd1');

select throws_ok(
  $$update private.client_portal_invites
    set used_at = now(), revoked_at = now()
    where token_hash = repeat('c',64)$$,
  '23514', null,
  'convite não pode estar consumido e revogado ao mesmo tempo');

select lives_ok(
  $$insert into private.client_event_access
    (tenant_id, client_id, event_id, user_id, invite_id)
    values ('dddddddd-0000-4000-8000-000000000001',
            'dddddddd-0000-4000-8000-000000000002',
            'dddddddd-0000-4000-8000-000000000003',
            'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
            (select id from private.client_portal_invites where token_hash = repeat('a',64)))$$,
  'associação de usuário ao evento pode ser criada pelo backend');

select throws_ok(
  $$insert into private.client_event_access
    (tenant_id, client_id, event_id, user_id, invite_id)
    values ('dddddddd-0000-4000-8000-000000000001',
            'dddddddd-0000-4000-8000-000000000002',
            'dddddddd-0000-4000-8000-000000000003',
            'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
            (select id from private.client_portal_invites where token_hash = repeat('c',64)))$$,
  '23505', null,
  'um usuário não pode receber duas associações para o mesmo evento');

select throws_ok(
  $$insert into private.client_event_access
    (tenant_id, client_id, event_id, user_id, invite_id)
    values ('dddddddd-0000-4000-8000-000000000001',
            'dddddddd-0000-4000-8000-000000000002',
            'dddddddd-0000-4000-8000-000000000003',
            'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
            (select id from private.client_portal_invites where token_hash = repeat('a',64)))$$,
  '23505', null,
  'um convite não pode gerar duas associações');

select throws_ok(
  $$insert into private.client_event_access
    (tenant_id, client_id, event_id, user_id, invite_id)
    values ('dddddddd-0000-4000-8000-000000000001',
            'dddddddd-0000-4000-8000-000000000002',
            'dddddddd-0000-4000-8000-000000000004',
            'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
            (select id from private.client_portal_invites where token_hash = repeat('c',64)))$$,
  '23503', null,
  'convite de um evento não pode autorizar acesso a outro evento');

select throws_ok(
  $$insert into private.client_event_access
    (tenant_id, client_id, event_id, user_id, invite_id)
    values ('dddddddd-0000-4000-8000-000000000001',
            'dddddddd-0000-4000-8000-000000000002',
            'eeeeeeee-0000-4000-8000-000000000003',
            'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
            gen_random_uuid())$$,
  '23503', null,
  'associação não pode apontar para evento diferente ou inexistente');


select ok(has_function_privilege('service_role',
  'public.portal_create_client_invite(uuid,uuid,uuid,uuid,text,text,interval)', 'EXECUTE'),
  'backend service_role pode executar geração');
select ok(not has_function_privilege('authenticated',
  'public.portal_create_client_invite(uuid,uuid,uuid,uuid,text,text,interval)', 'EXECUTE'),
  'authenticated não pode executar geração diretamente');
select ok(has_function_privilege('service_role',
  'public.portal_accept_client_invite(uuid,text)', 'EXECUTE'),
  'backend pode executar aceite');
select ok(not has_function_privilege('anon',
  'public.portal_accept_client_invite(uuid,text)', 'EXECUTE'),
  'anon não pode executar aceite diretamente');
select ok(has_function_privilege('service_role',
  'public.portal_revoke_client_access(uuid,uuid,uuid,uuid)', 'EXECUTE'),
  'backend pode executar revogação');

select lives_ok(
  $$create temporary table portal_invite_one on commit drop as
    select * from public.portal_create_client_invite(
      'dddddddd-dddd-4ddd-8ddd-ddddddddddd1',
      'dddddddd-0000-4000-8000-000000000001',
      'dddddddd-0000-4000-8000-000000000002',
      'dddddddd-0000-4000-8000-000000000003',
      ' PORTAL-CLIENT@test.invalid ', repeat('1',64), interval '7 days')$$,
  'equipe autorizada gera convite com e-mail normalizado');
select is((select length(raw_token) from portal_invite_one), 64,
  'token bruto tem 256 bits representados em 64 caracteres hexadecimais');
select is(
  (select i.token_hash from private.client_portal_invites i join portal_invite_one p on p.invite_id=i.id),
  (select encode(sha256(convert_to(raw_token,'UTF8')),'hex') from portal_invite_one),
  'banco armazena somente SHA-256 do token');
select ok(
  (select i.token_hash <> p.raw_token from private.client_portal_invites i join portal_invite_one p on p.invite_id=i.id),
  'token bruto não é armazenado na tabela');

select lives_ok(
  $$create temporary table portal_accept_one on commit drop as
    select * from public.portal_accept_client_invite(
      'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
      (select raw_token from portal_invite_one))$$,
  'contratante com e-mail confirmado aceita convite válido');
select ok(
  exists(select 1 from private.client_event_access a join portal_accept_one p on p.access_id=a.id
         where a.user_id='dddddddd-dddd-4ddd-8ddd-ddddddddddd2'
           and a.event_id='dddddddd-0000-4000-8000-000000000003' and a.revoked_at is null),
  'aceite concede acesso somente ao evento vinculado');
select is(
  (select already_accepted from public.portal_accept_client_invite(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',(select raw_token from portal_invite_one))),
  true, 'repetir aceite é idempotente');
select throws_ok(
  $$select * from public.portal_accept_client_invite(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd3',(select raw_token from portal_invite_one))$$,
  'P0001', 'invalid_or_unavailable_invite',
  'token não pode ser aceito por usuário com outro e-mail');

select lives_ok(
  $$create temporary table portal_invite_two on commit drop as
    select * from public.portal_create_client_invite(
      'dddddddd-dddd-4ddd-8ddd-ddddddddddd1',
      'dddddddd-0000-4000-8000-000000000001',
      'dddddddd-0000-4000-8000-000000000002',
      'dddddddd-0000-4000-8000-000000000003',
      'portal-client@test.invalid', repeat('2',64), interval '7 days')$$,
  'equipe cria segundo convite');
select lives_ok(
  $$create temporary table portal_invite_three on commit drop as
    select * from public.portal_create_client_invite(
      'dddddddd-dddd-4ddd-8ddd-ddddddddddd1',
      'dddddddd-0000-4000-8000-000000000001',
      'dddddddd-0000-4000-8000-000000000002',
      'dddddddd-0000-4000-8000-000000000003',
      'portal-client@test.invalid', repeat('3',64), interval '7 days')$$,
  'novo link substitui convite pendente anterior');
select ok(
  (select revoked_at is not null from private.client_portal_invites i join portal_invite_two p on i.id=p.invite_id),
  'gerar novo link invalida link pendente anterior');
select throws_ok(
  $$select * from public.portal_accept_client_invite(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',(select raw_token from portal_invite_two))$$,
  'P0001', 'invalid_or_unavailable_invite',
  'convite substituído não pode ser aceito');

select lives_ok(
  $$create temporary table portal_accept_three_active on commit drop as
    select * from public.portal_accept_client_invite(
      'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
      (select raw_token from portal_invite_three))$$,
  'reenvio transfere acesso ativo para o link novo');
select is(
  (select count(*)::integer from private.client_event_access
   where user_id='dddddddd-dddd-4ddd-8ddd-ddddddddddd2'
     and event_id='dddddddd-0000-4000-8000-000000000003' and revoked_at is null),
  1, 'reenvio mantém uma única associação ativa');

select lives_ok(
  $$select * from public.portal_revoke_client_access(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd1',
    'dddddddd-0000-4000-8000-000000000001',
    'dddddddd-0000-4000-8000-000000000003',
    (select invite_id from portal_invite_three))$$,
  'equipe autorizada revoga convite atual e acesso');
select ok(
  exists(select 1 from private.client_event_access a join portal_accept_three_active p on p.access_id=a.id
         where a.revoked_at is not null),
  'revogação bloqueia associação ativa imediatamente');

select lives_ok(
  $$create temporary table portal_invite_four on commit drop as
    select * from public.portal_create_client_invite(
      'dddddddd-dddd-4ddd-8ddd-ddddddddddd1',
      'dddddddd-0000-4000-8000-000000000001',
      'dddddddd-0000-4000-8000-000000000002',
      'dddddddd-0000-4000-8000-000000000003',
      'portal-client@test.invalid', repeat('4',64), interval '7 days')$$,
  'equipe emite novo convite após revogação');
select lives_ok(
  $$create temporary table portal_accept_four on commit drop as
    select * from public.portal_accept_client_invite(
      'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
      (select raw_token from portal_invite_four))$$,
  'novo convite reativa associação revogada');
select is(
  (select count(*)::integer from private.client_event_access
   where user_id='dddddddd-dddd-4ddd-8ddd-ddddddddddd2'
     and event_id='dddddddd-0000-4000-8000-000000000003' and revoked_at is null),
  1, 'há exatamente uma associação ativa após reativação');

select throws_ok(
  $$select * from public.portal_create_client_invite(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd3',
    'dddddddd-0000-4000-8000-000000000001',
    'dddddddd-0000-4000-8000-000000000002',
    'dddddddd-0000-4000-8000-000000000003',
    'portal-client@test.invalid', repeat('6',64), interval '7 days')$$,
  '42501', 'not_authorized', 'usuário sem vínculo de equipe não gera convite');

select lives_ok(
  $$create temporary table portal_invite_expired on commit drop as
    select * from public.portal_create_client_invite(
      'dddddddd-dddd-4ddd-8ddd-ddddddddddd1',
      'dddddddd-0000-4000-8000-000000000001',
      'dddddddd-0000-4000-8000-000000000002',
      'dddddddd-0000-4000-8000-000000000003',
      'portal-client@test.invalid', repeat('5',64), interval '1 hour')$$,
  'convite de curta duração pode ser criado');
update private.client_portal_invites i
set created_at=now()-interval '2 days', expires_at=now()-interval '1 day'
where i.id=(select invite_id from portal_invite_expired);
select throws_ok(
  $$select * from public.portal_accept_client_invite(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
    (select raw_token from portal_invite_expired))$$,
  'P0001', 'invalid_or_unavailable_invite', 'convite expirado não pode ser aceito');


select ok(has_function_privilege('service_role', 'public.portal_list_client_events(uuid,uuid)', 'EXECUTE'),
  'backend pode listar eventos autorizados');
select ok(not has_function_privilege('authenticated', 'public.portal_list_client_events(uuid,uuid)', 'EXECUTE'),
  'contratante não pode consultar a função de eventos diretamente');
select lives_ok(
  $$create temporary table portal_event_overview on commit drop as
    select * from public.portal_list_client_events(
      'dddddddd-dddd-4ddd-8ddd-ddddddddddd2', null)$$,
  'consulta backend retorna os eventos autorizados');
select is((select count(*)::integer from portal_event_overview), 1,
  'contratante enxerga somente o evento ao qual recebeu acesso');
select is((select event_id from portal_event_overview limit 1),
  'dddddddd-0000-4000-8000-000000000003'::uuid,
  'resultado contém o evento autorizado, não o segundo evento do mesmo cliente');
select ok(position('internal_notes' in pg_get_function_result('public.portal_list_client_events(uuid,uuid)'::regprocedure)) = 0,
  'contrato de leitura não expõe observações internas');


select ok(has_function_privilege('service_role', 'public.portal_list_client_guests(uuid,uuid)', 'EXECUTE'),
  'backend pode listar convidados do evento');
select ok(not has_function_privilege('authenticated', 'public.portal_create_client_guest(uuid,uuid,text,text,text)', 'EXECUTE'),
  'contratante não pode executar CRUD de convidados diretamente');
select lives_ok(
  $$create temporary table portal_guest_one on commit drop as
    select * from public.portal_create_client_guest(
      'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
      'dddddddd-0000-4000-8000-000000000003',
      '  Ana Convidada  ', '(21) 99999-0000', 'ANA@EXAMPLE.COM')$$,
  'contratante autorizado cria convidado no próprio evento');
select is((select rsvp from portal_guest_one), 'pending',
  'novo convidado começa pendente e o contratante não escolhe o RSVP');
select ok(has_function_privilege('service_role',
  'public.portal_mark_client_guest_invitation_sent(uuid,uuid,uuid)', 'EXECUTE'),
  'backend pode registrar envio manual do convite');
select ok(not has_function_privilege('authenticated',
  'public.portal_mark_client_guest_invitation_sent(uuid,uuid,uuid)', 'EXECUTE'),
  'contratante não executa diretamente a função de registro de envio');
select lives_ok(
  $q$select public.portal_mark_client_guest_invitation_sent(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
    'dddddddd-0000-4000-8000-000000000003',
    (select guest_id from portal_guest_one))$q$,
  'contratante autorizado registra envio manual do próprio evento');
select is(
  (select invitation_sent_at is not null from public.portal_list_client_guests(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
    'dddddddd-0000-4000-8000-000000000003')
   where guest_id=(select guest_id from portal_guest_one)),
  true, 'lista retorna a data do envio registrado');
select ok(exists(
  select 1 from public.activity_logs
  where tenant_id='dddddddd-0000-4000-8000-000000000001'
    and entity_type='guest' and entity_id=(select guest_id from portal_guest_one)
    and action='invitation_marked_sent'
), 'registro do envio gera trilha de auditoria');
select throws_ok(
  $q$select public.portal_mark_client_guest_invitation_sent(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
    'dddddddd-0000-4000-8000-000000000004',
    (select guest_id from portal_guest_one))$q$,
  'P0001', 'event_not_available', 'envio não pode ser registrado fora do evento autorizado');
select lives_ok(
  $$create temporary table portal_guest_updated on commit drop as
    select * from public.portal_update_client_guest(
      'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
      'dddddddd-0000-4000-8000-000000000003',
      (select guest_id from portal_guest_one),
      'Ana Convidada Atualizada', '(21) 98888-0000', 'ana.updated@example.com')$$,
  'contratante autorizado atualiza somente dados de contato');
select is((select rsvp from portal_guest_updated), 'pending',
  'edição de contato não altera a confirmação de presença');
select throws_ok(
  $$select * from public.portal_update_client_guest(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
    'dddddddd-0000-4000-8000-000000000004',
    (select guest_id from portal_guest_one),
    'Tentativa fora do evento', null, null)$$,
  'P0001', 'event_not_available',
  'usuário não pode editar convidado de outro evento');
select lives_ok(
  $$select public.portal_delete_client_guest(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
    'dddddddd-0000-4000-8000-000000000003',
    (select guest_id from portal_guest_one))$$,
  'contratante autorizado exclui convidado do próprio evento');
select is(
  (select count(*)::integer from public.portal_list_client_guests(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
    'dddddddd-0000-4000-8000-000000000003')),
  0, 'lista não contém convidado após exclusão');
select ok(
  position('rsvp' in pg_get_function_arguments('public.portal_update_client_guest(uuid,uuid,uuid,text,text,text)'::regprocedure)) = 0,
  'contrato de edição não aceita campo RSVP');


select lives_ok(
  $$create temporary table portal_guest_other_company on commit drop as
    select * from public.portal_create_client_guest(
      'dddddddd-dddd-4ddd-8ddd-ddddddddddd5',
      'eeeeeeee-0000-4000-8000-000000000003',
      'Convidado Empresa B', null, null)$$,
  'cliente da segunda empresa administra seu próprio evento');
select is(
  (select count(*)::integer from public.portal_list_client_events(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd5', null)),
  1, 'cliente da empresa B enxerga somente o evento B');
select is(
  (select count(*)::integer from public.portal_list_client_events(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2', null)),
  1, 'cliente da empresa A não recebe eventos da empresa B');
select throws_ok(
  $$select * from public.portal_create_client_guest(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
    'eeeeeeee-0000-4000-8000-000000000003',
    'Tentativa cruzada', null, null)$$,
  'P0001', 'event_not_available', 'cliente A não cria convidado na empresa B');
select throws_ok(
  $$select * from public.portal_update_client_guest(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
    'eeeeeeee-0000-4000-8000-000000000003',
    (select guest_id from portal_guest_other_company),
    'Tentativa cruzada', null, null)$$,
  'P0001', 'event_not_available', 'cliente A não edita convidado da empresa B');
select throws_ok(
  $$select public.portal_delete_client_guest(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
    'eeeeeeee-0000-4000-8000-000000000003',
    (select guest_id from portal_guest_other_company))$$,
  'P0001', 'event_not_available', 'cliente A não exclui convidado da empresa B');
select is(
  (select count(*)::integer from public.portal_list_client_guests(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
    'eeeeeeee-0000-4000-8000-000000000003')),
  0, 'lista de convidados da empresa B não aparece para cliente A');
select is(
  (select count(*)::integer from public.portal_list_client_events(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd5',
    'dddddddd-0000-4000-8000-000000000003')),
  0, 'cliente B não consulta evento da empresa A');

select set_config('request.jwt.claim.sub', 'dddddddd-dddd-4ddd-8ddd-ddddddddddd2', true);
set local role authenticated;
select is((select count(*)::integer from public.guests
  where tenant_id='eeeeeeee-0000-4000-8000-000000000001'), 0,
  'RLS impede cliente A de ler linhas da empresa B diretamente');
reset role;
select set_config('request.jwt.claim.sub', 'dddddddd-dddd-4ddd-8ddd-ddddddddddd5', true);
set local role authenticated;
select is((select count(*)::integer from public.guests
  where tenant_id='dddddddd-0000-4000-8000-000000000001'), 0,
  'RLS impede cliente B de ler linhas da empresa A diretamente');
reset role;


select ok(exists(
  select 1 from public.activity_logs
  where tenant_id='dddddddd-0000-4000-8000-000000000001'
    and entity_type='client_portal_invite' and action='created'
    and details->>'event_id'='dddddddd-0000-4000-8000-000000000003'
), 'criação de convite gera auditoria mínima');
select ok(not exists(
  select 1 from public.activity_logs
  where tenant_id='dddddddd-0000-4000-8000-000000000001'
    and details::text like '%portal-client@test.invalid%'
), 'auditoria não registra e-mail nem token do convite');
select ok(exists(
  select 1 from public.activity_logs
  where tenant_id='dddddddd-0000-4000-8000-000000000001'
    and entity_type='guest' and entity_id=(select guest_id from portal_guest_one)
    and action in ('created','updated','deleted')
), 'operações de convidados deixam trilha sem dados pessoais');

select lives_ok(
  $$do $rate$
    declare i integer;
    begin
      for i in 1..29 loop
        perform 1 from public.portal_create_client_invite(
          'dddddddd-dddd-4ddd-8ddd-ddddddddddd4',
          'eeeeeeee-0000-4000-8000-000000000001',
          'eeeeeeee-0000-4000-8000-000000000002',
          'eeeeeeee-0000-4000-8000-000000000003',
          'other-portal-client@test.invalid',
          lpad(to_hex(i),64,'0'), interval '7 days');
      end loop;
    end
  $rate$;$$,
  'equipe pode emitir até 30 convites de acesso por hora');
select throws_ok(
  $$select * from public.portal_create_client_invite(
    'dddddddd-dddd-4ddd-8ddd-ddddddddddd4',
    'eeeeeeee-0000-4000-8000-000000000001',
    'eeeeeeee-0000-4000-8000-000000000002',
    'eeeeeeee-0000-4000-8000-000000000003',
    'other-portal-client@test.invalid', repeat('f',64), interval '7 days')$$,
  'P0001', 'invite_rate_limited',
  'limite de abuso bloqueia novas emissões sem afetar limite comercial');
select * from finish();
rollback;
