/*
 * Prueba automatizada del Service Worker de CuidAgua (web/sw.js) en Chromium.
 *
 * Copia web/ a una carpeta temporal, reemplaza el motor de Flutter por una app
 * simulada, levanta un servidor estático y una API falsa, y comprueba:
 *   1. El worker se registra y controla la página.
 *   2. El App Shell se oculta al pintar el primer cuadro.
 *   3. Se crean las cachés por estrategia.
 *   4. Un GET a la API funciona sin conexión (Network First → caché).
 *   5. Un POST de reporte sin conexión se guarda (201) en IndexedDB.
 *   6. El aviso "Sin conexión" aparece.
 *   7. La app vuelve a abrir sin conexión (App Shell en caché).
 *   8. Al volver la conexión, el reporte se reenvía con su token y la cola queda vacía.
 *
 * Uso (desde la raíz del repo):
 *   npm install --no-save playwright
 *   npx playwright install chromium
 *   node pruebas_pwa/probar_sw.js
 */
const fs = require('fs');
const os = require('os');
const path = require('path');
const http = require('http');
const { chromium } = require('playwright');

const raiz = path.resolve(__dirname, '..');
const sitio = fs.mkdtempSync(path.join(os.tmpdir(), 'cuidagua-pwa-'));
fs.cpSync(path.join(raiz, 'web'), sitio, { recursive: true });
fs.writeFileSync(path.join(sitio, 'flutter_bootstrap.js'),
  "var s=document.createElement('script');s.src='main.dart.js';document.body.appendChild(s);");
fs.writeFileSync(path.join(sitio, 'main.dart.js'),
  "document.body.insertAdjacentHTML('beforeend','<div id=app>App simulada</div>');" +
  "window.dispatchEvent(new Event('flutter-first-frame'));");

const PUERTO_WEB = 9100;
const PUERTO_API = 9101;
const API = `http://localhost:${PUERTO_API}`;
const recibidos = [];
const tipos = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.png': 'image/png' };

const web = http.createServer((q, r) => {
  let archivo = path.join(sitio, decodeURIComponent(q.url.split('?')[0]));
  if (archivo.endsWith(path.sep) || archivo.endsWith('/')) archivo = path.join(archivo, 'index.html');
  fs.readFile(archivo, (e, datos) => {
    if (e) { r.writeHead(404); return r.end(); }
    r.writeHead(200, { 'Content-Type': tipos[path.extname(archivo)] || 'application/octet-stream' });
    r.end(datos);
  });
}).listen(PUERTO_WEB);

const api = http.createServer((q, r) => {
  const h = {
    'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Headers': '*',
    'Access-Control-Allow-Methods': '*', 'Content-Type': 'application/json',
  };
  if (q.method === 'OPTIONS') { r.writeHead(204, h); return r.end(); }
  if (q.url.startsWith('/api/avisos')) {
    r.writeHead(200, h);
    return r.end(JSON.stringify({ exito: true, datos: [{ id: 1, titulo: 'Corte programado', mensaje: 'Prueba' }] }));
  }
  if (q.url.startsWith('/api/reportes') && q.method === 'POST') {
    let cuerpo = '';
    q.on('data', (c) => { cuerpo += c; });
    q.on('end', () => {
      recibidos.push({ token: q.headers.authorization, cuerpo });
      r.writeHead(201, h);
      r.end(JSON.stringify({ exito: true }));
    });
    return;
  }
  r.writeHead(404, h);
  r.end('{}');
}).listen(PUERTO_API);

let fallas = 0;
function comprobar(nombre, condicion, detalle = '') {
  console.log(`${condicion ? 'OK   ' : 'FALLA'} ${nombre}${detalle ? ` (${detalle})` : ''}`);
  if (!condicion) fallas++;
}

(async () => {
  const navegador = await chromium.launch();
  const contexto = await navegador.newContext({ serviceWorkers: 'allow' });
  const pagina = await contexto.newPage();
  try {
    await pagina.goto(`http://localhost:${PUERTO_WEB}/`);
    await pagina.waitForFunction(() => !!navigator.serviceWorker.controller, null, { timeout: 15000 }).catch(() => {});
    await pagina.reload();
    await pagina.waitForSelector('#app');

    comprobar('1. Service Worker controla la página', await pagina.evaluate(() => !!navigator.serviceWorker.controller));
    comprobar('2. App Shell se oculta al primer cuadro', await pagina.evaluate(() => {
      const s = document.getElementById('app-shell');
      return !s || s.classList.contains('oculto');
    }));

    const pedirAvisos = () => pagina.evaluate(async (url) => {
      const r = await fetch(`${url}/api/avisos`, { headers: { Authorization: 'Bearer prueba' } });
      return { estado: r.status, cuerpo: await r.text() };
    }, API);

    const enLinea = await pedirAvisos();
    const cachés = await pagina.evaluate(async () => (await caches.keys()).join(','));
    comprobar('3. Cachés por estrategia creadas',
      ['shell', 'estaticos', 'api'].every((c) => cachés.includes(`cuidagua-v1-${c}`)), cachés);

    await contexto.setOffline(true);
    const sinRed = await pedirAvisos();
    comprobar('4. API GET sin conexión responde desde caché',
      sinRed.estado === 200 && sinRed.cuerpo === enLinea.cuerpo, `HTTP ${sinRed.estado}`);

    const post = await pagina.evaluate(async (url) => {
      const r = await fetch(`${url}/api/reportes`, {
        method: 'POST',
        headers: { Authorization: 'Bearer prueba', 'Content-Type': 'application/json' },
        body: JSON.stringify({ descripcion: 'Fuga de prueba', categoria: 'fuga', colonia: 'Centro' }),
      });
      return r.status;
    }, API);
    comprobar('5. Reporte sin conexión se guarda en la cola', post === 201, `HTTP ${post}`);
    comprobar('6. Aviso "Sin conexión" visible',
      await pagina.evaluate(() => getComputedStyle(document.getElementById('estado-red')).display === 'block'));

    await pagina.reload();
    comprobar('7. La app abre sin conexión', await pagina.isVisible('#app'));

    await contexto.setOffline(false);
    await pagina.evaluate(() => navigator.serviceWorker.controller.postMessage({ tipo: 'REINTENTAR_ENVIOS' }));
    await pagina.waitForTimeout(2500);
    const pendientes = await pagina.evaluate(() => new Promise((resolver) => {
      const q = indexedDB.open('cuidagua', 1);
      q.onsuccess = () => {
        const c = q.result.transaction('reportes-pendientes').objectStore('reportes-pendientes').count();
        c.onsuccess = () => resolver(c.result);
      };
    }));
    comprobar('8. Al reconectar se reenvía el reporte con su token',
      recibidos.length === 1 && recibidos[0].token === 'Bearer prueba' && pendientes === 0,
      `recibidos=${recibidos.length}, pendientes=${pendientes}`);
  } finally {
    await navegador.close();
    web.close();
    api.close();
    fs.rmSync(sitio, { recursive: true, force: true });
  }
  console.log(fallas === 0 ? '\nTodas las pruebas del Service Worker pasaron.' : `\n${fallas} prueba(s) fallaron.`);
  process.exit(fallas === 0 ? 0 : 1);
})().catch((e) => { console.error(e); process.exit(1); });
