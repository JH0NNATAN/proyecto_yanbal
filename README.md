# Yanbal Bolivia – App móvil de pedidos para consultoras

> **Único README del proyecto.** Es la bitácora técnica y la memoria de continuidad. Al abrir una conversación nueva con Claude web: pegar este README + los archivos de código necesarios + resultados de pruebas. Se reemplaza completo al cerrar cada fase.
> Última actualización: 30/11/2026 (cierre de Fase 4)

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
├─ supabase\ schema.sql, grants.sql, seed.sql, migracion_001_clientes.sql, pruebas_rls.sql
├─ lib\
│   ├─ main.dart, app.dart
│   ├─ core\config\app_config.dart
│   ├─ core\constants\app_constants.dart     (Roles, EstadosPedido, bucket)
│   ├─ core\theme\app_theme.dart
│   ├─ core\utils\ json_utils.dart, validators.dart, formatters.dart
│   ├─ models\ perfil, campana, producto, cliente, pedido, pedido_cliente
│   ├─ services\ supabase_service, auth_service, catalogo_service, cliente_service, pedido_cliente_service
│   ├─ controllers\ conexion_, auth_, catalogo_, cliente_, pedido_cliente_controller
│   └─ views\
│       ├─ auth\ login_view, auth_gate
│       ├─ consultora\ consultora_home_view, catalogo_view, producto_card, producto_detalle_view,
│       │              clientes_view, cliente_form_view, pedido_cliente_view, agregar_al_pedido_bar
│       ├─ admin\ admin_home_view
│       └─ shared\ estado_conexion_view, perfil_card, producto_imagen
└─ test\ widget_test, models_test, auth_test, catalogo_controller_test, clientes_test, pedido_cliente_controller_test
```

## 6. Configuración del entorno
`flutter doctor` sin problemas. Comandos: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run --dart-define-from-file=env.json`.

## 7. Configuración de Supabase
1. Proyecto Supabase creado por el desarrollador.
2. SQL Editor, en este orden: `schema.sql` → `grants.sql` → crear usuarios → `seed.sql` → `migracion_001_clientes.sql`.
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
- `enviar_pedido(campana_id)`: consolida y valida en una transacción; bloquea filas para evitar envíos duplicados.
Seguridad: RLS en todas las tablas + GRANTs mínimos (`anon` sin acceso). La consultora no inserta en `pedidos`: solo lo hace `enviar_pedido`. El administrador solo puede actualizar la columna `estado` de `pedidos`.

## 9. Módulos implementados
- Módulo 1 (Autenticación y sesiones): completado.
- Módulo 2 (Catálogo digital): completado.
- Módulo 3 (Gestión de clientes): completado.
- Módulo 4 (Registro y gestión de pedidos por cliente): completado.

## 10. Módulos que faltan
Consolidación y envío (Fase 5), Administración y Notificaciones (Fase 6), historial y seguimiento de la consultora (Fase 6), integración y APK (Fase 7).

## 11. Funcionalidades que ya funcionan
- Login con validación, sesión persistente, redirección por rol.
- Catálogo con búsqueda, filtro por categoría, promociones, agotados, detalle e imágenes desde Storage.
- Clientes: registrar, consultar, buscar, editar y eliminar (no se puede eliminar uno con pedidos); teléfono celular boliviano validado y sin duplicados.
- Pedido por cliente (borrador): agregar productos desde el catálogo con cantidad validada, sumar a un producto repetido, subir/bajar cantidad, quitar, vaciar; precios, subtotales y total calculados por el servidor; reglas de stock y disponibilidad validadas en app y en servidor.
- Aislamiento por consultora verificado con RLS.

## 12. Parcialmente implementado
Panel del administrador es base mínima (perfil + cerrar sesión).

## 13. No implementado
Consolidación y envío, historial, seguimiento, panel administrativo de pedidos, notificaciones, APK. El stock de productos no se descuenta al enviar pedidos (el control de inventario está fuera de alcance).

## 14. Validaciones realizadas
Login (correo, contraseña, credenciales); clientes (nombre, teléfono, duplicado, longitudes); pedidos (cantidad vacía, no numérica, 0, mayor al máximo, exceso de stock, producto agotado, suma con lo ya pedido).

