-- CELEBRAH FESTSHOW — contrato de segurança do portal individual do cliente.
-- Fixtures sintéticas; executar somente em Supabase local/CI.
begin;
select plan(19);

insert into auth.users
  (id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
values
  ('dddddddd-dddd-4ddd-8ddd-ddddddddddd1', 'authenticated', 'authenticated', 'portal-staff@test.invalid', '', now(), now(), now()),
  ('dddddddd-dddd-4ddd-8ddd-ddddddddddd2', 'authenticated', 'authenticated', 'portal-client@test.invalid', '', now(), now(), now());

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
  $$$insert into private.client_portal_invites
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
  $$$insert into private.client_portal_invites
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
  $$$insert into private.client_event_access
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
  $$$insert into private.client_event_access
    (tenant_id, client_id, event_id, user_id, invite_id)
    values ('dddddddd-0000-4000-8000-000000000001',
            'dddddddd-0000-4000-8000-000000000002',
            'dddddddd-0000-4000-8000-000000000004',
            'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
            (select id from private.client_portal_invites where token_hash = repeat('c',64)))$$,
  '23503', null,
  'convite de um evento não pode autorizar acesso a outro evento');

select throws_ok(
  $$$insert into private.client_event_access
    (tenant_id, client_id, event_id, user_id, invite_id)
    values ('dddddddd-0000-4000-8000-000000000001',
            'dddddddd-0000-4000-8000-000000000002',
            'eeeeeeee-0000-4000-8000-000000000003',
            'dddddddd-dddd-4ddd-8ddd-ddddddddddd2',
            gen_random_uuid())$$,
  '23503', null,
  'associação não pode apontar para evento diferente ou inexistente');

select * from finish();
rollback;
