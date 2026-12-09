-- CELEBRAH FESTSHOW — testes do provisionamento atômico e isolamento do schema privado.
-- Executar somente em Supabase local descartável: supabase test db.
-- Fixtures sintéticas; toda a transação é revertida ao final.

begin;

select plan(12);

insert into auth.users
  (id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
values
  ('cccccccc-cccc-4ccc-8ccc-ccccccccccc1', 'authenticated', 'authenticated', 'provision-owner@test.invalid', '', now(), now(), now()),
  ('cccccccc-cccc-4ccc-8ccc-ccccccccccc2', 'authenticated', 'authenticated', 'provision-other@test.invalid', '', now(), now(), now());

select ok(
  has_schema_privilege('authenticated', 'private', 'USAGE'),
  'usuários autenticados têm uso do schema interno para o fluxo controlado'
);

select ok(
  not has_schema_privilege('anon', 'private', 'USAGE'),
  'usuários anônimos não têm acesso ao schema interno'
);

select ok(
  has_function_privilege('authenticated', 'private.provision_tenant(text,text)', 'EXECUTE'),
  'o papel authenticated pode executar a função interna'
);

select ok(
  not has_function_privilege('anon', 'private.provision_tenant(text,text)', 'EXECUTE'),
  'anon não tem privilégio EXECUTE na função interna'
);

-- O sujeito autenticado é a única origem da identidade e do papel inicial.
set local role authenticated;
select set_config('request.jwt.claim.sub', 'cccccccc-cccc-4ccc-8ccc-ccccccccccc1', true);

select is(
  (select assigned_role::text from private.provision_tenant('CELEBRAH QA', 'celebrah-qa')),
  'owner',
  'o primeiro vínculo é sempre owner'
);

select is(
  (select count(*)::int from public.tenants where slug = 'celebrah-qa'),
  1,
  'um tenant é criado com o slug normalizado'
);

select is(
  (select count(*)::int from public.memberships m
   join public.tenants t on t.id = m.tenant_id
   where t.slug = 'celebrah-qa'
     and m.user_id = 'cccccccc-cccc-4ccc-8ccc-ccccccccccc1'),
  1,
  'exatamente um membership é criado para o usuário autenticado'
);

select is(
  (select m.role::text from public.memberships m
   join public.tenants t on t.id = m.tenant_id
   where t.slug = 'celebrah-qa'),
  'owner',
  'o papel não pode ser escolhido pelo cliente'
);

select is(
  (select count(*)::int from public.activity_logs l
   join public.tenants t on t.id = l.tenant_id
   where t.slug = 'celebrah-qa'
     and l.actor_user_id = 'cccccccc-cccc-4ccc-8ccc-ccccccccccc1'
     and l.action = 'tenant.provisioned'),
  1,
  'a auditoria registra o ator autenticado e a ação'
);

select is(
  (select count(*)::int from public.activity_logs l
   join public.tenants t on t.id = l.tenant_id
   where t.slug = 'celebrah-qa'
     and l.details ->> 'initial_role' = 'owner'),
  1,
  'a auditoria registra o papel inicial necessário'
);

select throws_ok(
  $$select * from private.provision_tenant('X', 'nome-invalido')$$,
  '22023',
  null,
  'nome fora do limite é rejeitado'
);

select throws_ok(
  $$select * from private.provision_tenant('Outra Empresa', 'celebrah-qa')$$,
  '23505',
  null,
  'slug duplicado é rejeitado sem criar outro tenant'
);

reset role;

-- Outro usuário não pode consultar o tenant recém-criado.
set local role authenticated;
select set_config('request.jwt.claim.sub', 'cccccccc-cccc-4ccc-8ccc-ccccccccccc2', true);
select is(
  (select count(*)::int from public.tenants where slug = 'celebrah-qa'),
  0,
  'um usuário de fora não enxerga o tenant provisionado'
);
reset role;

select * from finish();
rollback;
