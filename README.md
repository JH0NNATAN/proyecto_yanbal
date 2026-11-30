# Yanbal Bolivia – App móvil de pedidos para consultoras

> **Único README del proyecto.** Es la bitácora técnica y la memoria de continuidad. Al abrir una conversación nueva con Claude web: pegar este README + los archivos de código necesarios + resultados de pruebas. Se reemplaza completo al cerrar cada fase.
> Última actualización: 30/11/2026 (cierre de Fase 3)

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
│   ├─ main.dart, app.dart        (app.dart: AuthController, AuthGate, vuelve al login si se cierra sesión)
│   ├─ core\config\app_config.dart
│   ├─ core\constants\app_constants.dart     (Roles, EstadosPedido, bucket)
│   ├─ core\theme\app_theme.dart
│   ├─ core\utils\ json_utils.dart, validators.dart, formatters.dart
│   ├─ models\ perfil, campana, producto, cliente, pedido, pedido_cliente
│   ├─ services\ supabase_service.dart, auth_service.dart, catalogo_service.dart
│   ├─ controllers\ conexion_controller.dart, auth_controller.dart, catalogo_controller.dart
│   └─ views\
│       ├─ auth\ login_view.dart, auth_gate.dart
│       ├─ consultora\ consultora_home_view.dart, catalogo_view.dart, producto_card.dart, producto_detalle_view.dart
│       ├─ admin\ admin_home_view.dart
│       └─ shared\ estado_conexion_view.dart, perfil_card.dart, producto_imagen.dart
└─ test\ widget_test.dart, models_test.dart, auth_test.dart, catalogo_controller_test.dart
```

## 6. Configuración del entorno
`flutter doctor` sin problemas. Comandos: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run --dart-define-from-file=env.json`.

## 7. Configuración de Supabase
1. Proyecto Supabase creado por el desarrollador.
2. SQL Editor, en este orden: `schema.sql` → `grants.sql` → crear usuarios → `seed.sql` (ya ejecutados).
3. Usuarios (Authentication → Users, con *Auto Confirm User*): `consultora.demo@example.com` y `admin.demo@example.com`. Las contraseñas las guarda el desarrollador (no se comparten). `seed.sql` convierte al segundo en administrador.
4. `env.json` con `SUPABASE_URL` y `SUPABASE_ANON_KEY` (clave anon/publishable; **nunca** `service_role`). En código se usa `publishableKey`.
5. Imágenes: bucket público `productos` (escritura solo admin). Para asociar una imagen a un producto: subirla en Storage y ejecutar `update public.productos set imagen_path = '<archivo>' where codigo = '<codigo>';`.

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
- Módulo 2 (Catálogo digital): completado.

## 10. Módulos que faltan
Clientes y Pedidos (Fase 4), Consolidación y envío (Fase 5), Administración y Notificaciones (Fase 6).

## 11. Funcionalidades que ya funcionan
- Conexión con Supabase (credenciales por `--dart-define`).
- Login con validación y mensajes de error; sesión persistente; redirección por rol; bloqueo de cuentas sin perfil o desactivadas.
- Catálogo de la campaña vigente leído de PostgreSQL: búsqueda por nombre o código, filtro por categoría, precios, promociones (precio rebajado y original tachado), etiqueta de agotado, detalle del producto, pull-to-refresh y estados de carga, error y vacío.
- Imágenes desde Supabase Storage con ícono de reemplazo si no hay imagen.

## 12. Parcialmente implementado
Panel de la consultora (perfil, acceso al catálogo); panel del administrador es base mínima (perfil + cerrar sesión).

## 13. No implementado
Clientes, pedidos, consolidación, administración de pedidos, notificaciones, APK.

## 14. Validaciones realizadas
Login: correo vacío, formato inválido, contraseña vacía, credenciales incorrectas. Catálogo: sin resultados de búsqueda, sin campaña vigente, error de red.

