-- CELEBRAH FESTSHOW — testes comportamentais iniciais de RLS multiempresa.
-- Executar somente no Supabase LOCAL, após aplicar todas as migrations:
--   supabase test db
-- Fixtures são sintéticas e a transação é revertida ao final.

begin;

select plan(20);

-- Usuários e dados de teste criados como papel de teste privilegiado.
insert into auth.users
  (id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
values
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1', 'authenticated', 'authenticated', 'owner-a@test.invalid', '', now(), now(), now()),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2', 'authenticated', 'authenticated', 'operator-a@test.invalid', '', now(), now(), now()),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa3', 'authenticated', 'authenticated', 'viewer-a@test.invalid', '', now(), now(), now()),
  ('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa4', 'authenticated', 'authenticated', 'admin-a@test.invalid', '', now(), now(), now()),
  ('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1', 'authenticated', 'authenticated', 'owner-b@test.invalid', '', now(), now(), now());

insert into public.tenants (id, name, slug) values
  ('11111111-1111-4111-8111-111111111111', 'Tenant A QA', 'tenant-a-qa'),
  ('22222222-2222-4222-8222-222222222222', 'Tenant B QA', 'tenant-b-qa');

insert into public.memberships (tenant_id, user_id, role) values
  ('11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1', 'owner'),
  ('11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2', 'operator'),
  ('11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa3', 'viewer'),
  ('11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa4', 'admin'),
  ('22222222-2222-4222-8222-222222222222', 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1', 'owner');

insert into public.clients (id, tenant_id, full_name) values
  ('aaaaaaaa-0000-4000-8000-000000000001', '11111111-1111-4111-8111-111111111111', 'Cliente A'),
  ('bbbbbbbb-0000-4000-8000-000000000001', '22222222-2222-4222-8222-222222222222', 'Cliente B');

insert into public.activity_logs (tenant_id, actor_user_id, entity_type, action) values
  ('11111111-1111-4111-8111-111111111111', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1', 'qa', 'fixture');

-- Owner A: vê somente dados do tenant A e seu vínculo.
set local role authenticated;
select set_config('request.jwt.claim.sub', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1', true);
select is((select count(*)::int from public.clients), 1, 'owner A só vê clientes do tenant A');
select is((select count(*)::int from public.memberships), 1, 'owner A só vê seu próprio membership');
select is((select count(*)::int from public.activity_logs), 1, 'owner A pode consultar auditoria do próprio tenant');
select throws_ok(
  $$insert into public.clients (tenant_id, full_name)
    values ('22222222-2222-4222-8222-222222222222', 'Tentativa cross-tenant')$$,
  '42501',
  null,
  'owner A não pode inserir cliente no tenant B'
);
reset role;

-- Operator A: vê os dados do tenant, mas não a auditoria.
set local role authenticated;
select set_config('request.jwt.claim.sub', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2', true);
select is((select count(*)::int from public.clients), 1, 'operator A vê clientes do tenant A');
select is((select count(*)::int from public.activity_logs), 0, 'operator A não consulta activity_logs');
select lives_ok(
  $$insert into public.clients (tenant_id, full_name)
    values ('11111111-1111-4111-8111-111111111111', 'Cliente criado pelo operator')$$,
  'operator A pode inserir cliente no próprio tenant'
);
reset role;

-- Viewer A: leitura permitida, escrita negada.
set local role authenticated;
select set_config('request.jwt.claim.sub', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa3', true);
select is((select count(*)::int from public.clients), 2, 'viewer A vê somente o cliente do tenant A, incluindo o inserido pelo operator');
select throws_ok(
  $$insert into public.clients (tenant_id, full_name)
    values ('11111111-1111-4111-8111-111111111111', 'Tentativa viewer')$$,
  '42501',
  null,
  'viewer não pode inserir cliente'
);
reset role;

-- Admin A: pode operar e consultar auditoria do tenant, sem acesso ao tenant B.
set local role authenticated;
select set_config('request.jwt.claim.sub', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa4', true);
select is((select count(*)::int from public.activity_logs), 1, 'admin A pode consultar auditoria do próprio tenant');
select lives_ok(
  $$insert into public.clients (tenant_id, full_name)
    values ('11111111-1111-4111-8111-111111111111', 'Cliente criado pelo admin')$$,
  'admin A pode inserir cliente no próprio tenant'
);
select lives_ok(
  $$update public.clients set full_name = 'Cliente A atualizado'
    where id = 'aaaaaaaa-0000-4000-8000-000000000001'$$,
  'admin A pode atualizar cliente do próprio tenant'
);
select throws_ok(
  $$update public.clients set tenant_id = '22222222-2222-4222-8222-222222222222'
    where id = 'aaaaaaaa-0000-4000-8000-000000000001'$$,
  '42501',
  null,
  'admin A não pode mover registro para tenant B'
);
reset role;

-- Owner B: isolamento contra tenant A.
set local role authenticated;
select set_config('request.jwt.claim.sub', 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1', true);
select is((select count(*)::int from public.clients), 1, 'owner B não vê clientes do tenant A');
select is((select count(*)::int from public.memberships), 1, 'owner B só vê seu próprio membership');
reset role;

-- Mesmo usuário autenticado não pode escrever memberships diretamente.
set local role authenticated;
select set_config('request.jwt.claim.sub', 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1', true);
select throws_ok(
  'insert into public.memberships (tenant_id, user_id, role) values (''11111111-1111-4111-8111-111111111111'', ''aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1'', ''owner'')',
  '42501',
  null,
  'owner não altera memberships diretamente pelo cliente'
);
select throws_ok(
  'update public.memberships set role = ''admin'' where tenant_id = ''11111111-1111-4111-8111-111111111111'' and user_id = ''aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1''',
  '42501',
  null,
  'owner não pode atualizar membership diretamente pelo cliente'
);
select is(
  (select role::text from public.memberships
   where tenant_id = '11111111-1111-4111-8111-111111111111'
     and user_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1'),
  'owner',
  'papel do membership permanece inalterado'
);
select throws_ok(
  'delete from public.memberships where tenant_id = ''11111111-1111-4111-8111-111111111111'' and user_id = ''aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1''',
  '42501',
  null,
  'owner não pode excluir membership diretamente pelo cliente'
);
select is(
  (select count(*)::int from public.memberships
   where tenant_id = '11111111-1111-4111-8111-111111111111'
     and user_id = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1'),
  1,
  'membership permanece existente'
);
reset role;

select * from finish();
rollback;
