// Service worker do BrewDex (#34, adaptado do iShinyDex): o app abre sem
// internet depois de um uso online. Guarda cada arquivo na primeira vez que
// é usado, sem lista fixa. Os dados não passam por aqui: ficam no
// localStorage.
//
// - Versionados (v/<hash>/, inclusive o motor em v/<hash>/canvaskit/): cache
//   primeiro. Nunca mudam: um build novo tem outro hash.
// - Resto do site (index.html, flutter_bootstrap.js, manifesto, ícones):
//   rede primeiro, conferida com o servidor, com o cache de reserva.
// - version.json: sempre da rede, sem cache (o workflow Pages confere a
//   publicação por ele).
// - Fontes dos caracteres que a Roboto não tem (→, ★), que o Flutter baixa
//   do fonts.gstatic.com: cache primeiro, num cache que sobrevive às versões
//   (iShinyDex #337). Sem elas, o "→" das extrações vira um quadrado offline.
// - O que não é GET passa direto.
'use strict';

// Trocado pelo hash do build (tool/build_pages.sh), como no
// flutter_bootstrap.js.
const VERSION = '__BUILD_VERSION__';
const APP_CACHE = `brewdex-app-${VERSION}`;
const FONTS_CACHE = 'brewdex-fonts';
const FONTS_HOST = 'fonts.gstatic.com';

self.addEventListener('install', (event) => {
  // O essencial para abrir offline já na primeira vez. Sem skipWaiting():
  // um worker que assumisse logo podia derrubar os downloads do boot no iOS
  // (iShinyDex #228). O novo espera a página pedir, depois do primeiro
  // quadro.
  event.waitUntil(
    caches
      .open(APP_CACHE)
      .then((cache) => cache.addAll(['./', 'flutter_bootstrap.js', 'manifest.json']))
      .catch(() => undefined),
  );
});

self.addEventListener('message', (event) => {
  if (event.data === 'skip-waiting') self.skipWaiting();
});

self.addEventListener('activate', (event) => {
  // Fica com a versão atual e a anterior: offline logo depois de uma
  // atualização, a anterior continua abrindo.
  event.waitUntil(
    caches
      .keys()
      .then((names) => {
        const apps = names.filter((n) => n.startsWith('brewdex-app-') && n !== APP_CACHE);
        return Promise.all(apps.slice(0, -1).map((n) => caches.delete(n)));
      })
      .then(() => self.clients.claim()),
  );
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);

  if (url.host === FONTS_HOST) {
    event.respondWith(cacheFirst(FONTS_CACHE, request));
    return;
  }
  if (url.origin !== self.location.origin) return;
  if (url.pathname.endsWith('/version.json')) return;

  if (/\/v\/[0-9a-f]+\//.test(url.pathname)) {
    event.respondWith(cacheFirst(APP_CACHE, request));
  } else {
    event.respondWith(networkFirst(APP_CACHE, request));
  }
});

async function cacheFirst(name, request) {
  const cache = await caches.open(name);
  const hit = await cache.match(request);
  if (hit) return hit;
  // Guardado por outra versão do worker: na primeira abertura de uma versão
  // nova, os arquivos dela vão para o cache do worker anterior. Copia para o
  // atual, que é o que fica quando o anterior for apagado.
  const old = await caches.match(request);
  if (old) {
    cache.put(request, old.clone());
    return old;
  }
  const response = await fetch(request);
  if (response.ok) cache.put(request, response.clone());
  return response;
}

async function networkFirst(name, request) {
  const cache = await caches.open(name);
  try {
    // 'no-cache': confere com o servidor (ETag) em vez de usar a cópia do
    // cache HTTP; o Pages manda max-age=600, e o index de até 10 minutos
    // atrás abriria o build anterior (iShinyDex #291).
    const response = await fetch(request, { cache: 'no-cache' });
    if (response.ok) cache.put(request, response.clone());
    return response;
  } catch (error) {
    // Offline: a última versão guardada, de qualquer versão do app.
    const hit = (await cache.match(request)) || (await caches.match(request));
    if (hit) return hit;
    throw error;
  }
}
