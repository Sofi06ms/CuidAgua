# CuidAgua como PWA

Este documento explica cómo CuidAgua funciona como **Progressive Web App**: arquitectura, App Shell, Service Worker, modo sin conexión, notificaciones, uso de hardware, seguridad, pruebas y despliegue. Al final hay una tabla que relaciona cada punto con la rúbrica del proyecto.

## 1. Arquitectura

```mermaid
flowchart LR
    subgraph Dispositivo["Navegador o celular"]
        UI["App Flutter<br/>ciudadano (lib/main.dart)<br/>panel (lib/main_admin.dart)"]
        SW["Service Worker<br/>web/sw.js"]
        C[("Cache Storage")]
        IDB[("IndexedDB<br/>reportes-pendientes")]
        SS[("Almacenamiento seguro<br/>sesión y token")]
        UI --> SW
        SW --- C
        SW --- IDB
        UI --- SS
    end
    SW -->|HTTPS + JWT| API["API REST<br/>Spring Boot 3 · Java 21"]
    API --> KC["Keycloak 26<br/>OAuth2 / JWT"]
    API --> DB[("PostgreSQL 16<br/>Flyway V1–V3")]
```

| Capa | Tecnología | Responsabilidad |
|---|---|---|
| Interfaz | Flutter (web y Android) | Pantallas del ciudadano y panel de administración, diseño responsivo |
| Capa PWA | `web/manifest.json`, `web/index.html`, `web/sw.js` | Instalación, App Shell, caché, offline, sincronización y notificaciones |
| API | Spring Boot, Spring Security (Resource Server) | Reglas de negocio, validación, roles `ADMIN`, `PERSONAL` y `CIUDADANO` |
| Identidad | Keycloak | Emisión y validación de tokens JWT |
| Datos | PostgreSQL + Flyway | Esquema versionado y datos |

**Patrones de diseño usados:**
- **Repository / Service / Controller** en la API (capas separadas por módulo: `reporte`, `aviso`, `usuario`, `zona`, `colonia`).
- **DTO** para entrada y salida (`ReporteRequest`, `ReportePublicoResponse`…), con una respuesta uniforme `{exito, mensaje, datos, errores}`.
- **Fachada de servicio** en la app (`ApiService`), que centraliza URL, token y manejo de errores.
- **App Shell** y **Service Worker** como capa de red intermedia en la web.

## 2. App Shell

`web/index.html` pinta con HTML y CSS, antes de que cargue el motor de Flutter, el esqueleto visual de la app: el fondo con los colores de la marca, el logo, el nombre y una barra de carga.

- Aparece al instante, incluso sin conexión, porque está precargado en la caché.
- Se quita con una transición cuando Flutter emite el evento `flutter-first-frame`.
- Un aviso fijo, **"Sin conexión"**, aparece cuando el navegador pierde la red (`online` / `offline`).

`web/flutter_bootstrap.js` arranca Flutter **sin** su Service Worker genérico, para que solo exista el worker de CuidAgua.

## 3. Web App Manifest

`web/manifest.json` define:
- Nombre, nombre corto y descripción en español (`lang: es-MX`).
- Íconos propios de 192 y 512 px, en versión normal y *maskable* (Android adaptativo), más `apple-touch-icon` para iOS.
- `display: standalone`, `theme_color` y `background_color`, que Android usa para la **splash screen**.
- `start_url`, `scope` e `id`.
- Atajo **"Nuevo reporte"** (clic largo en el ícono instalado).

Con esto la app es **instalable** desde Chrome, Edge y Android ("Instalar app" / "Agregar a la pantalla de inicio").

## 4. Service Worker y estrategias de caché

Archivo: `web/sw.js`. Las cachés llevan versión (`cuidagua-v1-…`) y las versiones viejas se borran en `activate`.

| Recurso | Estrategia | Por qué |
|---|---|---|
| App Shell (`index.html`, `offline.html`, íconos, manifest, `main.dart.js`) | **Precarga** en `install` | La app abre sin conexión desde la primera visita |
| Navegación (abrir la app o recargar) | **Network First** → `index.html` en caché → `offline.html` | Siempre la versión más nueva si hay red; si no, la guardada |
| Código propio (`main.dart.js`, WASM, JSON de assets) | **Network First** → copia en caché | Nunca se ejecuta una versión vieja de la app; sin red se usa la guardada |
| Imágenes y fuentes propias | **Stale-While-Revalidate** | Se muestran al instante desde la caché y se actualizan en segundo plano |
| Motor CanvasKit y fuentes (`gstatic`, `fonts.googleapis`) | **Cache First** | Sus URL cambian con cada versión, así que lo guardado nunca queda viejo |
| API `GET /api/...` | **Network First** con límite de 5 s → última respuesta guardada | Datos frescos con red; sin red se ven los últimos reportes y avisos |
| API `POST /api/reportes` sin red | **Cola en IndexedDB + Background Sync** | El ciudadano puede reportar aunque no tenga señal |

