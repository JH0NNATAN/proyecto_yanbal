# Yanbal Bolivia – App móvil de pedidos para consultoras

> **Único README del proyecto.** Es la bitácora técnica y la memoria de continuidad. Al abrir una conversación nueva con Claude web: pegar este README + los archivos de código necesarios + resultados de pruebas. Se reemplaza completo al cerrar cada fase.
> Última actualización: 30/11/2026

## 1. Descripción general
App móvil Android con catálogo digital, registro y envío de pedidos en línea y notificaciones de estado, con arquitectura cliente-servidor y metodología Scrum, para las consultoras de Yanbal Bolivia (Llallagua, Potosí).

## 2. Objetivo
Digitalizar consulta de catálogo, pedidos por cliente, consolidación por campaña, envío y seguimiento. Alcance: **prototipo funcional y demostrable** (presentación académica). Excluido: pagos, facturación SIN, GPS, inventario industrial, comisiones multinivel, chat, iOS.

## 3. Tecnologías
Flutter 3.41.9 / Dart (SDK ^3.11.5), Supabase (Auth, Storage, Realtime, PostgREST), PostgreSQL con RLS, `supabase_flutter` (única dependencia agregada hasta ahora), Git/GitHub, VS Code, PowerShell. Pendientes de agregar cuando se usen: `flutter_local_notifications` (requiere configuración extra en Android) y, si hace falta, `shared_preferences` (la sesión ya la persiste `supabase_flutter`).
Trabajo por chat con Claude web: Claude entrega archivos y el desarrollador los guarda, ejecuta y reporta resultados.

## 4. Arquitectura
Cliente-servidor con MVC:
- `lib/models/`: entidades (`fromJson`).
- `lib/views/`: pantallas.
- `lib/controllers/`: lógica y estado (`ChangeNotifier`).
- `lib/services/`: acceso a Supabase.
- `lib/core/`: configuración, constantes, tema, utilidades (rutas pendientes, Fase 2).

## 5. Estructura actual
```
D:\yanbal_pedidos
├─ .vscode\launch.json            (ejecuta con --dart-define-from-file=env.json)
├─ env.json                       (NO se sube a Git; URL y anon/publishable key)
├─ env.example.json
├─ supabase\
│   ├─ schema.sql                 (tablas, triggers, funciones, RLS, storage, realtime)
│   ├─ grants.sql                 (permisos de tabla para 'authenticated')
│   └─ seed.sql                   (datos DEMO + promoción del admin)
├─ lib\
│   ├─ main.dart                  (inicializa Supabase si hay credenciales)
│   ├─ app.dart                   (MaterialApp y tema)
│   ├─ core\config\app_config.dart
│   ├─ core\constants\app_constants.dart   (Roles, EstadosPedido)
│   ├─ core\theme\app_theme.dart
│   ├─ core\utils\json_utils.dart
│   ├─ models\ perfil, campana, producto, cliente, pedido, pedido_cliente
│   ├─ services\supabase_service.dart
│   ├─ controllers\conexion_controller.dart
│   └─ views\shared\estado_conexion_view.dart   (pantalla temporal de prueba)
└─ test\ widget_test.dart, models_test.dart
```

