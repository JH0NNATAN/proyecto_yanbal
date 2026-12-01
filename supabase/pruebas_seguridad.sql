-- Auditoría de permisos: simula consultora, anon y administrador.
-- Termina con un "error" intencional que devuelve los resultados; todo se deshace.
begin;

select set_config('app.consultora',
  (select id::text from public.perfiles where correo = 'consultora.demo@example.com'), true);
select set_config('app.admin',
  (select id::text from public.perfiles where correo = 'admin.demo@example.com'), true);
select set_config('app.campana',
  (select id::text from public.campanas where vigente), true);

set local role authenticated;

do $$
declare
  r text := '';
  n int;
begin
  -- ===== Como consultora =====
  perform set_config('request.jwt.claims',
    json_build_object('sub', current_setting('app.consultora'), 'role', 'authenticated')::text, true);

  begin
    update public.perfiles set rol = 'administrador'
     where id = current_setting('app.consultora')::uuid;
    get diagnostics n = row_count;
    r := r || ' | 1) consultora se hace administrador: ' ||
         case when n = 0 then 'OK (0 filas)' else 'FALLO (se modificó)' end;
  exception when others then
    r := r || ' | 1) consultora se hace administrador: OK bloqueado (' || sqlerrm || ')';
  end;

  begin
    insert into public.pedidos (consultora_id, campana_id)
    values (current_setting('app.consultora')::uuid, current_setting('app.campana')::uuid);
    r := r || ' | 2) insertar pedido directo: FALLO (se permitió)';
  exception when others then
    r := r || ' | 2) insertar pedido directo: OK bloqueado (' || sqlerrm || ')';
  end;

  begin
    update public.pedidos set estado = 'Despachado';
    get diagnostics n = row_count;
    r := r || ' | 3) consultora cambia estados: ' ||
         case when n = 0 then 'OK (0 filas)' else 'FALLO (se modificó)' end;
  exception when others then
    r := r || ' | 3) consultora cambia estados: OK bloqueado (' || sqlerrm || ')';
  end;

  select count(*) into n from public.perfiles;
  r := r || ' | 4) perfiles visibles para la consultora: ' || n ||
       case when n = 1 then ' OK' else ' FALLO (esperado 1)' end;

  begin
    delete from public.productos;
    get diagnostics n = row_count;
    r := r || ' | 5) consultora borra productos: ' ||
         case when n = 0 then 'OK (0 filas)' else 'FALLO (se borró)' end;
  exception when others then
    r := r || ' | 5) consultora borra productos: OK bloqueado (' || sqlerrm || ')';
  end;

  -- ===== Sin sesión (anon) =====
  begin
    set local role anon;
    select count(*) into n from public.clientes;
    r := r || ' | 6) anon lee clientes: FALLO (se permitió)';
  exception when others then
    r := r || ' | 6) anon lee clientes: OK bloqueado (' || sqlerrm || ')';
  end;
  set local role authenticated;

  -- ===== Como administrador =====
  perform set_config('request.jwt.claims',
    json_build_object('sub', current_setting('app.admin'), 'role', 'authenticated')::text, true);

  begin
    update public.pedidos set total = 0;
    r := r || ' | 7) admin modifica el total de un pedido: FALLO (se permitió)';
  exception when others then
    r := r || ' | 7) admin modifica el total de un pedido: OK bloqueado (' || sqlerrm || ')';
  end;

  begin
    perform public.enviar_pedido(current_setting('app.campana')::uuid);
    r := r || ' | 8) admin envía pedidos: FALLO (se permitió)';
  exception when others then
    r := r || ' | 8) admin envía pedidos: OK bloqueado (' || sqlerrm || ')';
  end;

  select count(*) into n from public.pedidos;
  r := r || ' | 9) pedidos visibles para el admin: ' || n;

  raise exception 'RESULTADOS DE SEGURIDAD:%', r;
end $$;

rollback;