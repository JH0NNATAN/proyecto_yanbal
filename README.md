# Yanbal Bolivia – App móvil de pedidos para consultoras

> **Único README del proyecto.** Es la bitácora técnica y la memoria de continuidad. Al abrir una conversación nueva con Claude web: pegar este README + los archivos de código necesarios + resultados de pruebas. Se reemplaza completo al cerrar cada fase.
> Última actualización: 30/11/2026 (cierre de Fase 2)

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
├─ supabase\ schema.sql, grants.sql, seed.sql
├─ lib\
│   ├─ main.dart, app.dart
│   ├─ core\config\app_config.dart
│   ├─ core\constants\app_constants.dart     (Roles, EstadosPedido, bucket)
│   ├─ core\theme\app_theme.dart
│   ├─ core\utils\ json_utils.dart, validators.dart
│   ├─ models\ perfil, campana, producto, cliente, pedido, pedido_cliente
│   ├─ services\ supabase_service.dart, auth_service.dart
│   ├─ controllers\ conexion_controller.dart, auth_controller.dart
│   └─ views\
│       ├─ auth\ login_view.dart, auth_gate.dart
│       ├─ consultora\ consultora_home_view.dart
│       ├─ admin\ admin_home_view.dart
│       └─ shared\ estado_conexion_view.dart, perfil_card.dart
└─ test\ widget_test.dart, models_test.dart, auth_test.dart
```

## 6. Configuración del entorno
`flutter doctor` sin problemas. Comandos: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run --dart-define-from-file=env.json`.

## 7. Configuración de Supabase
1. Proyecto Supabase creado por el desarrollador.
2. SQL Editor, en este orden: `schema.sql` → `grants.sql` → crear usuarios → `seed.sql` (ya ejecutados).
3. Usuarios (Authentication → Users, con *Auto Confirm User*): `consultora.demo@example.com` y `admin.demo@example.com`. Las contraseñas las guarda el desarrollador (no se comparten). `seed.sql` convierte al segundo en administrador.
4. `env.json` con `SUPABASE_URL` y `SUPABASE_ANON_KEY` (clave anon/publishable; **nunca** `service_role`). En código se usa `publishableKey`.
5. Imágenes: el bucket público `productos` existe; los productos DEMO aún no tienen imagen.

## 8. Esquema de la base de datos
Tablas: `perfiles` (rol consultora/administrador), `campanas` (una sola vigente), `productos` (precio, promoción, stock opcional, disponibilidad, imagen), `clientes`, `pedidos` (general; estados Recibido, Verificado, En Preparación, Despachado), `detalle_pedido`, `pedidos_cliente` (borrador/consolidado), `detalle_pedido_cliente`.
Funciones y triggers:
- `is_admin()`
- `handle_new_user()`: todo usuario nuevo nace como consultora.
- `proteger_perfil()`: impide cambiar rol/estado/id desde la app.
- `fijar_precio_detalle()`: precio y stock validados en el servidor.
- `enviar_pedido(campana_id)`: consolida y valida en una transacción; bloquea filas para evitar envíos duplicados.
Seguridad: RLS en todas las tablas + GRANTs mínimos (`anon` sin acceso). La consultora no inserta en `pedidos`: solo lo hace `enviar_pedido`. El administrador solo puede actualizar la columna `estado` de `pedidos`.

## 9. Módulos implementados
- Módulo 1 (Autenticación y sesiones): completado.

## 10. Módulos que faltan
Catálogo (Fase 3), Clientes y Pedidos (Fase 4), Consolidación y envío (Fase 5), Administración y Notificaciones (Fase 6).

## 11. Funcionalidades que ya funcionan
- Conexión con Supabase (credenciales por `--dart-define`).
- Login con validación (correo obligatorio y con formato, contraseña obligatoria) y mensajes de error claros.
- Inicio y cierre de sesión con Supabase Auth; sesión persistente al reabrir la app.
- Lectura del perfil y rol; redirección: consultora → "Mi panel", administrador → "Panel administrativo".
- Bloqueo de cuentas sin perfil o desactivadas.

## 12. Parcialmente implementado
Los paneles de consultora y administrador son bases mínimas (perfil + cerrar sesión).

## 13. No implementado
Catálogo, clientes, pedidos, consolidación, administración de pedidos, notificaciones, subida de imágenes, APK.

## 14. Validaciones realizadas
Login: correo vacío, correo con formato inválido, contraseña vacía, credenciales incorrectas.

