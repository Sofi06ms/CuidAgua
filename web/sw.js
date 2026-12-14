/*
 * Service Worker de CuidAgua.
 *
 * Estrategias de caché (detalle y justificación en docs/PWA.md):
 *   - App Shell (index.html, offline.html, íconos, manifest): precarga en `install`.
 *   - Navegación (abrir la app):           Network First  → index.html en caché → offline.html.
 *   - Código propio (JS, WASM, JSON):      Network First → copia en caché (siempre la versión
 *                                           más nueva; sin red, la guardada).
 *   - Imágenes y fuentes propias:          Stale-While-Revalidate (al instante y se actualizan
 *                                           en segundo plano).
 *   - Recursos externos versionados        Cache First (motor CanvasKit y fuentes de Google:
 *     (gstatic, fonts.googleapis):          su URL cambia con cada versión).
 *   - API GET (/api/...):                  Network First con tiempo límite → última respuesta
 *                                           guardada (modo offline).
 *   - API POST /api/reportes sin red:      se guarda en IndexedDB y se envía con Background
 *                                           Sync (o al volver `online` en navegadores sin él).
 *
 * Notificaciones: al enviarse un reporte pendiente y cuando aparece un aviso nuevo
 * de cortes o mantenimientos.
 */

const VERSION = 'cuidagua-v1';
const CACHE_SHELL = `${VERSION}-shell`;
const CACHE_ESTATICOS = `${VERSION}-estaticos`;
const CACHE_EXTERNOS = `${VERSION}-externos`;
const CACHE_API = `${VERSION}-api`;
const CACHES_ACTUALES = [CACHE_SHELL, CACHE_ESTATICOS, CACHE_EXTERNOS, CACHE_API];

const APP_SHELL = [
  './',
  'index.html',
  'offline.html',
  'manifest.json',
  'favicon.png',
  'flutter_bootstrap.js',
  'main.dart.js',
  'icons/Icon-192.png',
  'icons/Icon-512.png',
  'icons/Icon-maskable-192.png',
  'icons/Icon-maskable-512.png',
  'icons/apple-touch-icon.png',
];

const ORIGENES_EXTERNOS = ['www.gstatic.com', 'fonts.gstatic.com', 'fonts.googleapis.com'];
const TIEMPO_LIMITE_API_MS = 5000;
const SYNC_REPORTES = 'enviar-reportes';
const SYNC_AVISOS = 'revisar-avisos';

// ---------------------------------------------------------------- ciclo de vida