Las demás operaciones (login, cambiar estado, publicar o borrar avisos) van directo a la red: son acciones del personal que deben confirmarse en el momento.

## 5. Almacenamiento local y sincronización

- **IndexedDB** (`cuidagua` → `reportes-pendientes`): guarda cada reporte enviado sin conexión, con su token y su cuerpo JSON. La app recibe `201` y avisa al usuario que se enviará después.
- **Background Sync** (`sync` con etiqueta `enviar-reportes`): Chrome y Edge reintentan solos cuando vuelve la red, aunque la pestaña esté cerrada.
- **Respaldo para Firefox y Safari**: al volver el evento `online`, la página pide al worker reenviar la cola.
- **Periodic Background Sync** (`revisar-avisos`): si la app está instalada y el navegador lo permite, revisa los avisos cada hora.
- **Cache Storage**: últimas respuestas de la API para el modo offline.
- **Almacenamiento seguro** (`flutter_secure_storage`): la sesión (token de acceso y de renovación), cifrada en Android y aislada por origen en la web.

## 6. Notificaciones

El Service Worker muestra notificaciones del sistema (`showNotification`) cuando:
- se envían los reportes que estaban en cola ("Reportes enviados"), o falla alguno (por ejemplo, si la sesión expiró);
- aparece un **aviso nuevo** de corte o mantenimiento al consultar `/api/avisos`, en primer plano o con Periodic Sync.

El permiso se pide con el primer toque del usuario, porque los navegadores bloquean la solicitud sin interacción. Al tocar la notificación se abre o enfoca la app.

> Para notificaciones push con la app cerrada desde el servidor (Web Push / FCM), el siguiente paso sería guardar la suscripción del navegador en la API y enviar con claves VAPID o Firebase Cloud Messaging.

## 7. Hardware del dispositivo: GPS

En **Nuevo reporte**, el botón **"Agregar mi ubicación (GPS)"** usa el paquete `geolocator`:
1. Verifica que el servicio de ubicación esté activo.
2. Pide el permiso (en web, el diálogo del navegador; en Android, `ACCESS_FINE_LOCATION` y `ACCESS_COARSE_LOCATION`, declarados en `AndroidManifest.xml`).
3. Si el usuario niega el permiso, la app no falla: muestra un mensaje y puede escribir la calle a mano.
4. Envía `latitud` y `longitud` (6 decimales) a la API, que las valida (−90 a 90 y −180 a 180) y las guarda en la tabla `reportes`.

En la web, la geolocalización solo funciona en **HTTPS** o `localhost`.

## 8. Seguridad

| Medida | Dónde |
|---|---|
| Autenticación OAuth2 con JWT firmados (Keycloak) | API, `SecurityConfig` |
| Autorización por rol (`ADMIN`, `PERSONAL`, `CIUDADANO`) en cada endpoint | API |
| Respuesta pública anonimizada (sin datos personales) para usuarios no autenticados | `ReportePublicoResponse` |
| Contraseñas solo en Keycloak, nunca en la base de la API | Diseño de la base |
| Tokens en almacenamiento seguro, no en texto plano | `SesionGuardada` |
| Secretos por variables de entorno (`.env`, ignorado por Git) y `.env.example` sin valores reales | Raíz del repo |
| La API rechaza el secreto de desarrollo de Keycloak cuando `cuidagua.keycloak.secret-desarrollo-permitido=false` (producción) | `KeycloakClient` |
| HTTPS en el despliegue público (túnel de Cloudflare + hosting con certificado) | Sección 10 |
| Permisos de hardware pedidos solo al usarse y con alternativa si se niegan | GPS |

## 9. Pruebas

