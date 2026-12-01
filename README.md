# Yanbal Bolivia – App móvil de pedidos para consultoras

> **Único README del proyecto.** Es la bitácora técnica y la memoria de continuidad. Al abrir una conversación nueva con Claude web: pegar este README + los archivos de código necesarios + resultados de pruebas. Se reemplaza completo al cerrar cada fase.
> Última actualización: 01/12/2026 (cierre de Fase 5)

## 1. Descripción general
App móvil Android con catálogo digital, registro y envío de pedidos en línea y notificaciones de estado, con arquitectura cliente-servidor y metodología Scrum, para las consultoras de Yanbal Bolivia (Llallagua, Potosí).

## 2. Objetivo
Digitalizar consulta de catálogo, pedidos por cliente, consolidación por campaña, envío y seguimiento. Alcance: **prototipo funcional y demostrable** (presentación académica). Excluido: pagos, facturación SIN, GPS, inventario industrial, comisiones multinivel, chat, iOS.

## 3. Tecnologías
Flutter 3.41.9 / Dart (SDK ^3.11.5), Supabase (Auth, Storage, Realtime, PostgREST), PostgreSQL con RLS, `supabase_flutter` (única dependencia agregada hasta ahora; persiste la sesión, por lo que no se agregó `shared_preferences`), Git/GitHub, VS Code, PowerShell. Pendiente de agregar cuando se use: `flutter_local_notifications` (requiere configuración extra en Android).
Trabajo por chat con Claude web: Claude entrega archivos y el desarrollador los guarda, ejecuta y reporta resultados.

## 4. Arquitectura
Cliente-servidor con MVC:
- `lib/models/`: entidades (`fromJson`).
- `lib/views/`: pantallas (`auth/`, `consultora/`, `admin/`, `shared/`).
- `lib/controllers/`: lógica y estado (`ChangeNotifier`).
- `lib/services/`: acceso a Supabase.
- `lib/core/`: configuración, constantes, tema, utilidades.

## 5. Estructura actual
```
D:\yanbal_pedidos
├─ .vscode\launch.json            (ejecuta con --dart-define-from-file=env.json)
├─ env.json                       (NO se sube a Git; URL y anon/publishable key)
├─ env.example.json
├─ supabase\ schema.sql, grants.sql, seed.sql, migracion_001_clientes.sql,
│            migracion_002_enviar_pedido.sql, pruebas_rls.sql
├─ lib\
│   ├─ main.dart, app.dart
│   ├─ core\ config\app_config, constants\app_constants, theme\app_theme,
│   │        utils\ json_utils, validators, formatters
│   ├─ models\ perfil, campana, producto, cliente, pedido, pedido_cliente, consolidacion
│   ├─ services\ supabase_, auth_, catalogo_, cliente_, pedido_cliente_, consolidacion_service
│   ├─ controllers\ conexion_, auth_, catalogo_, cliente_, pedido_cliente_, consolidacion_controller
│   └─ views\
│       ├─ auth\ login_view, auth_gate
│       ├─ consultora\ consultora_home_view, catalogo_view, producto_card, producto_detalle_view,
│       │              clientes_view, cliente_form_view, pedido_cliente_view, agregar_al_pedido_bar,
│       │              consolidacion_view, confirmacion_envio_view
│       ├─ admin\ admin_home_view (base mínima)
│       └─ shared\ estado_conexion_view, perfil_card, producto_imagen
└─ test\ widget_, models_, auth_, catalogo_controller_, clientes_, pedido_cliente_controller_, consolidacion_controller_test
```

