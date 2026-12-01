# Yanbal Bolivia – App móvil de pedidos para consultoras

> **Único README del proyecto.** Es la bitácora técnica y la memoria de continuidad. Al abrir una conversación nueva con Claude web: pegar este README + los archivos de código necesarios + resultados de pruebas. Se reemplaza completo al cerrar cada fase.
> Última actualización: 01/12/2026 — **Prototipo completo (Fases 0 a 7 cerradas)**

## 1. Descripción general
App móvil Android con catálogo digital, registro y envío de pedidos en línea y notificaciones de estado, con arquitectura cliente-servidor y metodología Scrum, para las consultoras de Yanbal Bolivia (Llallagua, Potosí).

## 2. Objetivo
Digitalizar consulta de catálogo, pedidos por cliente, consolidación por campaña, envío y seguimiento. Alcance: **prototipo funcional y demostrable** (presentación académica). Excluido: pagos, facturación SIN, GPS, inventario industrial, comisiones multinivel, chat, iOS.

## 3. Tecnologías
Flutter 3.41.9 / Dart (SDK ^3.11.5), Supabase (Auth, Storage, Realtime, PostgREST/RPC), PostgreSQL con RLS, `supabase_flutter` (persiste la sesión; no se agregó `shared_preferences`), `flutter_local_notifications ^19.4.2` (fijada en la línea 19 porque las versiones preliminares más nuevas cambiaron `initialize()`/`show()` a parámetros con nombre), Git/GitHub, VS Code, PowerShell.
Trabajo por chat con Claude web: Claude entrega archivos y el desarrollador los guarda, ejecuta y reporta resultados.

## 4. Arquitectura
Cliente-servidor con MVC:
- `lib/models/`: entidades (`fromJson`).
- `lib/views/`: pantallas (`auth/`, `consultora/`, `admin/`, `shared/`).
- `lib/controllers/`: lógica y estado (`ChangeNotifier`).
- `lib/services/`: acceso a Supabase (PostgREST, RPC, Realtime) y notificaciones locales.
- `lib/core/`: configuración, constantes, tema, utilidades.
La seguridad se decide en el servidor (RLS, GRANTs por columna, triggers y funciones `security definer`); la app solo oculta lo que el usuario no puede usar.

## 5. Estructura actual
```
D:\yanbal_pedidos
├─ .vscode\launch.json            (ejecuta con --dart-define-from-file=env.json)
├─ env.json                       (NO se sube a Git; URL y anon/publishable key)
├─ env.example.json
├─ android\app\build.gradle.kts   (desugaring activado para notificaciones)
├─ android\app\src\main\AndroidManifest.xml  (INTERNET, POST_NOTIFICATIONS, etiqueta "Yanbal Pedidos")
├─ supabase\ schema.sql, grants.sql, seed.sql,
│            migracion_001_clientes.sql, migracion_002_enviar_pedido.sql,
│            migracion_003_estados.sql, migracion_004_realtime.sql,
│            pruebas_rls.sql, pruebas_rls_estados.sql, pruebas_seguridad.sql, reset_demo.sql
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
Android: `build.gradle.kts` con `isCoreLibraryDesugaringEnabled = true` y `coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")`; manifiesto con `INTERNET` (necesario en release) y `POST_NOTIFICATIONS`.

## 7. Configuración de Supabase
1. Crear el proyecto Supabase.
2. SQL Editor, en este orden: `schema.sql` → `grants.sql` → crear usuarios → `seed.sql` → `migracion_001` → `migracion_002` → `migracion_003` → `migracion_004`.
3. Usuarios (Authentication → Users, con *Auto Confirm User*): `consultora.demo@example.com`, `admin.demo@example.com` y `consultora2.demo@example.com` (prueba de aislamiento). Las contraseñas las define y guarda el desarrollador (no se comparten). `seed.sql` convierte al admin en administrador.
4. `env.json` con `SUPABASE_URL` y `SUPABASE_ANON_KEY` (clave anon/publishable; **nunca** `service_role`). En código se usa `publishableKey`.
5. Imágenes: bucket público `productos` (escritura solo admin). Para asociar una imagen: subirla en Storage y `update public.productos set imagen_path = '<archivo>' where codigo = '<codigo>';`.
6. Realtime: `pedidos` y `productos` están en la publicación `supabase_realtime` (`migracion_004`).
7. Antes de cada demostración: ejecutar `reset_demo.sql` (borra clientes y pedidos, restaura stock y ajusta las fechas de la campaña a la fecha actual de Bolivia).

