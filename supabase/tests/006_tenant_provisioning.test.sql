-- CELEBRAH FESTSHOW — testes do provisionamento atômico.
-- Executar somente em Supabase local descartável, com supabase test db.

begin;
select plan(12);

select has_function(
  'public', 'provision_tenant_secure', array['uuid','text','text'],
  'função de provisionamento existe'
);

select ok(
  not has_function_privilege('anon', 'public.provision_tenant_secure(uuid,text,text)', 'EXECUTE'),
  'anon não pode executar o provisionamento'
);

select ok(
  not has_function_privilege('authenticated', 'public.provision_tenant_secure(uuid,text,text)', 'EXECUTE'),
  'authenticated não pode chamar o RPC privilegiado diretamente'
);

select ok(
  has_function_privilege('service_role', 'public.provision_tenant_secure(uuid,text,text)', 'EXECUTE'),
  'service_role pode executar o RPC interno'
);

insert into auth.users (id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
values (
  '66666666-6666-4666-8666-666666666666',
  'authenticated', 'authenticated', 'qa-provisioning@example.invalid', '',
  now(), '{}'::jsonb, '{}'::jsonb, now(), now()
);

set local role service_role;
select public.provision_tenant_secure(
  '66666666-6666-4666-8666-666666666666',
  'Empresa QA',
  'empresa-qa'
);
reset role;

select is(
  (select count(*)::int from public.tenants where slug = 'empresa-qa'),
  1,
  'cria exatamente uma empresa'
);

select is(
  (select count(*)::int from public.memberships m
   join public.tenants t on t.id = m.tenant_id
   where t.slug = 'empresa-qa'
     and m.user_id = '66666666-6666-4666-8666-666666666666'
     and m.role = 'owner'),
  1,
  'cria exatamente um vínculo owner para o usuário autenticado'
);

select is(
  (select count(*)::int from public.activity_logs
   where entity_type = 'tenant'
     and action = 'tenant.provisioned'
     and actor_user_id = '66666666-6666-4666-8666-666666666666'),
  1,
  'registra auditoria server-side do provisionamento'
);

select throws_ok(
  $test$select public.provision_tenant_secure(
    '66666666-6666-4666-8666-666666666666',
    'Empresa inválida',
    'Slug com espaços'
  )$test$,
  '22023',
  null,
  'rejeita slug fora do formato permitido'
);

select throws_ok(
  $$select public.provision_tenant_secure(
    '66666666-6666-4666-8666-666666666666',
    'Outra empresa QA',
    'empresa-qa'
  )$$,
  'P0001',
  null,
  'rejeita slug já utilizado sem revelar dados da empresa existente'
);

select is(
  (select count(*)::int from public.tenants where slug = 'empresa-qa'),
  1,
  'falha por slug duplicado não cria uma segunda empresa'
);

select throws_ok(
  $$select public.provision_tenant_secure(
    '77777777-7777-4777-8777-777777777777',
    'Usuário inexistente',
    'usuario-inexistente'
  )$$,
  '28000',
  null,
  'rejeita usuário inexistente'
);

select is(
  (select count(*)::int from public.tenants where slug = 'usuario-inexistente'),
  0,
  'falha de autenticação do solicitante não cria tenant'
);

select * from finish();
rollback;
