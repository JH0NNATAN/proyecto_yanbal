-- Simula a consultora2 y comprueba que NO ve los datos de consultora1.
begin;

select set_config('app.consultora1',
  (select id::text from public.perfiles where correo = 'consultora.demo@example.com'),
  true);
select set_config('request.jwt.claims',
  json_build_object(
    'sub', (select id from public.perfiles where correo = 'consultora2.demo@example.com'),
    'role', 'authenticated')::text,
  true);

set local role authenticated;

do $$
declare
  v_clientes int;
  v_borradores int;
  v_detalles int;
  v_intruso text;
begin
  select count(*) into v_clientes from public.clientes;
  select count(*) into v_borradores from public.pedidos_cliente;
  select count(*) into v_detalles from public.detalle_pedido_cliente;

  begin
    insert into public.clientes (consultora_id, nombre_completo, telefono)
    values (current_setting('app.consultora1')::uuid, 'Intruso', '79999999');
    v_intruso := 'FALLO: se permitió insertar a nombre de otra consultora';
  exception when others then
    v_intruso := 'OK: bloqueado (' || sqlerrm || ')';
  end;

  raise exception 'RESULTADO -> clientes visibles: %, borradores visibles: %, detalles visibles: %, insertar a nombre ajeno: %',
    v_clientes, v_borradores, v_detalles, v_intruso;
end $$;

rollback;