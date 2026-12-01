begin;

delete from public.pedidos_cliente;  -- borra también detalle_pedido_cliente (cascade)
delete from public.pedidos;          -- borra también detalle_pedido (cascade)
delete from public.clientes;

update public.campanas
   set fecha_inicio = (now() at time zone 'America/La_Paz')::date - 7,
       fecha_cierre = (now() at time zone 'America/La_Paz')::date + 14,
       vigente = true
 where nombre = 'DEMO Campaña 17 - 2026';

update public.productos p
   set stock = v.stock, disponible = v.disponible
  from (values
    ('DEMO-001', 40,        true),
    ('DEMO-002', 30,        true),
    ('DEMO-003', 5,         true),
    ('DEMO-004', 100,       true),
    ('DEMO-005', 25,        true),
    ('DEMO-006', null::int, true),
    ('DEMO-007', 15,        true),
    ('DEMO-008', 0,         false),
    ('DEMO-009', 60,        true),
    ('DEMO-010', 20,        true),
    ('DEMO-011', 35,        true),
    ('DEMO-012', 10,        true)
  ) as v(codigo, stock, disponible)
 where p.codigo = v.codigo;

commit;

select
  (select count(*) from public.clientes) as clientes,
  (select count(*) from public.pedidos) as pedidos,
  (select count(*) from public.productos where disponible) as productos_disponibles,
  (select fecha_cierre from public.campanas where vigente) as cierre_campana;