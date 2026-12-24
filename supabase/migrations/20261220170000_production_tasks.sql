-- CELEBRAH FESTSHOW — tarefas operacionais da produção.
-- Migração aditiva: criar/aplicar somente em ambiente local descartável durante homologação.
-- Não concede acesso a clientes nem altera o escopo de acesso das tabelas existentes.

create table public.production_tasks (
  id uuid primary key default gen_random_uuid(),
  tenant_id uuid not null references public.tenants(id) on delete cascade,
  event_id uuid not null,
  title text not null check (length(btrim(title)) between 1 and 180),
  description text,
  status text not null default 'pending'
    check (status in ('pending', 'in_progress', 'blocked', 'completed', 'cancelled')),
  assigned_to uuid,
  created_by uuid not null,
  due_at timestamptz,
  completed_at timestamptz,
  archived_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint production_tasks_event_same_tenant_fk
    foreign key (tenant_id, event_id)
    references public.events(tenant_id, id) on delete cascade,
  constraint production_tasks_assignee_same_tenant_fk
    foreign key (tenant_id, assigned_to)
    references public.memberships(tenant_id, user_id),
  constraint production_tasks_creator_same_tenant_fk
    foreign key (tenant_id, created_by)
    references public.memberships(tenant_id, user_id),
  constraint production_tasks_completion_consistency
    check ((status = 'completed' and completed_at is not null)
        or (status <> 'completed' and completed_at is null))
);

create index production_tasks_event_status_idx
  on public.production_tasks(tenant_id, event_id, status, due_at);
create index production_tasks_assignee_idx
  on public.production_tasks(tenant_id, assigned_to, status)
  where assigned_to is not null;

alter table public.production_tasks enable row level security;
revoke all on table public.production_tasks from anon;
grant select, insert, update, delete on public.production_tasks to authenticated;

create policy production_tasks_read_member
  on public.production_tasks
  for select to authenticated
  using (
    tenant_id in (
      select m.tenant_id from public.memberships m
      where m.user_id = (select auth.uid())
    )
  );

create policy production_tasks_write_staff
  on public.production_tasks
  for all to authenticated
  using (
    tenant_id in (
      select m.tenant_id from public.memberships m
      where m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'operator')
    )
  )
  with check (
    tenant_id in (
      select m.tenant_id from public.memberships m
      where m.user_id = (select auth.uid())
        and m.role in ('owner', 'admin', 'operator')
    )
  );

create trigger production_tasks_set_updated_at
  before update on public.production_tasks
  for each row execute function public.set_updated_at();

-- A tarefa não pode ser transferida para outro evento/empresa nem ter sua autoria reescrita.
create or replace function public.guard_production_task_identity()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.tenant_id is distinct from old.tenant_id
     or new.event_id is distinct from old.event_id
     or new.created_by is distinct from old.created_by then
    raise exception 'production task identity is immutable'
      using errcode = '42501';
  end if;
  return new;
end;
$$;

create trigger production_tasks_identity_guard
  before update on public.production_tasks
  for each row execute function public.guard_production_task_identity();

-- Auditoria mínima, sem copiar descrição ou outros dados livres para o log.
create or replace function public.log_production_task_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  task_row public.production_tasks;
  action_name text;
begin
  if tg_op = 'DELETE' then
    task_row := old;
    action_name := 'deleted';
  elsif tg_op = 'INSERT' then
    task_row := new;
    action_name := 'created';
  else
    task_row := new;
    action_name := 'updated';
  end if;

  insert into public.activity_logs
    (tenant_id, actor_user_id, entity_type, entity_id, action, details)
  values
    (task_row.tenant_id, (select auth.uid()), 'production_task',
     task_row.id, action_name,
     jsonb_build_object('event_id', task_row.event_id,
                        'status', task_row.status,
                        'title', task_row.title));

  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;

create trigger production_tasks_audit
  after insert or update or delete on public.production_tasks
  for each row execute function public.log_production_task_change();