## 8. Esquema de la base de datos
Tablas: `perfiles` (rol consultora/administrador), `campanas` (una sola vigente), `productos` (precio, promoción, stock opcional, disponibilidad, imagen), `clientes` (teléfono único por consultora), `pedidos` (general; estados Recibido, Verificado, En Preparación, Despachado), `detalle_pedido`, `pedidos_cliente` (borrador/consolidado; un borrador por cliente y campaña), `detalle_pedido_cliente`.
Funciones y triggers:
- `is_admin()`
- `handle_new_user()`: todo usuario nuevo nace como consultora.
- `proteger_perfil()`: impide cambiar rol/estado/id desde la app.
- `fijar_precio_detalle()`: precio vigente, stock y disponibilidad validados en el servidor.
- `enviar_pedido(campana_id)`: consolida y valida en una transacción; exige campaña vigente y dentro de su rango de fechas (hora de La Paz); bloquea filas para evitar envíos duplicados.
- `validar_cambio_estado()`: solo permite avanzar un estado a la vez (verificado).
Seguridad: RLS en todas las tablas + GRANTs mínimos (`anon` sin acceso; el administrador solo puede actualizar la columna `estado` de `pedidos`; la consultora no inserta en `pedidos`, solo lo hace `enviar_pedido`).

## 9. Módulos implementados
1 Autenticación y sesiones · 2 Catálogo digital · 3 Clientes · 4 Pedidos por cliente · 5 Consolidación y envío · 6 Administración y seguimiento · 7 Notificaciones.

## 10. Módulos que faltan
Ninguno dentro del alcance definido.

## 11. Funcionalidades que ya funcionan
- Login con validación, sesión persistente, redirección por rol, cierre de sesión (también desde pantallas internas).
- Catálogo: campaña vigente, búsqueda por nombre o código, filtro por categoría, precios, promociones, agotados, detalle e imágenes desde Storage.
- Clientes: registrar, consultar, buscar, editar y eliminar (no se elimina uno con pedidos); celular boliviano validado y sin duplicados.
- Pedido por cliente: agregar desde el catálogo con cantidad validada, sumar repetidos, ajustar, quitar, vaciar; precios y totales calculados por el servidor.
- Consolidación y envío: resumen por cliente y por producto, confirmación previa, envío atómico, confirmación de recepción (n.º, fecha y hora, total, estado), bloqueo de doble envío, campaña cerrada rechazada por el servidor.
- Administrador: panel con pedidos por estado, lista con filtros, detalle (consultora, fecha y hora de recepción, productos, total) y cambio de estado paso a paso.
- Consultora: historial y seguimiento con línea de tiempo.
- Notificaciones locales con Realtime (cambio de estado, producto agotado en un pedido sin enviar, confirmación de recepción, recordatorio de cierre ≤ 3 días) y bandeja con contador.
- APK de release instalable.

## 12. Parcialmente implementado
Nada relevante dentro del alcance.

## 13. No implementado / limitaciones
- Notificaciones solo mientras la app está abierta (sin push en segundo plano ni programación); el recordatorio de cierre se muestra al abrir la app.
- El stock no se descuenta al enviar (inventario fuera de alcance).
- Sin pantallas para que el administrador gestione productos, campañas o usuarios (se hacen desde el panel de Supabase).
- Imágenes de los productos DEMO no cargadas salvo que el desarrollador las suba.
- APK firmado con la clave de depuración (suficiente para demostración; no apto para Play Store).
- Fuera de alcance por definición: pagos, facturación SIN, GPS, inventario industrial, comisiones multinivel, chat, iOS.

## 14. Validaciones realizadas
Login (correo vacío, formato inválido, contraseña vacía, credenciales incorrectas); clientes (nombre, celular, duplicado, longitudes); pedidos (cantidad vacía, no numérica, 0, máximo, stock, agotado, suma con lo ya pedido); envío (sin productos, doble pulsación, campaña cerrada, confirmación previa); estados (solo administrador, orden validado en el servidor).

