{{flutter_js}}
{{flutter_build_config}}

// CuidAgua usa su propio Service Worker (web/sw.js, registrado en index.html)
// con estrategias de caché por tipo de recurso. Por eso aquí NO se pasa
// `serviceWorkerSettings`: así Flutter no registra su worker genérico y no
// compiten dos workers por el mismo alcance.
_flutter.loader.load({
  onEntrypointLoaded: async function (engineInitializer) {
    const appRunner = await engineInitializer.initializeEngine();
    await appRunner.runApp();
  },
});