self.addEventListener('install', (evento) => {
  evento.waitUntil(
    caches.open(CACHE_SHELL).then((cache) =>
      // Uno por uno: si falta un archivo opcional, el resto se guarda igual.
      Promise.all(APP_SHELL.map((url) => cache.add(url).catch(() => null)))
    ).then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (evento) => {
  evento.waitUntil(
    caches.keys()
      .then((nombres) => Promise.all(
        nombres
          .filter((n) => n.startsWith('cuidagua-') && !CACHES_ACTUALES.includes(n))
          .map((n) => caches.delete(n))
      ))
      .then(() => self.clients.claim())
      .then(() => enviarPendientes())
  );
});

// ---------------------------------------------------------------- enrutamiento

self.addEventListener('fetch', (evento) => {
  const { request } = evento;
  const url = new URL(request.url);
  const esApi = url.pathname.includes('/api/');

  if (esApi) {
    if (request.method === 'GET') {
      evento.respondWith(networkFirstApi(evento));
    } else if (request.method === 'POST' && /\/api\/reportes\/?$/.test(url.pathname)) {
      evento.respondWith(enviarOEncolarReporte(request));
    }
    return; // Otros métodos (PATCH, DELETE, login) van directo a la red.
  }

  if (request.method !== 'GET') return;

  if (request.mode === 'navigate') {
    evento.respondWith(networkFirstNavegacion(request));
    return;
  }

  if (ORIGENES_EXTERNOS.includes(url.hostname)) {
    evento.respondWith(cacheFirst(request, CACHE_EXTERNOS));
    return;
  }

  if (url.origin === self.location.origin) {
    // Imágenes y fuentes propias casi no cambian: se sirven al instante.
    // El código (JS, WASM, JSON) siempre se pide primero a la red para no
    // ejecutar una versión vieja de la app (también evita problemas en
    // `flutter run`, donde el código cambia en cada recarga).
    const esMedio = /\.(png|jpe?g|gif|webp|svg|ico|ttf|otf|woff2?)$/i.test(url.pathname);
    evento.respondWith(esMedio
      ? staleWhileRevalidate(request, CACHE_ESTATICOS, evento)
      : networkFirstEstatico(request));
  }
});

// ---------------------------------------------------------------- estrategias

async function networkFirstNavegacion(request) {
  try {
    const respuesta = await fetch(request);
    const cache = await caches.open(CACHE_SHELL);
    cache.put('index.html', respuesta.clone());
    return respuesta;
  } catch (_) {
    return (await caches.match('index.html'))
      || (await caches.match('./'))
      || (await caches.match('offline.html'))
      || new Response('Sin conexión', { status: 503, headers: { 'Content-Type': 'text/plain; charset=utf-8' } });
  }
}

async function networkFirstEstatico(request) {
  const cache = await caches.open(CACHE_ESTATICOS);
  try {
    const respuesta = await fetch(request);
    if (respuesta && respuesta.ok) cache.put(request, respuesta.clone());
    return respuesta;
  } catch (_) {
    return (await cache.match(request)) || (await caches.match(request)) || Response.error();
  }
}

async function staleWhileRevalidate(request, nombreCache, evento) {
  const cache = await caches.open(nombreCache);
  const enCache = await cache.match(request) || await caches.match(request);
  const desdeRed = fetch(request)
    .then((respuesta) => {
      if (respuesta && respuesta.ok) cache.put(request, respuesta.clone());
      return respuesta;
    })
    .catch(() => null);
  if (enCache) {
    evento.waitUntil(desdeRed);
    return enCache;
  }
  return (await desdeRed) || Response.error();
}

async function cacheFirst(request, nombreCache) {
  const enCache = await caches.match(request);
  if (enCache) return enCache;
  try {
    const respuesta = await fetch(request);
    if (respuesta && (respuesta.ok || respuesta.type === 'opaque')) {
      const cache = await caches.open(nombreCache);
      cache.put(request, respuesta.clone());
    }
    return respuesta;
  } catch (_) {
    return Response.error();
  }
}

async function networkFirstApi(evento) {
  const { request } = evento;
  const cache = await caches.open(CACHE_API);
  try {
    const respuesta = await conTiempoLimite(fetch(request), TIEMPO_LIMITE_API_MS);
    if (respuesta.ok) {
      const anterior = await cache.match(request);
      await cache.put(request, respuesta.clone());
      if (esListaDeAvisos(request)) {
        evento.waitUntil(notificarAvisosNuevos(anterior, respuesta.clone()));
      }
    }
    return respuesta;
  } catch (_) {
    const enCache = await cache.match(request);
    if (enCache) return enCache;
    return respuestaJson(503, {
      exito: false,
      mensaje: 'Sin conexión. Esta información aún no estaba guardada en el dispositivo.',
      datos: null,
      errores: ['offline'],
    });
  }
}

function conTiempoLimite(promesa, ms) {
  return new Promise((resolver, rechazar) => {
    const temporizador = setTimeout(() => rechazar(new Error('tiempo agotado')), ms);
    promesa.then(
      (valor) => { clearTimeout(temporizador); resolver(valor); },
      (error) => { clearTimeout(temporizador); rechazar(error); }
    );
  });
}

function respuestaJson(estado, cuerpo) {
  return new Response(JSON.stringify(cuerpo), {
    status: estado,
    headers: { 'Content-Type': 'application/json; charset=utf-8' },
  });
}

// ---------------------------------------------------------------- reportes sin conexión (IndexedDB + Background Sync)

async function enviarOEncolarReporte(request) {
  const copia = request.clone();
  try {
    return await fetch(request);
  } catch (_) {
    const cuerpo = await copia.text();
    const encabezados = {};
    copia.headers.forEach((valor, nombre) => { encabezados[nombre] = valor; });
    await guardarPendiente({ url: copia.url, cuerpo, encabezados, creado: Date.now() });

    if (self.registration.sync) {
      try { await self.registration.sync.register(SYNC_REPORTES); } catch (_) { /* sin permiso */ }
    }
    return respuestaJson(201, {
      exito: true,
      mensaje: 'Sin conexión: tu reporte se guardó y se enviará en cuanto vuelva el internet.',
      datos: null,
      errores: [],
    });
  }
}

self.addEventListener('sync', (evento) => {
  if (evento.tag === SYNC_REPORTES) evento.waitUntil(enviarPendientes());
});

self.addEventListener('periodicsync', (evento) => {
  if (evento.tag === SYNC_AVISOS) evento.waitUntil(revisarAvisosEnSegundoPlano());
});

self.addEventListener('message', (evento) => {
  if (evento.data && evento.data.tipo === 'REINTENTAR_ENVIOS') {
    evento.waitUntil(enviarPendientes());
  }
});

let enviando = null;
function enviarPendientes() {
  // Evita dos envíos simultáneos de la misma cola (sync + online a la vez).
  if (!enviando) enviando = enviarPendientesAhora().finally(() => { enviando = null; });
  return enviando;
}

async function enviarPendientesAhora() {
  const pendientes = await leerPendientes();
  let enviados = 0;
  for (const p of pendientes) {
    let respuesta;
    try {
      respuesta = await fetch(p.url, { method: 'POST', headers: p.encabezados, body: p.cuerpo });
    } catch (_) {
      // Sigue sin red: se queda en la cola. Lanzar hace que Background Sync reintente.
      throw new Error('sin conexión');
    }
    await borrarPendiente(p.id);
    if (respuesta.ok) {
      enviados++;
    } else {
      await notificar('No se pudo enviar un reporte', {
        body: respuesta.status === 401
          ? 'Tu sesión expiró mientras estabas sin conexión. Inicia sesión y vuelve a enviarlo.'
          : 'La API rechazó el reporte guardado sin conexión. Vuelve a enviarlo desde la app.',
        tag: `reporte-error-${p.id}`,
      });
    }
  }
  if (enviados > 0) {
    await notificar('Reportes enviados', {
      body: enviados === 1
        ? 'Tu reporte guardado sin conexión ya se envió.'
        : `Tus ${enviados} reportes guardados sin conexión ya se enviaron.`,
      tag: 'reportes-sincronizados',
    });
    const clientes = await self.clients.matchAll({ includeUncontrolled: true });
    clientes.forEach((c) => c.postMessage({ tipo: 'REPORTES_SINCRONIZADOS', enviados }));
  }
}

// IndexedDB: base `cuidagua`, almacén `reportes-pendientes`.
function abrirBase() {
  return new Promise((resolver, rechazar) => {
    const solicitud = indexedDB.open('cuidagua', 1);
    solicitud.onupgradeneeded = () => {
      solicitud.result.createObjectStore('reportes-pendientes', { keyPath: 'id', autoIncrement: true });
    };
    solicitud.onsuccess = () => resolver(solicitud.result);
    solicitud.onerror = () => rechazar(solicitud.error);
  });
}

async function transaccion(modo, operacion) {
  const base = await abrirBase();
  return new Promise((resolver, rechazar) => {
    const tx = base.transaction('reportes-pendientes', modo);
    const resultado = operacion(tx.objectStore('reportes-pendientes'));
    tx.oncomplete = () => { base.close(); resolver(resultado && resultado.result); };
    tx.onerror = () => { base.close(); rechazar(tx.error); };
  });
}

const guardarPendiente = (registro) => transaccion('readwrite', (s) => s.add(registro));
const leerPendientes = () => transaccion('readonly', (s) => s.getAll()).then((r) => r || []);
const borrarPendiente = (id) => transaccion('readwrite', (s) => s.delete(id));

// ---------------------------------------------------------------- avisos nuevos

function esListaDeAvisos(request) {
  return /\/api\/avisos\/?$/.test(new URL(request.url).pathname);
}

function idsDeAvisos(json) {
  const datos = json && json.datos;
  const lista = Array.isArray(datos) ? datos : (datos && Array.isArray(datos.content) ? datos.content : []);
  return lista.filter((a) => a && a.id != null);
}

async function notificarAvisosNuevos(anterior, nueva) {
  if (!anterior) return; // Primera carga: no se notifica lo que ya existía.
  try {
    const antes = new Set(idsDeAvisos(await anterior.json()).map((a) => a.id));
    const nuevos = idsDeAvisos(await nueva.json()).filter((a) => !antes.has(a.id));
    for (const aviso of nuevos.slice(0, 3)) {
      await notificar(`Nuevo aviso: ${aviso.titulo || 'CuidAgua'}`, {
        body: aviso.mensaje || 'Hay un aviso nuevo de cortes o mantenimiento en tu zona.',
        tag: `aviso-${aviso.id}`,
      });
    }
  } catch (_) { /* respuesta no JSON: se ignora */ }
}

async function revisarAvisosEnSegundoPlano() {
  const cache = await caches.open(CACHE_API);
  const guardadas = (await cache.keys()).filter(esListaDeAvisos);
  for (const request of guardadas) {
    try {
      const anterior = await cache.match(request);
      const respuesta = await fetch(request);
      if (respuesta.ok) {
        await cache.put(request, respuesta.clone());
        await notificarAvisosNuevos(anterior, respuesta);
      }
    } catch (_) { /* sin conexión: se intentará en el siguiente ciclo */ }
  }
}

// ---------------------------------------------------------------- notificaciones

async function notificar(titulo, opciones) {
  if (typeof Notification === 'undefined' || Notification.permission !== 'granted') return;
  await self.registration.showNotification(titulo, {
    icon: 'icons/Icon-192.png',
    badge: 'icons/Icon-192.png',
    lang: 'es-MX',
    ...opciones,
  });
}

self.addEventListener('notificationclick', (evento) => {
  evento.notification.close();
  evento.waitUntil(
    self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then((ventanas) => {
      const abierta = ventanas.find((v) => 'focus' in v);
      return abierta ? abierta.focus() : self.clients.openWindow('./');
    })
  );
});