## 15. Pruebas ejecutadas
| Prueba | Resultado |
|---|---|
| `flutter doctor` | OK |
| `flutter analyze` | OK (sin issues) |
| `flutter test` (48 pruebas) | OK |
| Conexión real con Supabase; seed con 12 productos DEMO | OK |
| Login, catálogo, clientes, pedidos, consolidación y envío en dispositivo | Reportado sin fallos |
| Panel administrativo, estados, historial y seguimiento (9 puntos) | Reportado sin fallos |
| Notificaciones en dispositivo (6 puntos, incluido el límite con la app cerrada) | Reportado sin fallos |
| `pruebas_rls.sql` (aislamiento entre consultoras) | OK |
| `pruebas_rls_estados.sql` (la consultora modifica 0 filas de `pedidos`) | OK |
| `pruebas_seguridad.sql` (8 comprobaciones: ascenso de rol, inserción directa de pedidos, cambio de estados, perfiles ajenos, borrado de productos, acceso `anon`, alteración de totales por el admin, envío por el admin) | OK |
| Trigger `validar_cambio_estado` (retroceso Verificado → Recibido) | OK: bloqueado |
| APK de release (instalación, conexión y notificación) | Reportado sin fallos |
| Ensayo completo de extremo a extremo (11 pasos consultora → administrador → consultora) | Reportado sin fallos |
Incidencias resueltas durante el desarrollo: `permission denied` por GRANTs omitidos (Fase 1); mensaje de validación recortado en el selector de cantidad (Fase 4B); total esperado mal calculado en un test (Fase 5); prueba de campaña cerrada con `current_date` en UTC en lugar de la fecha de Bolivia (Fase 5); permiso `INTERNET` ausente en el manifiesto principal para release (Fase 7).

## 16. Errores conocidos / pendientes
Ninguno abierto. Ver limitaciones en la sección 13.

## 17. Cómo ejecutar
- Desarrollo: `flutter run --dart-define-from-file=env.json`.
- APK: `flutter build apk --release --dart-define-from-file=env.json` → `build\app\outputs\flutter-apk\app-release.apk`; instalar con `flutter install` o copiando el archivo al teléfono.
- Iniciar sesión con los usuarios DEMO (las contraseñas las conoce el desarrollador).

### Guion de demostración (≈ 15 minutos)
Preparar: ejecutar `reset_demo.sql`; app corriendo o APK instalada; *Table Editor* de Supabase abierto; contraseñas a mano.

| Bloque | Qué mostrar | Qué decir |
|---|---|---|
| A. Arquitectura (2 min) | Árbol de carpetas; una vista, su controlador y su servicio; en Supabase, tablas y políticas RLS | Cliente-servidor: Flutter habla con PostgreSQL por la API REST de Supabase. MVC. La seguridad está en el servidor |
| B. Interfaces (2 min) | Login, panel de la consultora, panel del administrador | Dos roles con pantallas diferenciadas; estados de carga, error y vacío |
| C. Validaciones (3 min) | Login vacío y con `abc`; contraseña incorrecta; cliente con nombre `Ana123` y teléfono `12345`; teléfono duplicado; cantidad `0` y `6` en DEMO-003; consolidar sin pedidos | Cada regla se valida en la app y, cuando importa, también en el servidor |
| D. Flujo principal (6 min) | Ver tabla siguiente | Datos reales en PostgreSQL; el total lo calcula el servidor; el envío es atómico y no se duplica |
| E. Base de datos (1 min) | `pedidos`, `detalle_pedido`, `pedidos_cliente` (pasó a `consolidado`) | Lo hecho en el teléfono quedó guardado y se ve desde el otro rol |
| F. Seguridad (1 min) | Resultado de `pruebas_seguridad.sql` | Una consultora no ve ni modifica lo de otra; nadie puede ascenderse a administrador |
| G. Cierre | Funcionalidades terminadas y limitaciones (sección 13) | Notificaciones solo con la app abierta; stock no descontado; sin gestión de productos desde la app |

Flujo del bloque D (con datos reiniciados):

