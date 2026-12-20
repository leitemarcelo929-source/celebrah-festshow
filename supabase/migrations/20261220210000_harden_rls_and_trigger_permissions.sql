-- Harden trigger-only SECURITY DEFINER execution and avoid overlapping permissive RLS policies.
revoke all on function public.log_production_task_change() from public, anon, authenticated;

drop policy if exists clients_write_staff on public.clients;
create policy clients_insert_staff on public.clients for insert to authenticated with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy clients_update_staff on public.clients for update to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator'))) with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy clients_delete_staff on public.clients for delete to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

drop policy if exists events_write_staff on public.events;
create policy events_insert_staff on public.events for insert to authenticated with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy events_update_staff on public.events for update to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator'))) with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy events_delete_staff on public.events for delete to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

drop policy if exists orders_write_staff on public.orders;
create policy orders_insert_staff on public.orders for insert to authenticated with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy orders_update_staff on public.orders for update to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator'))) with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy orders_delete_staff on public.orders for delete to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

drop policy if exists order_items_write_staff on public.order_items;
create policy order_items_insert_staff on public.order_items for insert to authenticated with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy order_items_update_staff on public.order_items for update to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator'))) with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy order_items_delete_staff on public.order_items for delete to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

drop policy if exists invitations_write_staff on public.invitations;
create policy invitations_insert_staff on public.invitations for insert to authenticated with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy invitations_update_staff on public.invitations for update to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator'))) with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy invitations_delete_staff on public.invitations for delete to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

drop policy if exists guests_write_staff on public.guests;
create policy guests_insert_staff on public.guests for insert to authenticated with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy guests_update_staff on public.guests for update to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator'))) with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy guests_delete_staff on public.guests for delete to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

drop policy if exists media_assets_write_staff on public.media_assets;
create policy media_assets_insert_staff on public.media_assets for insert to authenticated with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy media_assets_update_staff on public.media_assets for update to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator'))) with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy media_assets_delete_staff on public.media_assets for delete to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

drop policy if exists reminder_jobs_write_staff on public.reminder_jobs;
create policy reminder_jobs_insert_staff on public.reminder_jobs for insert to authenticated with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy reminder_jobs_update_staff on public.reminder_jobs for update to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator'))) with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy reminder_jobs_delete_staff on public.reminder_jobs for delete to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

drop policy if exists production_tasks_write_staff on public.production_tasks;
create policy production_tasks_insert_staff on public.production_tasks for insert to authenticated with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy production_tasks_update_staff on public.production_tasks for update to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator'))) with check (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));
create policy production_tasks_delete_staff on public.production_tasks for delete to authenticated using (tenant_id in (select m.tenant_id from public.memberships m where m.user_id = (select auth.uid()) and m.role in ('owner','admin','operator')));

create index if not exists production_tasks_creator_idx on public.production_tasks (tenant_id, created_by);
