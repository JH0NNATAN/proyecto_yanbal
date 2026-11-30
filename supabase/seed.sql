-- ==========================================================
-- DATOS DE DEMOSTRACIÓN (todos identificados con "DEMO")
-- Los precios son ficticios, solo para pruebas académicas.
-- ==========================================================

-- 1) Convertir al usuario admin en administrador
--    (en el SQL Editor auth.uid() es null, el trigger de protección lo permite)
update public.perfiles
   set rol = 'administrador', nombre_completo = 'Administrador DEMO'
 where correo = 'admin.demo@example.com';

update public.perfiles
   set nombre_completo = 'Consultora DEMO'
 where correo = 'consultora.demo@example.com';

-- 2) Campaña vigente de demostración
insert into public.campanas (nombre, fecha_inicio, fecha_cierre, vigente)
select 'DEMO Campaña 17 - 2026', date '2026-11-23', date '2026-12-14', true
where not exists (
  select 1 from public.campanas where nombre = 'DEMO Campaña 17 - 2026'
);

-- 3) Productos de demostración
insert into public.productos
  (campana_id, codigo, nombre, descripcion, categoria,
   precio, en_promocion, precio_promocion, stock, disponible)
select c.id, v.codigo, v.nombre, v.descripcion, v.categoria,
       v.precio, v.promo, v.precio_promo, v.stock, v.disponible
from public.campanas c
cross join (values
  ('DEMO-001','Crema hidratante facial','DEMO: crema de uso diario para todo tipo de piel','Cuidado facial',85.00,false,null::numeric,40,true),
  ('DEMO-002','Limpiador facial en gel','DEMO: limpiador suave para rostro','Cuidado facial',60.00,true,48.00,30,true),
  ('DEMO-003','Sérum revitalizante','DEMO: sérum con stock limitado para probar validaciones',
     'Cuidado facial',120.00,false,null,5,true),
  ('DEMO-004','Labial mate rosa','DEMO: labial de larga duración','Maquillaje',45.00,false,null,100,true),
  ('DEMO-005','Base líquida tono medio','DEMO: base de cobertura media','Maquillaje',95.00,false,null,25,true),
  ('DEMO-006','Máscara de pestañas','DEMO: producto en promoción y sin control de stock','Maquillaje',70.00,true,55.00,null,true),
  ('DEMO-007','Perfume floral 50 ml','DEMO: fragancia femenina','Fragancias',180.00,false,null,15,true),
  ('DEMO-008','Colonia fresca para hombre','DEMO: producto AGOTADO para probar disponibilidad','Fragancias',160.00,false,null,0,false),
  ('DEMO-009','Loción corporal de almendras','DEMO: hidratación corporal','Cuidado corporal',55.00,false,null,60,true),
  ('DEMO-010','Exfoliante corporal','DEMO: exfoliante suave','Cuidado corporal',65.00,false,null,20,true),
  ('DEMO-011','Protector solar FPS 50','DEMO: protección diaria','Cuidado facial',90.00,false,null,35,true),
  ('DEMO-012','Set de regalo fragancia','DEMO: set en promoción','Fragancias',220.00,true,190.00,10,true)
) as v(codigo, nombre, descripcion, categoria, precio, promo, precio_promo, stock, disponible)
where c.nombre = 'DEMO Campaña 17 - 2026'
on conflict (campana_id, codigo) do nothing;

-- 4) Verificación
select correo, rol from public.perfiles order by correo;
select count(*) as productos_demo from public.productos where codigo like 'DEMO-%';