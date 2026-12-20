-- CELEBRAH FESTSHOW — tarefas de produção: RLS, vínculos e auditoria.
-- Executar somente em Supabase LOCAL com supabase test db.
begin;
select plan(12);

insert into auth.users
  (id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
values
 ('cccccccc-cccc-4ccc-8ccc-ccccccccccc1','authenticated','authenticated','task-owner@test.invalid','',now(),now(),now()),
 ('cccccccc-cccc-4ccc-8ccc-ccccccccccc2','authenticated','authenticated','task-operator@test.invalid','',now(),now(),now()),
 ('cccccccc-cccc-4ccc-8ccc-ccccccccccc3','authenticated','authenticated','task-viewer@test.invalid','',now(),now(),now()),
 ('dddddddd-dddd-4ddd-8ddd-ddddddddddd1','authenticated','authenticated','task-other@test.invalid','',now(),now(),now());

insert into public.tenants (id,name,slug) values
 ('55555555-5555-4555-8555-555555555551','Tasks A','tasks-a'),
 ('66666666-6666-4666-8666-666666666661','Tasks B','tasks-b');

insert into public.memberships (tenant_id,user_id,role) values
 ('55555555-5555-4555-8555-555555555551','cccccccc-cccc-4ccc-8ccc-ccccccccccc1','owner'),
 ('55555555-5555-4555-8555-555555555551','cccccccc-cccc-4ccc-8ccc-ccccccccccc2','operator'),
 ('55555555-5555-4555-8555-555555555551','cccccccc-cccc-4ccc-8ccc-ccccccccccc3','viewer'),
 ('66666666-6666-4666-8666-666666666661','dddddddd-dddd-4ddd-8ddd-ddddddddddd1','owner');

insert into public.clients (id,tenant_id,full_name) values
 ('55555555-0000-4000-8000-000000000001','55555555-5555-4555-8555-555555555551','Cliente A'),
 ('66666666-0000-4000-8000-000000000001','66666666-6666-4666-8666-666666666661','Cliente B');

insert into public.events (id,tenant_id,client_id,title) values
 ('55555555-1111-4111-8111-111111111111','55555555-5555-4555-8555-555555555551','55555555-0000-4000-8000-000000000001','Evento A'),
 ('66666666-1111-4111-8111-111111111111','66666666-6666-4666-8666-666666666661','66666666-0000-4000-8000-000000000001','Evento B');

select throws_ok(
 $$insert into public.production_tasks (tenant_id,event_id,title,created_by)
   values ('55555555-5555-4555-8555-555555555551','66666666-1111-4111-8111-111111111111','Evento cruzado','cccccccc-cccc-4ccc-8ccc-ccccccccccc1')$$,
 '23503', null, 'tarefa não pode apontar para evento de outro tenant');

select throws_ok(
 $$insert into public.production_tasks (tenant_id,event_id,title,assigned_to,created_by)
   values ('55555555-5555-4555-8555-555555555551','55555555-1111-4111-8111-111111111111','Responsável externo','dddddddd-dddd-4ddd-8ddd-ddddddddddd1','cccccccc-cccc-4ccc-8ccc-ccccccccccc1')$$,
 '23503', null, 'responsável precisa pertencer ao mesmo tenant');

set local role authenticated;
select set_config('request.jwt.claim.sub','cccccccc-cccc-4ccc-8ccc-ccccccccccc2',true);
select lives_ok(
 $$insert into public.production_tasks (tenant_id,event_id,title,assigned_to,created_by)
   values ('55555555-5555-4555-8555-555555555551','55555555-1111-4111-8111-111111111111','Preparar arte','cccccccc-cccc-4ccc-8ccc-ccccccccccc2','cccccccc-cccc-4ccc-8ccc-ccccccccccc2')$$,
 'operator pode criar tarefa no próprio tenant');
select is((select count(*)::int from public.production_tasks),1,'operator vê tarefa do próprio tenant');
select is((select count(*)::int from public.activity_logs where entity_type='production_task'),0,'operator não consulta auditoria restrita');
reset role;

select is((select count(*)::int from public.activity_logs where entity_type='production_task' and action='created'),1,'criação gera registro de auditoria');

set local role authenticated;
select set_config('request.jwt.claim.sub','cccccccc-cccc-4ccc-8ccc-ccccccccccc3',true);
select is((select count(*)::int from public.production_tasks),1,'viewer pode consultar tarefas do tenant');
select throws_ok(
 $$insert into public.production_tasks (tenant_id,event_id,title,created_by)
   values ('55555555-5555-4555-8555-555555555551','55555555-1111-4111-8111-111111111111','Viewer não pode criar','cccccccc-cccc-4ccc-8ccc-ccccccccccc3')$$,
 '42501', null, 'viewer não pode criar tarefa');
reset role;

set local role authenticated;
select set_config('request.jwt.claim.sub','dddddddd-dddd-4ddd-8ddd-ddddddddddd1',true);
select is((select count(*)::int from public.production_tasks),0,'tenant B não enxerga tarefas do tenant A');
reset role;

select throws_ok(
 $$update public.production_tasks set event_id='66666666-1111-4111-8111-111111111111'
   where title='Preparar arte'$$,
 '42501', null, 'evento da tarefa não pode ser alterado após criação');

select lives_ok(
 $$update public.production_tasks set status='completed', completed_at=now()
   where title='Preparar arte'$$,
 'atualização válida de status concluído é aceita');

select is((select count(*)::int from public.activity_logs where entity_type='production_task' and action='updated'),1,'atualização gera auditoria');

select * from finish();
rollback;