## 6. Configuración del entorno
`flutter doctor` sin problemas. Comandos: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run --dart-define-from-file=env.json`.

## 7. Configuración de Supabase
1. Proyecto Supabase creado por el desarrollador.
2. SQL Editor, en este orden: `schema.sql` → `grants.sql` → crear usuarios → `seed.sql` → `migracion_001_clientes.sql` → `migracion_002_enviar_pedido.sql`.
3. Usuarios (Authentication → Users, con *Auto Confirm User*): `consultora.demo@example.com`, `admin.demo@example.com` y, para la prueba de aislamiento, `consultora2.demo@example.com`. Las contraseñas las guarda el desarrollador (no se comparten). `seed.sql` convierte al admin en administrador.
4. `env.json` con `SUPABASE_URL` y `SUPABASE_ANON_KEY` (clave anon/publishable; **nunca** `service_role`). En código se usa `publishableKey`.
5. Imágenes: bucket público `productos` (escritura solo admin). Para asociar una imagen: subirla en Storage y `update public.productos set imagen_path = '<archivo>' where codigo = '<codigo>';`.

## 8. Esquema de la base de datos
Tablas: `perfiles` (rol consultora/administrador), `campanas` (una sola vigente), `productos` (precio, promoción, stock opcional, disponibilidad, imagen), `clientes` (teléfono único por consultora), `pedidos` (general; estados Recibido, Verificado, En Preparación, Despachado), `detalle_pedido`, `pedidos_cliente` (borrador/consolidado; un borrador por cliente y campaña), `detalle_pedido_cliente`.
Funciones y triggers:
- `is_admin()`
- `handle_new_user()`: todo usuario nuevo nace como consultora.
- `proteger_perfil()`: impide cambiar rol/estado/id desde la app.
- `fijar_precio_detalle()`: precio vigente, stock y disponibilidad validados en el servidor.
- `enviar_pedido(campana_id)`: consolida y valida en una transacción; exige campaña vigente y dentro de su rango de fechas (hora de La Paz); bloquea filas para evitar envíos duplicados.
Seguridad: RLS en todas las tablas + GRANTs mínimos (`anon` sin acceso). La consultora no inserta en `pedidos`: solo lo hace `enviar_pedido`. El administrador solo puede actualizar la columna `estado` de `pedidos`.

## 9. Módulos implementados
Módulo 1 (Autenticación), 2 (Catálogo), 3 (Clientes), 4 (Pedidos por cliente) y 5 (Consolidación y envío).

## 10. Módulos que faltan
Administración y seguimiento (Fase 6A), Notificaciones (Fase 6B), integración y APK (Fase 7).

## 11. Funcionalidades que ya funcionan
- Login con validación, sesión persistente, redirección por rol.
- Catálogo con búsqueda, filtro por categoría, promociones, agotados, detalle e imágenes.
- Clientes: CRUD con validaciones y teléfono único.
- Pedido por cliente: agregar productos con cantidad validada, ajustar, quitar, vaciar; precios y totales del servidor.
- Consolidación: resumen por cliente, consolidado por producto, total general, confirmación previa, envío atómico, pantalla de confirmación (n.º, fecha y hora, total, estado Recibido) y bloqueo de doble envío.
- Aislamiento por consultora verificado con RLS.

## 12. Parcialmente implementado
Panel del administrador es base mínima (perfil + cerrar sesión).

## 13. No implementado
Panel de pedidos del administrador, cambio de estados, historial y seguimiento de la consultora, notificaciones, APK. El stock no se descuenta al enviar (inventario fuera de alcance).

## 14. Validaciones realizadas
Login; clientes (nombre, teléfono, duplicado); pedidos (cantidad vacía, no numérica, 0, máximo, stock, agotado); envío (sin productos, doble pulsación, campaña cerrada, confirmación previa).

## 15. Pruebas ejecutadas
| Prueba | Resultado |
|---|---|
| `flutter analyze` | OK (sin issues) |
| `flutter test` (34 pruebas) | OK (tras corregir el total esperado de un test: 70, no 90) |
| Conexión real con Supabase; seed 12 productos DEMO | OK |
| Login, catálogo, clientes, pedidos y consolidación/envío en dispositivo | Reportado sin fallos |
| Envío real: pedido en `pedidos`, líneas en `detalle_pedido`, borradores pasados a `consolidado` | OK (consulta SQL) |
| `migracion_002` aplicada (`pg_get_functiondef` contiene `La_Paz`) | OK |
| Campaña cerrada rechaza el envío | Reportado OK (la primera prueba falló por usar `current_date` en UTC; se repitió con fecha fija) |
| `pruebas_rls.sql` | OK |

## 16. Errores conocidos / pendientes
- Productos DEMO sin imagen salvo que el desarrollador suba alguna.
- El stock no se descuenta al enviar (limitación consciente).
- Falta el panel de administración, el historial y las notificaciones.

## 17. Cómo ejecutar
`flutter run --dart-define-from-file=env.json`. Iniciar sesión con los usuarios DEMO.

## 18. Bitácora de Sprints

#### Fase 0 – Análisis del proyecto
**Estado:** Completado. Proyecto era la plantilla de Flutter; sin Supabase ni dependencias.

#### Fase 1 – Arquitectura y diseño
**Estado:** Completado. Esquema SQL con RLS, `grants.sql` (omitido al inicio, corregido tras `permission denied`), estructura MVC, configuración por `--dart-define`, tema, modelos, datos DEMO.

#### Fase 2 – Autenticación y roles
**Estado:** Completado. Login con validaciones, sesión persistente, redirección por rol.

#### Fase 3 – Catálogo digital
**Estado:** Completado. Campaña vigente y productos desde PostgreSQL, búsqueda, filtros, promociones, agotados, detalle, imágenes.

#### Fase 4 – Clientes y pedidos por cliente
**Estado:** Completado. CRUD de clientes, pedido en borrador por cliente, catálogo en modo selección, totales del servidor, prueba de aislamiento RLS.

#### Fase 5 – Consolidación y envío
**Estado:** Completado.
**Objetivo:** Consolidar los pedidos de los clientes y enviarlos a la empresa.
**Actividades realizadas:** modelo de consolidación, servicio con llamada RPC a `enviar_pedido`, controlador con bloqueo de doble envío, pantalla de resumen, confirmación y pantalla de recepción; migración que valida la fecha de la campaña en el servidor.
**Archivos creados:** `supabase/migracion_002_enviar_pedido.sql`, `lib/models/consolidacion.dart`, `lib/services/consolidacion_service.dart`, `lib/controllers/consolidacion_controller.dart`, `lib/views/consultora/{consolidacion_view,confirmacion_envio_view}.dart`, `test/consolidacion_controller_test.dart`.
**Archivos modificados:** `lib/core/utils/formatters.dart` (fecha y hora), `lib/views/consultora/consultora_home_view.dart`.
**Base de datos:** lectura de `pedidos_cliente` con sus detalles; RPC `enviar_pedido`; inserción de `pedidos` y `detalle_pedido`.
**Pruebas realizadas:** ver sección 15.
**Problemas encontrados:** test con total esperado mal calculado (corregido); prueba de campaña cerrada con `current_date` en UTC (corregida con fecha fija).
**Pendientes:** ninguno.

#### Fase 6 – Administración, seguimiento y notificaciones
**Estado:** Pendiente. 6A: panel administrativo, cambio de estados, historial y seguimiento. 6B: notificaciones.

#### Fase 7 – Integración y demostración
**Estado:** Pendiente.

## 19. Próximas tareas
1. Fase 6A: panel de pedidos del administrador, cambio de estado con reglas en el servidor, historial y seguimiento de la consultora.
2. Fase 6B: notificaciones locales con Realtime.
3. Fase 7: integración, APK y guion de demostración.

## 20. Punto exacto donde continuar
Iniciar la Fase 6A: ejecutar `migracion_003_estados.sql`, crear los archivos del panel y probar el flujo consultora → administrador → consultora.