| # | Quién | Acción | Resultado esperado |
|---|---|---|---|
| 1 | Consultora | Inicia sesión | Panel "Mi panel" |
| 2 | Consultora | Catálogo: buscar `labial`, filtrar *Fragancias*, abrir DEMO-003 | Búsqueda, filtro, detalle "Últimas 5 unidades" |
| 3 | Consultora | Mis clientes → crear "María Quispe", `71234567` | Cliente guardado |
| 4 | Consultora | Tocar el cliente → DEMO-001 × 2 y DEMO-002 × 1 | Pedido de Bs 218.00 (170 + 48) |
| 5 | Consultora | Crear otro cliente y agregar DEMO-004 × 3 | Pedido de Bs 135.00 |
| 6 | Consultora | Consolidar y enviar | Total Bs 353.00; confirmación con n.º, fecha y hora, estado Recibido; notificación "Pedido recibido" |
| 7 | Administrador | Inicia sesión | Panel con 1 pedido en *Recibido* |
| 8 | Administrador | Abre el pedido | Consultora, fecha y hora, 3 productos consolidados |
| 9 | Administrador | Marca *Verificado* y luego *En Preparación* | Estado actualizado en cada paso |
| 10 | Consultora | Historial → el pedido | Estado "En Preparación" con línea de tiempo (y notificación en vivo si la app está abierta) |
| 11 | Administrador | Marca *Despachado* | Sin más botones de cambio |

## 18. Bitácora de Sprints

#### Fase 0 – Análisis del proyecto
**Estado:** Completado. Proyecto era la plantilla de Flutter; sin Supabase ni dependencias; `flutter doctor` sin incidencias.

#### Fase 1 – Arquitectura y diseño
**Estado:** Completado. Esquema SQL con RLS, `grants.sql` (omitido al inicio, corregido tras `permission denied`), estructura MVC, configuración por `--dart-define`, tema, modelos, datos DEMO (12 productos, 2 usuarios).

#### Fase 2 – Autenticación y roles
**Estado:** Completado. Login con validaciones, `AuthService`/`AuthController`, `AuthGate`, sesión persistente, redirección por rol.

#### Fase 3 – Catálogo digital
**Estado:** Completado. Campaña vigente y productos desde PostgreSQL, búsqueda, filtros, promociones, agotados, detalle, imágenes desde Storage.

#### Fase 4 – Clientes y pedidos por cliente
**Estado:** Completado. CRUD de clientes (teléfono único), pedido en borrador por cliente con catálogo en modo selección, totales del servidor, prueba de aislamiento RLS.

#### Fase 5 – Consolidación y envío
**Estado:** Completado. Consolidación por cliente y por producto, envío atómico con `enviar_pedido`, confirmación de recepción, bloqueo de doble envío, validación de fechas de campaña en el servidor.

#### Fase 6 – Administración, seguimiento y notificaciones
**Estado:** Completado. Panel del administrador con cambio de estados (orden validado en el servidor), historial y seguimiento de la consultora, notificaciones locales con Realtime y bandeja.

#### Fase 7 – Integración y demostración
**Estado:** Completado.
**Objetivo:** Dejar el prototipo integrado, verificado y listo para presentar.
**Actividades realizadas:** auditoría de seguridad en el servidor, confirmación del trigger de estados, script de reinicio de datos demo, permiso `INTERNET` y etiqueta de la app en el manifiesto, APK de release, ensayo de extremo a extremo y guion de demostración.
**Archivos creados:** `supabase/pruebas_seguridad.sql`, `supabase/reset_demo.sql`.
**Archivos modificados:** `android/app/src/main/AndroidManifest.xml`, `README.md`.
**Base de datos:** sin cambios de esquema; pruebas de permisos y reinicio de datos.
**Pruebas realizadas:** ver sección 15.
**Problemas encontrados:** permiso `INTERNET` ausente en el manifiesto principal (resuelto).
**Pendientes:** ninguno.

## 19. Próximas tareas (fuera del alcance actual)
Mejoras posibles tras la presentación: gestión de productos, campañas y usuarios desde la app del administrador; notificaciones push reales (requieren infraestructura adicional); descuento de stock al enviar; firma de release y publicación.

## 20. Punto exacto donde continuar
El prototipo está completo. Antes de cada presentación: ejecutar `supabase/reset_demo.sql`, comprobar el inicio de sesión con los tres usuarios DEMO y ensayar el guion (sección 17). Para retomar el desarrollo con mejoras, empezar por la sección 19 leyendo este README completo.