## 6. Configuración del entorno
`flutter doctor` sin problemas (Flutter 3.41.9, Android SDK 36.1).
Comandos: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run --dart-define-from-file=env.json`.

## 7. Configuración de Supabase
1. Proyecto creado por el desarrollador (región São Paulo recomendada).
2. SQL Editor, en este orden: `schema.sql` → `grants.sql` → crear usuarios → `seed.sql`.
3. Usuarios (Authentication → Users → Add user, con *Auto Confirm User*): `consultora.demo@example.com` y `admin.demo@example.com`. Las contraseñas las guarda el desarrollador (no se comparten). `seed.sql` convierte al segundo en administrador.
4. `env.json` con `SUPABASE_URL` y `SUPABASE_ANON_KEY` (clave anon/publishable; **nunca** `service_role`).
5. Imágenes: el bucket `productos` existe; la subida de imágenes está pendiente (Fase 3).

## 8. Esquema de la base de datos
Tablas: `perfiles` (rol consultora/administrador), `campanas` (una sola vigente), `productos` (precio, promoción, stock opcional, disponibilidad, imagen), `clientes`, `pedidos` (general; estados Recibido, Verificado, En Preparación, Despachado), `detalle_pedido`, `pedidos_cliente` (borrador/consolidado), `detalle_pedido_cliente`.
Funciones y triggers:
- `is_admin()`
- `handle_new_user()`: todo usuario nuevo nace como consultora.
- `proteger_perfil()`: impide cambiar rol/estado/id desde la app.
- `fijar_precio_detalle()`: precio y stock validados en el servidor.
- `enviar_pedido(campana_id)`: consolida y valida en una transacción; bloquea filas para evitar envíos duplicados.
Seguridad: RLS en todas las tablas + GRANTs mínimos (`anon` sin acceso). La consultora no inserta en `pedidos`: solo lo hace `enviar_pedido`. El administrador solo puede actualizar la columna `estado` de `pedidos`.

## 9–13. Módulos y funcionalidades
- **Funciona (verificado por el desarrollador):** la app inicia; sin credenciales muestra "Configuración pendiente"; con credenciales conecta a Supabase y la prueba confirma que la tabla `campanas` existe y que el acceso sin sesión está denegado.
- **Parcial:** modelos de datos escritos (con tests); datos DEMO entregados (pendiente confirmar su ejecución).
- **Pendiente:** Autenticación, Catálogo, Clientes, Pedidos, Consolidación y envío, Administración, Notificaciones. Rutas y navegación (Fase 2, junto con la protección por rol).

## 14–15. Validaciones y pruebas
| Prueba | Resultado |
|---|---|
| `flutter doctor` | OK |
| `flutter test` (widget de configuración pendiente) | OK (reportado) |
| `flutter analyze` | solo avisaba de `anonKey` deprecado; corregido a `publishableKey` (reportado OK) |
| Botón "Probar conexión" con credenciales reales | OK: "tabla campanas existe; acceso sin sesión denegado" |
| `models_test.dart` (3 pruebas) | **Pendiente de ejecutar** |
| `seed.sql` y usuarios DEMO | **Pendiente de confirmar** |

## 16. Errores conocidos / pendientes
- Faltó `grants.sql` en el esquema original (error `permission denied`); ya resuelto con `grants.sql`.
- Falta comprobar RLS con sesiones reales (se hará en Fase 2/4).
- Falta subir imágenes de productos (`imagen_path` es null en los datos DEMO).

## 17. Cómo ejecutar
`flutter run --dart-define-from-file=env.json` (la pantalla actual es solo de prueba de conexión; el login llega en la Fase 2).

## 18. Bitácora de Sprints

#### Fase 0 – Análisis del proyecto
**Estado:** Completado.
**Objetivo:** Conocer el estado inicial.
**Actividades realizadas:** Revisión de estructura (`tree /F /A`), `pubspec.yaml`, `main.dart` y `flutter doctor` aportados por el desarrollador.
**Archivos creados / modificados:** ninguno.
**Funcionalidades implementadas:** ninguna.
**Base de datos:** ninguna.
**Pruebas realizadas:** `flutter doctor` sin incidencias.
**Problemas encontrados:** proyecto era la plantilla de Flutter; sin Supabase ni dependencias.
**Pendientes:** ninguno.
**Siguiente paso:** Fase 1.

#### Fase 1 – Arquitectura y diseño
**Estado:** En progreso (falta confirmar seed, usuarios y tests de modelos).
**Objetivo:** Esquema con seguridad, estructura MVC, configuración segura, tema y modelos.
**Actividades realizadas:** esquema SQL y RLS; permisos; estructura MVC; configuración por `--dart-define`; tema; pantalla de prueba de conexión; modelos; datos DEMO.
**Archivos creados:** `supabase/schema.sql`, `supabase/grants.sql`, `supabase/seed.sql`, `env.example.json`, `.vscode/launch.json`, `lib/app.dart`, `lib/core/*`, `lib/models/*`, `lib/services/supabase_service.dart`, `lib/controllers/conexion_controller.dart`, `lib/views/shared/estado_conexion_view.dart`, `test/models_test.dart`.
**Archivos modificados:** `lib/main.dart`, `test/widget_test.dart`, `.gitignore` (env.json), `pubspec.yaml` (supabase_flutter).
**Funcionalidades implementadas:** conexión verificada con Supabase.
**Base de datos:** `schema.sql` ejecutado (la tabla `campanas` existe) y `grants.sql` aplicado. `seed.sql` entregado, pendiente de confirmar.
**Pruebas realizadas:** ver tabla de la sección 14–15.
**Problemas encontrados:** ver sección 16.
**Pendientes:** confirmar `seed.sql` y usuarios; ejecutar `models_test.dart`; commit en Git.
**Siguiente paso:** Fase 2 (autenticación).

#### Fase 2 – Autenticación
**Estado:** Pendiente.
Alcance: login con validaciones, Supabase Auth, lectura del perfil y rol, redirección por rol, persistencia de sesión, cierre de sesión, rutas protegidas.

#### Fases 3 a 7
**Estado:** Pendiente.

## 19. Próximas tareas
1. Confirmar `seed.sql` y tests de modelos; hacer commit.
2. Fase 2: `AuthService`, `AuthController`, pantalla de login con validaciones, redirección por rol, rutas.
3. Fase 3: catálogo (consulta de productos, búsqueda, filtros, imágenes).

## 20. Punto exacto donde continuar
Ejecutar `seed.sql` en Supabase, correr `flutter analyze` y `flutter test`, y reportar los resultados. Después se inicia la Fase 2.