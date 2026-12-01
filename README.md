# Yanbal Bolivia – App móvil de pedidos para consultoras

> **Único README del proyecto.** Es la bitácora técnica y la memoria de continuidad. Al abrir una conversación nueva con Claude web: pegar este README + los archivos de código necesarios + resultados de pruebas. Se reemplaza completo al cerrar cada fase.
> Última actualización: 01/12/2026 (cierre de Fase 6; Fase 7 en progreso)

## 1. Descripción general
App móvil Android con catálogo digital, registro y envío de pedidos en línea y notificaciones de estado, con arquitectura cliente-servidor y metodología Scrum, para las consultoras de Yanbal Bolivia (Llallagua, Potosí).

## 2. Objetivo
Digitalizar consulta de catálogo, pedidos por cliente, consolidación por campaña, envío y seguimiento. Alcance: **prototipo funcional y demostrable** (presentación académica). Excluido: pagos, facturación SIN, GPS, inventario industrial, comisiones multinivel, chat, iOS.

## 3. Tecnologías
Flutter 3.41.9 / Dart (SDK ^3.11.5), Supabase (Auth, Storage, Realtime, PostgREST), PostgreSQL con RLS, `supabase_flutter` (persiste la sesión; no se agregó `shared_preferences`), `flutter_local_notifications ^19.4.2` (fijada en la línea 19 porque las versiones preliminares más nuevas cambiaron `initialize()`/`show()` a parámetros con nombre), Git/GitHub, VS Code, PowerShell.
Trabajo por chat con Claude web: Claude entrega archivos y el desarrollador los guarda, ejecuta y reporta resultados.

## 4. Arquitectura
Cliente-servidor con MVC:
- `lib/models/`: entidades (`fromJson`).
- `lib/views/`: pantallas (`auth/`, `consultora/`, `admin/`, `shared/`).
- `lib/controllers/`: lógica y estado (`ChangeNotifier`).
- `lib/services/`: acceso a Supabase (PostgREST, RPC, Realtime) y notificaciones locales.
- `lib/core/`: configuración, constantes, tema, utilidades.

## 5. Estructura actual
```
D:\yanbal_pedidos
├─ .vscode\launch.json            (ejecuta con --dart-define-from-file=env.json)
├─ env.json                       (NO se sube a Git; URL y anon/publishable key)
├─ env.example.json
├─ android\app\build.gradle.kts   (desugaring activado para notificaciones)
├─ android\app\src\main\AndroidManifest.xml  (permiso POST_NOTIFICATIONS)
├─ supabase\ schema.sql, grants.sql, seed.sql, migracion_001_clientes.sql,
│            migracion_002_enviar_pedido.sql, migracion_003_estados.sql,
│            migracion_004_realtime.sql, pruebas_rls.sql, pruebas_rls_estados.sql
├─ lib\
│   ├─ main.dart, app.dart
│   ├─ core\ config\app_config, constants\app_constants, theme\app_theme,
│   │        utils\ json_utils, validators, formatters, estado_pedido
│   ├─ models\ perfil, campana, producto, cliente, pedido, pedido_cliente, consolidacion
│   ├─ services\ supabase_, auth_, catalogo_, cliente_, pedido_cliente_, consolidacion_,
│   │            pedido_, seguimiento_, notificacion_service
│   ├─ controllers\ conexion_, auth_, catalogo_, cliente_, pedido_cliente_, consolidacion_,
│   │               pedidos_, pedido_detalle_, notificaciones_controller
│   └─ views\
│       ├─ auth\ login_view, auth_gate
│       ├─ consultora\ consultora_home_view, catalogo_view, producto_card, producto_detalle_view,
│       │              clientes_view, cliente_form_view, pedido_cliente_view, agregar_al_pedido_bar,
│       │              consolidacion_view, confirmacion_envio_view, notificaciones_view
│       ├─ admin\ admin_home_view
│       └─ shared\ estado_conexion_view, perfil_card, producto_imagen, estado_chip,
│                  pedidos_view, pedido_detalle_view
└─ test\ widget_, models_, auth_, catalogo_controller_, clientes_, pedido_cliente_controller_,
         consolidacion_controller_, pedidos_controller_, notificaciones_controller_test
```

