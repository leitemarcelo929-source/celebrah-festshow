-- CELEBRAH FESTSHOW — proteção do ciclo de vida e snapshots de itens de pedido.
-- Migration aditiva. Validar somente em Supabase local até revisão e autorização de ambiente dedicado.

create or replace function public.guard_order_item_mutations()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_order_status public.order_status;
  v_catalog_status text;
begin
  if tg_op = 'UPDATE' then
    if new.tenant_id is distinct from old.tenant_id
       or new.order_id is distinct from old.order_id then
      raise exception using
        errcode = '55000',
        message = 'Não é permitido mover item entre pedidos ou tenants.';
    end if;

    if new.package_id is distinct from old.package_id
       or new.add_on_id is distinct from old.add_on_id
       or new.item_name_snapshot is distinct from old.item_name_snapshot
       or new.unit_price_cents is distinct from old.unit_price_cents then
      raise exception using
        errcode = '55000',
        message = 'Os dados de snapshot do item são imutáveis; remova e recrie o item enquanto o pedido estiver em rascunho.';
    end if;
  end if;

  -- A exclusão em cascata é disparada depois da remoção do pedido pai.
  -- O trigger do pedido já validou que somente rascunhos podem ser excluídos.
  if tg_op = 'DELETE' and pg_catalog.pg_trigger_depth() > 1 then
    return old;
  end if;

  if tg_op = 'INSERT' then
    select o.status
      into v_order_status
      from public.orders as o
     where o.tenant_id = new.tenant_id
       and o.id = new.order_id
     for update;
  else
    select o.status
      into v_order_status
      from public.orders as o
     where o.tenant_id = old.tenant_id
       and o.id = old.order_id
     for update;
  end if;

  if v_order_status is null then
    raise exception using
      errcode = '23503',
      message = 'Pedido associado ao item não encontrado.';
  end if;

  if v_order_status <> 'draft' then
    raise exception using
      errcode = '55000',
      message = 'Itens só podem ser incluídos, alterados ou removidos enquanto o pedido estiver em rascunho.';
  end if;

  if tg_op = 'INSERT' and new.package_id is not null then
    select p.status into v_catalog_status
      from public.service_packages as p
     where p.id = new.package_id;
    if v_catalog_status is distinct from 'active' then
      raise exception using
        errcode = '55000',
        message = 'Somente pacotes ativos podem ser adicionados a um pedido.';
    end if;
  end if;

  if tg_op = 'INSERT' and new.add_on_id is not null then
    select a.status into v_catalog_status
      from public.add_on_services as a
     where a.id = new.add_on_id;
    if v_catalog_status is distinct from 'active' then
      raise exception using
        errcode = '55000',
        message = 'Somente adicionais ativos podem ser adicionados a um pedido.';
    end if;
  end if;

  if tg_op = 'DELETE' then
    return old;
  end if;

  return new;
end;
$$;

drop trigger if exists order_items_guard_lifecycle on public.order_items;

create trigger order_items_guard_lifecycle
before insert or update or delete on public.order_items
for each row execute function public.guard_order_item_mutations();

create or replace function public.guard_order_lifecycle()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'DELETE' then
    if old.status <> 'draft' then
      raise exception using
        errcode = '55000',
        message = 'Pedidos só podem ser removidos enquanto estiverem em rascunho.';
    end if;
    return old;
  end if;

  if old.status <> 'draft' and new.status = 'draft' then
    raise exception using
      errcode = '55000',
      message = 'Um pedido que saiu de rascunho não pode retornar a esse estado.';
  end if;

  return new;
end;
$$;

drop trigger if exists orders_guard_lifecycle on public.orders;

create trigger orders_guard_lifecycle
before update or delete on public.orders
for each row execute function public.guard_order_lifecycle();