| Tipo | Herramienta | Cantidad | Cómo se corre |
|---|---|---|---|
| Unitarias y de controladores (API) | JUnit 5, MockMvc | 85+ | `cd backend && mvn verify` |
| Integración con PostgreSQL real y migraciones Flyway | Spring Boot Test | incluidas arriba | `mvn verify` (contenedor `db` activo) |
| Validación de la base (esquema vs. Flyway, datos y consultas) | Bash + psql | 8 grupos de checks | `database/pruebas/validar_bd.sh` |
| Unitarias y de widgets (app) | `flutter test` | 40 | `flutter test` |
| Análisis estático | `flutter analyze` | — | `flutter analyze` |
| Service Worker, offline y Background Sync | Playwright (Chromium) | 8 | `node pruebas_pwa/probar_sw.js` |
| Entorno integrado (PostgreSQL + Keycloak + API) | Docker Compose | — | `docker compose up -d --build` |
| Auditoría PWA | Lighthouse | — | Ver abajo |

Todas, menos Lighthouse, corren automáticamente en **GitHub Actions** (`backend-ci.yml`, `database-ci.yml`, `pwa-ci.yml` y `docker-image.yml`) en cada PR.

### Auditoría Lighthouse

1. Compilar la versión de producción:
   ```bash
   flutter build web --release -t lib/main.dart --dart-define=API_URL=http://localhost:8080/api
   ```
2. Servirla localmente:
   ```bash
   npx http-server build/web -p 5500 -c-1
   ```
3. Abrir `http://localhost:5500` en Chrome → **F12 → Lighthouse** → modo *Navigation*, dispositivo *Mobile* → categorías Performance, Accessibility, Best Practices y SEO → **Analyze page load**.
4. Guardar el reporte (menú ⋮ → *Save as HTML*) en `docs/lighthouse/` y anotar los resultados:

| Categoría | Puntuación |
|---|---|
| Performance | _pendiente_ |
| Accessibility | _pendiente_ |
| Best Practices | _pendiente_ |
| SEO | _pendiente_ |
| PWA instalable (pestaña *Application → Manifest*) | _pendiente_ |

## 10. Despliegue público con HTTPS

La API, Keycloak y PostgreSQL corren con Docker Compose. Para exponerlos con HTTPS sin servidor de pago:

1. **API pública** con Cloudflare Tunnel (gratis):
   ```bash
   cd backend && docker compose up -d
   cloudflared tunnel --url http://localhost:8080
   ```
   Da una dirección `https://<algo>.trycloudflare.com`.
2. **Compilar la web** apuntando a esa API:
   ```bash
   flutter build web --release -t lib/main.dart --dart-define=API_URL=https://<algo>.trycloudflare.com/api
   ```
   (Para el panel: `-t lib/main_admin.dart`.)
3. **Publicar** la carpeta `build/web` en Netlify (arrastrándola a https://app.netlify.com/drop) o en Firebase Hosting (`firebase deploy`). Ambos sirven por HTTPS con certificado.
4. **APK release** con la misma dirección:
   ```bash
   flutter build apk --release -t lib/main.dart --dart-define=API_URL=https://<algo>.trycloudflare.com/api
   ```
   El workflow `android-apk.yml` (PR #24) también compila el APK en GitHub si se define la variable de repositorio `API_BASE_URL`.

> La dirección del túnel cambia cada vez que se reinicia `cloudflared`, y la API solo responde mientras el equipo que la ejecuta esté encendido. Para producción se recomienda un servidor con dominio propio.

## 11. Relación con la rúbrica

| Criterio | Evidencia en el repositorio |
|---|---|
| 1.1 Git, metodología y versionamiento | GitFlow (`main`, `develop`, `feature/*`, `fix/*`), PRs con revisión, ramas protegidas, `docs/GESTION_SCRUM.md`, `docs/DECISIONES_TECNICAS.md`, este documento |
| 1.2 Arquitectura y UI/UX | App Shell (§2), diseño responsivo (panel con menú lateral en escritorio y app móvil), arquitectura (§1) |
| 2.1 Service Worker y Manifest | `web/manifest.json` (§3), `web/sw.js` con 4 estrategias (§4), instalable |
| 2.2 Offline, almacenamiento y notificaciones | IndexedDB + Background Sync + Periodic Sync (§5), notificaciones (§6) |
| 3.1 APIs y servicios | API REST propia con OAuth2/JWT, JSON uniforme, manejo de errores, CI con PostgreSQL real |
| 3.2 Seguridad y hardware | Seguridad (§8), GPS con manejo de permisos (§7) |
| 4.1 Pruebas | Plan y resultados (§9), CI automático, Lighthouse |
| 4.2 Despliegue | HTTPS público (§10), APK release, imagen Docker del backend en GitHub Actions |