## 15. Pruebas ejecutadas
| Prueba | Resultado |
|---|---|
| `flutter doctor` | OK |
| `flutter analyze` | OK (sin issues) |
| `flutter test` (8 pruebas: pantalla de configuración, modelos, validadores y login) | OK |
| Conexión real con Supabase (botón de prueba) | OK |
| `seed.sql`: 12 productos DEMO | OK |
| Login manual: campos vacíos, correo inválido, contraseña incorrecta, consultora, administrador, sesión persistente y cierre de sesión | Reportado sin fallos por el desarrollador |
Pendiente: prueba de RLS con sesiones reales sobre clientes y pedidos (Fase 4).

## 16. Errores conocidos / pendientes
- Imágenes de productos DEMO sin cargar (`imagen_path` es null).
- Falta confirmar RLS con datos propios y ajenos (Fase 4).

## 17. Cómo ejecutar
`flutter run --dart-define-from-file=env.json`. Iniciar sesión con los usuarios DEMO.

## 18. Bitácora de Sprints

#### Fase 0 – Análisis del proyecto
**Estado:** Completado. Proyecto era la plantilla de Flutter; sin Supabase ni dependencias; `flutter doctor` sin incidencias.

#### Fase 1 – Arquitectura y diseño
**Estado:** Completado.
**Objetivo:** Esquema con seguridad, estructura MVC, configuración segura, tema y modelos.
**Actividades realizadas:** esquema SQL con RLS; permisos (`grants.sql`, omitidos en el primer script y corregidos tras el error `permission denied`); estructura MVC; configuración por `--dart-define`; tema; pantalla de prueba de conexión; modelos; datos DEMO.
**Archivos creados:** `supabase/*.sql`, `env.example.json`, `.vscode/launch.json`, `lib/app.dart`, `lib/core/*`, `lib/models/*`, `lib/services/supabase_service.dart`, `lib/controllers/conexion_controller.dart`, `lib/views/shared/estado_conexion_view.dart`, tests.
**Archivos modificados:** `lib/main.dart`, `test/widget_test.dart`, `.gitignore`, `pubspec.yaml`.
**Base de datos:** esquema y permisos aplicados; 12 productos DEMO y 2 usuarios.
**Pruebas realizadas:** conexión real OK; analyze y test OK.
**Problemas encontrados:** `permission denied` por falta de GRANTs (resuelto); aviso `anonKey` deprecado (resuelto con `publishableKey`).
**Pendientes:** ninguno.

#### Fase 2 – Autenticación y roles
**Estado:** Completado.
**Objetivo:** Login real con Supabase Auth, roles, sesión persistente y pantallas protegidas.
**Actividades realizadas:** validadores, `AuthService`, `AuthController`, login, `AuthGate`, paneles base por rol.
**Archivos creados:** `lib/core/utils/validators.dart`, `lib/services/auth_service.dart`, `lib/controllers/auth_controller.dart`, `lib/views/auth/login_view.dart`, `lib/views/auth/auth_gate.dart`, `lib/views/shared/perfil_card.dart`, `lib/views/consultora/consultora_home_view.dart`, `lib/views/admin/admin_home_view.dart`, `test/auth_test.dart`.
**Archivos modificados:** `lib/app.dart` (ahora crea el `AuthController` y usa `AuthGate`).
**Funcionalidades implementadas:** ver sección 11.
**Base de datos:** lectura de `perfiles` (propio) con sesión.
**Pruebas realizadas:** ver sección 15.
**Problemas encontrados:** ninguno reportado.
**Pendientes:** ninguno.
**Siguiente paso:** Fase 3.

#### Fase 3 – Catálogo digital
**Estado:** Pendiente. Alcance: campaña vigente, productos desde PostgreSQL, imágenes desde Storage, búsqueda, filtro por categoría, precios, promociones, disponibilidad y detalle.

#### Fases 4 a 7
**Estado:** Pendiente.

## 19. Próximas tareas
1. Fase 3: catálogo (servicio, controlador, lista, búsqueda, filtros, detalle, imágenes).
2. Fase 4: clientes y pedidos por cliente.
3. Fase 5: consolidación y envío con `enviar_pedido`.

## 20. Punto exacto donde continuar
Iniciar la Fase 3: crear los archivos del catálogo, ejecutar `flutter analyze` y `flutter test`, y probar con la consultora DEMO.