## 15. Pruebas ejecutadas
| Prueba | Resultado |
|---|---|
| `flutter analyze` | OK (sin issues) |
| `flutter test` (28 pruebas: configuración, modelos, validadores, login, catálogo, clientes, pedido por cliente) | OK |
| Conexión real con Supabase; seed con 12 productos DEMO | OK |
| Login, catálogo, clientes (9 casos) y pedidos (10 casos) en dispositivo | Reportado sin fallos (tras corregir el recorte de mensajes de error en el selector de cantidad) |
| `pruebas_rls.sql` (consultora2 vs datos de consultora1) | OK: 0 clientes, 0 borradores y 0 detalles visibles; inserción a nombre ajeno bloqueada por RLS |

## 16. Errores conocidos / pendientes
- Los productos DEMO no tienen imagen salvo que el desarrollador suba alguna.
- El stock no se descuenta al enviar (limitación consciente).
- Historial y seguimiento de pedidos enviados aún no existen.

## 17. Cómo ejecutar
`flutter run --dart-define-from-file=env.json`. Iniciar sesión con los usuarios DEMO.

## 18. Bitácora de Sprints

#### Fase 0 – Análisis del proyecto
**Estado:** Completado. Proyecto era la plantilla de Flutter; sin Supabase ni dependencias.

#### Fase 1 – Arquitectura y diseño
**Estado:** Completado. Esquema SQL con RLS, `grants.sql` (omitido al inicio, corregido tras `permission denied`), estructura MVC, configuración por `--dart-define`, tema, modelos, datos DEMO. Aviso `anonKey` deprecado resuelto con `publishableKey`.

#### Fase 2 – Autenticación y roles
**Estado:** Completado. Login con validaciones, `AuthService`/`AuthController`, `AuthGate`, paneles base por rol, sesión persistente.

#### Fase 3 – Catálogo digital
**Estado:** Completado. Campaña vigente y productos desde PostgreSQL, búsqueda y filtros en el dispositivo, promociones, agotados, detalle, imágenes desde Storage.

#### Fase 4 – Clientes y pedidos por cliente
**Estado:** Completado.
**Objetivo:** Registrar clientes y armar pedidos individuales por cliente.
**Actividades realizadas:** CRUD de clientes con validaciones; migración de teléfono único; pedido en borrador por cliente; catálogo en modo selección; cantidades validadas; totales del servidor; prueba de aislamiento RLS.
**Archivos creados:** `supabase/migracion_001_clientes.sql`, `supabase/pruebas_rls.sql`, `lib/services/{cliente,pedido_cliente}_service.dart`, `lib/controllers/{cliente,pedido_cliente}_controller.dart`, `lib/views/consultora/{clientes_view,cliente_form_view,pedido_cliente_view,agregar_al_pedido_bar}.dart`, `test/{clientes,pedido_cliente_controller}_test.dart`.
**Archivos modificados:** `lib/core/utils/validators.dart`, `lib/views/consultora/{catalogo_view,producto_detalle_view,clientes_view,consultora_home_view}.dart`.
**Base de datos:** `clientes` (CRUD), `pedidos_cliente`, `detalle_pedido_cliente` (inserción, actualización y borrado con RLS y trigger de precios).
**Pruebas realizadas:** ver sección 15.
**Problemas encontrados:** mensaje de validación recortado en el campo de cantidad (resuelto mostrándolo en el cuadro de error de ancho completo).
**Pendientes:** ninguno.

#### Fase 5 – Consolidación y envío
**Estado:** Pendiente. Alcance: resumen de pedidos de clientes, consolidado por producto, total, confirmación, envío con `enviar_pedido`, fecha/hora, confirmación de recepción y bloqueo de doble envío.

#### Fases 6 y 7
**Estado:** Pendiente.

## 19. Próximas tareas
1. Fase 5: consolidar y enviar con `enviar_pedido`; validar campaña vigente y fecha de cierre en el servidor.
2. Fase 6: panel administrativo, cambio de estados, historial y seguimiento de la consultora, notificaciones.
3. Fase 7: integración, pruebas finales, APK y guion de demostración.

## 20. Punto exacto donde continuar
Iniciar la Fase 5: ejecutar `migracion_002_enviar_pedido.sql`, crear los archivos de consolidación y probar el envío con la consultora DEMO.