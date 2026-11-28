-- Reconciliar subtotal/total do pedido com seus itens.
-- Aplicar primeiro em Supabase local descartável; não executar em banco remoto nesta etapa.

create or replace function public.recalculate_order_totals_from_items()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_order_id uuid;
  v_subtotal numeric;
  v_discount integer;
  v_order_exists boolean;
begin
  if tg_op = 'DELETE' then
    v_order_id := old.order_id;
  else
    v_order_id := new.order_id;
  end if;

  select o.discount_cents
    into v_discount
    from public.orders as o
   where o.id = v_order_id
   for update;

  if not found then
    -- Exclusão em cascata: o pedido pai já foi removido.
    return null;
  end if;

  select coalesce(sum(oi.total_price_cents::numeric), 0)
    into v_subtotal
    from public.order_items as oi
   where oi.order_id = v_order_id;

  if v_subtotal > 2147483647 then
    raise exception using
      errcode = '22003',
      message = 'A soma dos itens excede o limite monetário suportado pelo pedido.';
  end if;

  if v_discount > v_subtotal then
    raise exception using
      errcode = '23514',
      message = 'O desconto não pode ser maior que o subtotal dos itens restantes.';
  end if;

  update public.orders
     set subtotal_cents = v_subtotal::integer,
         total_cents = (v_subtotal - v_discount)::integer
   where id = v_order_id;

  return null;
end;
$$;

drop trigger if exists order_items_recalculate_order_totals on public.order_items;

create trigger order_items_recalculate_order_totals
after insert or update or delete on public.order_items
for each row execute function public.recalculate_order_totals_from_items();

-- Impedir que o cliente grave snapshots agregados inconsistentes diretamente.
create or replace function public.guard_order_totals_consistency()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  v_items_subtotal numeric;
begin
  if tg_op = 'INSERT' then
    if new.subtotal_cents <> 0 or new.discount_cents <> 0 or new.total_cents <> 0 then
      raise exception using
        errcode = '23514',
        message = 'Pedidos devem iniciar com valores zerados; os totais são derivados dos itens.';
    end if;
    return new;
  end if;

  if new.subtotal_cents is distinct from old.subtotal_cents
     or new.discount_cents is distinct from old.discount_cents
     or new.total_cents is distinct from old.total_cents then
    -- A atualização interna e qualquer alteração direta precisam refletir
    -- exatamente a soma atual dos itens e o desconto informado.
    select coalesce(sum(oi.total_price_cents::numeric), 0)
      into v_items_subtotal
      from public.order_items as oi
     where oi.order_id = old.id;

    if new.subtotal_cents::numeric <> v_items_subtotal
       or new.total_cents <> (v_items_subtotal - new.discount_cents) then
      raise exception using
        errcode = '23514',
        message = 'Subtotal e total devem corresponder aos itens e ao desconto do pedido.';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists orders_guard_totals_consistency on public.orders;

create trigger orders_guard_totals_consistency
before insert or update on public.orders
for each row execute function public.guard_order_totals_consistency();