## 15. Pruebas ejecutadas
| Prueba | Resultado |
|---|---|
| `flutter doctor` | OK |
| `flutter analyze` | OK (sin issues) |
| `flutter test` (13 pruebas: configuración, modelos, validadores, login, controlador del catálogo) | OK |
| Conexión real con Supabase; seed con 12 productos DEMO | OK |
| Login manual (6 casos) | Reportado sin fallos |
| Catálogo manual (8 casos: lista, promociones, agotado, búsqueda, filtro, sin resultados, detalle, cierre de sesión dentro del catálogo) | Reportado sin fallos |
Pendiente: carga de imágenes reales desde Storage (opcional, no reportada); RLS con datos propios y ajenos (Fase 4).

## 16. Errores conocidos / pendientes
- Productos DEMO sin imagen (`imagen_path` null) salvo que el desarrollador suba alguna.
- Búsqueda y filtros se ejecutan en el dispositivo sobre los productos de la campaña vigente.

## 17. Cómo ejecutar
`flutter run --dart-define-from-file=env.json`. Iniciar sesión con los usuarios DEMO.

## 18. Bitácora de Sprints

#### Fase 0 – Análisis del proyecto
**Estado:** Completado. Proyecto era la plantilla de Flutter; sin Supabase ni dependencias; `flutter doctor` sin incidencias.

#### Fase 1 – Arquitectura y diseño
**Estado:** Completado. Esquema SQL con RLS, `grants.sql` (omitido en el primer script y corregido tras `permission denied`), estructura MVC, configuración por `--dart-define`, tema, modelos, datos DEMO (12 productos, 2 usuarios). Aviso `anonKey` deprecado resuelto con `publishableKey`.

#### Fase 2 – Autenticación y roles
**Estado:** Completado. Login con validaciones, `AuthService`/`AuthController`, `AuthGate`, paneles base por rol, sesión persistente. Archivos: `validators.dart`, `auth_service.dart`, `auth_controller.dart`, `login_view.dart`, `auth_gate.dart`, `perfil_card.dart`, `consultora_home_view.dart`, `admin_home_view.dart`, `auth_test.dart`.

#### Fase 3 – Catálogo digital
**Estado:** Completado.
**Objetivo:** Consultar la campaña vigente y sus productos desde Supabase.
**Actividades realizadas:** servicio, controlador con búsqueda y filtros, tarjetas, detalle, imágenes desde Storage, navegación desde el panel, retorno al login si se cierra sesión dentro de una pantalla interna.
**Archivos creados:** `lib/core/utils/formatters.dart`, `lib/services/catalogo_service.dart`, `lib/controllers/catalogo_controller.dart`, `lib/views/shared/producto_imagen.dart`, `lib/views/consultora/{catalogo_view,producto_card,producto_detalle_view}.dart`, `test/catalogo_controller_test.dart`.
**Archivos modificados:** `lib/views/consultora/consultora_home_view.dart`, `lib/app.dart`.
**Base de datos:** lectura de `campanas` (vigente) y `productos`.
**Pruebas realizadas:** ver sección 15.
**Problemas encontrados:** ninguno reportado.
**Pendientes:** ninguno. (El botón "Agregar al pedido" se incorpora en la Fase 4.)

#### Fase 4 – Clientes y pedidos
**Estado:** Pendiente. Se entrega en dos partes: 4A clientes, 4B pedidos por cliente.

#### Fases 5 a 7
**Estado:** Pendiente.

## 19. Próximas tareas
1. Fase 4A: CRUD de clientes con validaciones.
2. Fase 4B: pedido por cliente (borrador), agregar productos desde el catálogo, cantidades, totales.
3. Fase 5: consolidación y envío con `enviar_pedido`.

## 20. Punto exacto donde continuar
Iniciar la Fase 4A: crear los archivos de clientes, ejecutar la migración SQL de teléfono único, `flutter analyze`, `flutter test` y probar con la consultora DEMO.