## 6. Configuración del entorno
`flutter doctor` sin problemas. Comandos: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run --dart-define-from-file=env.json`.

## 7. Configuración de Supabase
1. Proyecto Supabase creado por el desarrollador.
2. SQL Editor, en este orden: `schema.sql` → `grants.sql` → crear usuarios → `seed.sql` → `migracion_001` → `migracion_002` → `migracion_003` → `migracion_004`.
3. Usuarios (Authentication → Users, con *Auto Confirm User*): `consultora.demo@example.com`, `admin.demo@example.com` y `consultora2.demo@example.com` (prueba de aislamiento). Las contraseñas las guarda el desarrollador (no se comparten). `seed.sql` convierte al admin en administrador.
4. `env.json` con `SUPABASE_URL` y `SUPABASE_ANON_KEY` (clave anon/publishable; **nunca** `service_role`). En código se usa `publishableKey`.
5. Imágenes: bucket público `productos` (escritura solo admin). Para asociar una imagen: subirla en Storage y `update public.productos set imagen_path = '<archivo>' where codigo = '<codigo>';`.
6. Realtime: `pedidos` y `productos` están en la publicación `supabase_realtime` (`migracion_004`).

## 8. Esquema de la base de datos
Tablas: `perfiles` (rol consultora/administrador), `campanas` (una sola vigente), `productos` (precio, promoción, stock opcional, disponibilidad, imagen), `clientes` (teléfono único por consultora), `pedidos` (general; estados Recibido, Verificado, En Preparación, Despachado), `detalle_pedido`, `pedidos_cliente` (borrador/consolidado; un borrador por cliente y campaña), `detalle_pedido_cliente`.
Funciones y triggers:
- `is_admin()`
- `handle_new_user()`: todo usuario nuevo nace como consultora.
- `proteger_perfil()`: impide cambiar rol/estado/id desde la app.
- `fijar_precio_detalle()`: precio vigente, stock y disponibilidad validados en el servidor.
- `enviar_pedido(campana_id)`: consolida y valida en una transacción; exige campaña vigente y dentro de su rango de fechas (hora de La Paz); bloquea filas para evitar envíos duplicados.
- `validar_cambio_estado()` (trigger en `pedidos`): solo permite avanzar un estado a la vez (**pendiente de confirmar su efecto con la consulta de diagnóstico**).
Seguridad: RLS en todas las tablas + GRANTs mínimos (`anon` sin acceso). La consultora no inserta en `pedidos`: solo lo hace `enviar_pedido`. El administrador solo puede actualizar la columna `estado` de `pedidos`.

## 9. Módulos implementados
Módulo 1 (Autenticación), 2 (Catálogo), 3 (Clientes), 4 (Pedidos por cliente), 5 (Consolidación y envío), 6 (Administración y seguimiento) y 7 (Notificaciones).

## 10. Módulos que faltan
Ninguno del alcance definido. Pendiente la Fase 7 (integración, auditoría de seguridad, APK y demostración).

## 11. Funcionalidades que ya funcionan
- Login con validación, sesión persistente, redirección por rol.
- Catálogo con búsqueda, filtro por categoría, promociones, agotados, detalle e imágenes.
- Clientes: CRUD con validaciones y teléfono único.
- Pedido por cliente con cantidades validadas y totales calculados por el servidor.
- Consolidación y envío atómico con confirmación de recepción y bloqueo de doble envío.
- Administrador: panel con pedidos por estado, lista con filtros, detalle y cambio de estado paso a paso.
- Consultora: historial de pedidos y seguimiento con línea de tiempo.
- Notificaciones locales con Realtime (cambio de estado, producto agotado en un pedido sin enviar, confirmación de recepción, recordatorio de cierre ≤ 3 días) y bandeja con contador.
- Aislamiento por consultora y por rol verificado con RLS.

## 12. Parcialmente implementado
Nada relevante dentro del alcance.

## 13. No implementado / limitaciones
- Notificaciones: solo mientras la app está abierta (sin push en segundo plano ni programación); el recordatorio de cierre se muestra al abrir la app.
- El stock no se descuenta al enviar (inventario fuera de alcance).
- Sin pantalla de gestión de productos, campañas o usuarios para el administrador (se hacen desde Supabase).
- Imágenes de los productos DEMO no cargadas salvo que el desarrollador las suba.

## 14. Validaciones realizadas
Login; clientes (nombre, teléfono, duplicado); pedidos (cantidad vacía, no numérica, 0, máximo, stock, agotado); envío (sin productos, doble pulsación, campaña cerrada, confirmación previa); estados (solo el administrador, orden en el servidor).

## 15. Pruebas ejecutadas
| Prueba | Resultado |
|---|---|
| `flutter analyze` | OK (sin issues) |
| `flutter test` (48 pruebas) | OK |
| Conexión real con Supabase; seed con 12 productos DEMO | OK |
| Login, catálogo, clientes, pedidos, consolidación/envío (dispositivo) | Reportado sin fallos |
| Panel administrativo, cambio de estados, historial y seguimiento (9 puntos) | Reportado sin fallos |
| `pruebas_rls.sql` (aislamiento entre consultoras) | OK |
| `pruebas_rls_estados.sql` (la consultora modificó 0 filas de `pedidos`) | OK |
| Notificaciones en el dispositivo (6 puntos: recepción, cambio de estado por Realtime, producto agotado, recordatorio de cierre, límite con la app cerrada) | Reportado sin fallos |
| Diagnóstico del trigger `validar_cambio_estado` (retroceso de estado rechazado) | **Pendiente de confirmar** |

## 16. Errores conocidos / pendientes
- Confirmar el trigger de orden de estados (consulta de diagnóstico).
- Falta APK de prueba y verificación en modo release (permiso INTERNET en el manifiesto principal).

## 17. Cómo ejecutar
`flutter run --dart-define-from-file=env.json`. Iniciar sesión con los usuarios DEMO.

## 18. Bitácora de Sprints

#### Fases 0 a 5
**Estado:** Completadas (análisis, arquitectura y esquema con RLS, autenticación y roles, catálogo, clientes y pedidos por cliente, consolidación y envío). Detalle en el historial de Git.

#### Fase 6 – Administración, seguimiento y notificaciones
**Estado:** Completado.
**Objetivo:** Panel del administrador con cambio de estados, historial y seguimiento para la consultora, y notificaciones.
**Actividades realizadas:**
- 6A: servicio, controladores y vistas compartidas de pedidos; panel con contadores por estado; detalle con línea de tiempo; trigger de orden de estados.
- 6B: notificaciones locales, suscripciones Realtime a `pedidos` y `productos`, bandeja dentro de la app, recordatorio de cierre.
**Archivos creados:** `supabase/migracion_003_estados.sql`, `migracion_004_realtime.sql`, `pruebas_rls_estados.sql`; `lib/core/utils/estado_pedido.dart`; `lib/services/{pedido,seguimiento,notificacion}_service.dart`; `lib/controllers/{pedidos,pedido_detalle,notificaciones}_controller.dart`; `lib/views/shared/{estado_chip,pedidos_view,pedido_detalle_view}.dart`; `lib/views/consultora/notificaciones_view.dart`; `test/{pedidos,notificaciones}_controller_test.dart`.
**Archivos modificados:** `lib/core/utils/formatters.dart`, `lib/views/admin/admin_home_view.dart`, `lib/views/consultora/{consultora_home_view,consolidacion_view}.dart`, `pubspec.yaml`, `android/app/build.gradle.kts`, `android/app/src/main/AndroidManifest.xml`.
**Base de datos:** lectura de `pedidos` con joins a `perfiles` y `detalle_pedido`; actualización de `pedidos.estado` (solo administrador); Realtime en `pedidos` y `productos`.
**Pruebas realizadas:** ver sección 15.
**Problemas encontrados:** ninguno reportado en la app; falta confirmar el trigger de estados.
**Pendientes:** confirmar el trigger.

#### Fase 7 – Integración y demostración
**Estado:** En progreso. Auditoría de seguridad, script de reinicio de datos demo, permiso INTERNET para el APK de release, APK de prueba, guion de demostración y flujo completo de extremo a extremo.

## 19. Próximas tareas
1. Ejecutar `pruebas_seguridad.sql` y el diagnóstico del trigger de estados.
2. Corregir el manifiesto, generar el APK de release y probarlo.
3. Ensayar el guion con `reset_demo.sql` y registrar el resultado.

## 20. Punto exacto donde continuar
Ejecutar `supabase/pruebas_seguridad.sql`, aplicar los cambios del manifiesto de Android y generar el APK con `flutter build apk --release --dart-define-from-file=env.json`.