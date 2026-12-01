-- Mejora: valida también que la campaña esté dentro de su rango de fechas
-- (hora de Bolivia) al momento de enviar.
create or replace function public.enviar_pedido(p_campana_id uuid)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_uid uuid := auth.uid();
  v_pedido_id uuid;
begin
  if v_uid is null then raise exception 'No autenticado'; end if;
  if not exists (select 1 from perfiles where id = v_uid and rol = 'consultora' and activo) then
    raise exception 'Solo las consultoras pueden enviar pedidos';
  end if;
  if not exists (
    select 1 from campanas
    where id = p_campana_id
      and vigente
      and (now() at time zone 'America/La_Paz')::date between fecha_inicio and fecha_cierre
  ) then
    raise exception 'La campaña no está vigente o ya cerró';
  end if;

  -- Bloquea los borradores: evita envíos duplicados por pulsaciones simultáneas
  perform 1 from pedidos_cliente
   where consultora_id = v_uid and campana_id = p_campana_id and estado = 'borrador'
   for update;

  if not exists (
    select 1 from detalle_pedido_cliente d
    join pedidos_cliente pc on pc.id = d.pedido_cliente_id
    where pc.consultora_id = v_uid and pc.campana_id = p_campana_id and pc.estado = 'borrador'
  ) then
    raise exception 'No hay productos para enviar';
  end if;

  if exists (
    select 1 from detalle_pedido_cliente d
    join pedidos_cliente pc on pc.id = d.pedido_cliente_id
    join productos p on p.id = d.producto_id
    where pc.consultora_id = v_uid and pc.campana_id = p_campana_id and pc.estado = 'borrador'
      and (not p.disponible or (p.stock is not null and d.cantidad > p.stock))
  ) then
    raise exception 'Hay productos agotados o sin stock suficiente en los pedidos';
  end if;

  insert into pedidos (consultora_id, campana_id)
  values (v_uid, p_campana_id) returning id into v_pedido_id;

  insert into detalle_pedido (pedido_id, producto_id, cantidad, precio_unitario)
  select v_pedido_id, d.producto_id, sum(d.cantidad),
         public.precio_vigente(p.en_promocion, p.precio_promocion, p.precio)
  from detalle_pedido_cliente d
  join pedidos_cliente pc on pc.id = d.pedido_cliente_id
  join productos p on p.id = d.producto_id
  where pc.consultora_id = v_uid and pc.campana_id = p_campana_id and pc.estado = 'borrador'
  group by d.producto_id, p.en_promocion, p.precio_promocion, p.precio;

  update pedidos
     set total = (select coalesce(sum(subtotal),0) from detalle_pedido where pedido_id = v_pedido_id)
   where id = v_pedido_id;

  update pedidos_cliente
     set estado = 'consolidado', pedido_id = v_pedido_id
   where consultora_id = v_uid and campana_id = p_campana_id and estado = 'borrador';

  return v_pedido_id;
end $$;

revoke execute on function public.enviar_pedido(uuid) from public, anon;
grant execute on function public.enviar_pedido(uuid) to authenticated;