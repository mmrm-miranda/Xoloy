{{flutter_js}}
{{flutter_build_config}}
_flutter.loader.load({
  config: {
    // CanvasKit local (build/web/canvaskit/, que Flutter ya empaqueta) en
    // vez del CDN de Google (gstatic.com): si la red del usuario bloquea o
    // corta esa conexión, la app se queda en blanco para siempre sin este
    // cambio, porque el motor de renderizado nunca termina de cargar.
    canvasKitBaseUrl: "/canvaskit/",
  },
});
