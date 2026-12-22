-- CELEBRAH FESTSHOW
-- Integridade entre pedido, evento e cliente.
-- Migration aditiva; validar somente em banco local descartável.

-- Permite validar a combinação tenant + evento + cliente.
alter table public.events
  add constraint events_tenant_id_id_client_id_key
  unique (tenant_id, id, client_id);

-- Quando um pedido possui evento, o evento deve pertencer
-- ao mesmo tenant e ao mesmo cliente do pedido.
alter table public.orders
  add constraint orders_event_same_client_fk
  foreign key (tenant_id, event_id, client_id)
  references public.events (tenant_id, id, client_id);

-- Protege a associação comercial do pedido.
-- Em rascunho, a associação pode ser corrigida.
-- Após sair de rascunho, tenant, cliente e evento são imutáveis.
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

 if  (
    new.tenant_id is distinct from old.tenant_id
    or new.client_id is distinct from old.client_id
    or new.event_id is distinct from old.event_id
  ) and (
    old.status <> 'draft'
    or new.status <> 'draft'
  ) then
    raise exception using
      errcode = '55000',
      message = 'A associação entre empresa, cliente e evento não pode ser alterada após o pedido sair de rascunho.';
  end if;

  return new;
end;
$$;