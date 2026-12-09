-- CELEBRAH FESTSHOW — contrato do rate limiting PostgreSQL.
-- Executar somente em Supabase local descartável.

begin;
select plan(18);

select has_schema('private', 'schema privado para controles internos existe');
select has_table('private', 'provisioning_rate_limits', 'tabela de contadores existe');
select has_function('public', 'check_provisioning_rate_limit', array['uuid','integer','integer'], 'função de rate limiting existe');
select ok((select p.prosecdef from pg_catalog.pg_proc p join pg_catalog.pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname='check_provisioning_rate_limit'), 'função usa SECURITY DEFINER');
select ok(not has_function_privilege('anon','public.check_provisioning_rate_limit(uuid,integer,integer)','EXECUTE'), 'anon não executa o limitador');
select ok(not has_function_privilege('authenticated','public.check_provisioning_rate_limit(uuid,integer,integer)','EXECUTE'), 'authenticated não executa o limitador diretamente');
select ok(has_function_privilege('service_role','public.check_provisioning_rate_limit(uuid,integer,integer)','EXECUTE'), 'service_role executa o limitador');
select ok(not has_table_privilege('anon','private.provisioning_rate_limits','SELECT'), 'anon não lê contadores');
select ok(not has_table_privilege('authenticated','private.provisioning_rate_limits','SELECT'), 'authenticated não lê contadores');
select ok(not has_table_privilege('service_role','private.provisioning_rate_limits','SELECT'), 'service_role não recebe acesso direto à tabela');

insert into auth.users (id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at)
values ('77777777-7777-4777-8777-777777777777','authenticated','authenticated','qa-rate-limit@example.invalid','',now(),'{}'::jsonb,'{}'::jsonb,now(),now());

set local role service_role;
select ok((select r.allowed from public.check_provisioning_rate_limit('77777777-7777-4777-8777-777777777777',5,60) r), 'primeira tentativa permitida');
select ok((select r.allowed from public.check_provisioning_rate_limit('77777777-7777-4777-8777-777777777777',5,60) r), 'segunda tentativa permitida');
select ok((select r.allowed from public.check_provisioning_rate_limit('77777777-7777-4777-8777-777777777777',5,60) r), 'terceira tentativa permitida');
select ok((select r.allowed from public.check_provisioning_rate_limit('77777777-7777-4777-8777-777777777777',5,60) r), 'quarta tentativa permitida');
select ok((select r.allowed from public.check_provisioning_rate_limit('77777777-7777-4777-8777-777777777777',5,60) r), 'quinta tentativa permitida');
select ok(not (select r.allowed from public.check_provisioning_rate_limit('77777777-7777-4777-8777-777777777777',5,60) r), 'sexta tentativa bloqueada');
select ok((select r.retry_after_seconds > 0 from public.check_provisioning_rate_limit('77777777-7777-4777-8777-777777777777',5,60) r), 'bloqueio informa tempo positivo');
select pg_sleep(1.1);
select ok((select r.allowed from public.check_provisioning_rate_limit('77777777-7777-4777-8777-777777777777',5,1) r), 'janela expirada libera nova tentativa');
reset role;

select * from finish();
rollback;
