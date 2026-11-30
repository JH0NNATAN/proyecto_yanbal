-- ==========================================================
-- Permisos mínimos para los roles de la API.
-- RLS sigue decidiendo QUÉ FILAS puede ver/modificar cada usuario.
-- 'anon' (sin sesión) no recibe acceso a ninguna tabla.
-- ==========================================================
grant usage on schema public to anon, authenticated;

-- Catálogo (el administrador gestiona por RLS; la consultora solo lee)
grant select, insert, update, delete on public.campanas  to authenticated;
grant select, insert, update, delete on public.productos to authenticated;

-- Perfiles: lectura, y edición solo de nombre y teléfono
grant select on public.perfiles to authenticated;
grant update (nombre_completo, telefono) on public.perfiles to authenticated;

-- Clientes
grant select, insert, update, delete on public.clientes to authenticated;

-- Pedidos por cliente (borradores)
grant select, insert, delete on public.pedidos_cliente to authenticated;
grant select, insert, update, delete on public.detalle_pedido_cliente to authenticated;

-- Pedidos enviados: lectura; el administrador solo puede cambiar el estado
grant select on public.pedidos to authenticated;
grant update (estado) on public.pedidos to authenticated;
grant select on public.detalle_pedido to authenticated;