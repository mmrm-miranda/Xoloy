# COMPONENTS.md — Inventario de componentes reutilizables

## XoloyFooter — [tipo: componente]
- Ruta: `lib/core/widgets/xoloy_footer.dart`
- Qué hace: pie de página con marca "Xoloy", slogan "Cobros CoDi sin comisión con Pey", accesos para cambiar entre modo Usuario/Tienda y abrir el Mapa, más el aviso de versión demo. Se coloca al final del scroll (no flota) y deja libre la zona del FAB.
- Cuándo usarlo: al final del contenido scrollable de pantallas principales que necesiten el cierre de marca y el cambio de modo (lo usan `home_usuario_screen.dart` y `home_tienda_screen.dart`).
- Cuándo NO usarlo: en pantallas secundarias (login, mapa, pagos, reseñas) o si se necesita un footer con otro contenido; tampoco como barra flotante o fija.

## RegisterHeader — [tipo: componente]
- Ruta: `lib/screens/register/widgets/register_header.dart`
- Qué hace: encabezado del flujo de registro: barra Painted Mesa con el logo y la marca XOLOY, título, subtítulo y (opcional) botón de atrás. Respetado por la escala de letra grande.
- Cuándo usarlo: en cualquier pantalla nueva dentro del flujo de registro (lo usan `register_screen.dart` y `register_usuario_screen.dart`).
- Cuándo NO usarlo: fuera del flujo de registro; para eso está `XoloyHeader` o el header propio de cada pantalla.

## validarTelefono — [tipo: util]
- Ruta: `lib/core/utils/validadores.dart`
- Qué hace: valida teléfonos mexicanos de 10 dígitos con o sin +52 (ignora espacios, guiones y paréntesis) y devuelve el mensaje de error o null. Un valor vacío pasa: quien pide campo obligatorio lo revisa aparte.
- Cuándo usarlo: en formularios que capturen teléfono o WhatsApp (lo usan el registro de usuario y el de negocio).
- Cuándo NO usarlo: para validaciones que no sean de teléfono (correo, CP, etc.) o si se necesita un formato internacional estricto.

## XoloyLugarCard — [tipo: componente]
- Ruta: `lib/core/widgets/xoloy_lugar_card.dart`
- Qué hace: tarjeta expandible de lugar o categoría: título en mayúsculas con relieve, ilustración central, descripción y, al abrirse (hover, toque o foco de teclado con Enter/Espacio), una lista breve de puntos clave con checks y un botón opcional. La ilustración crece con el alto disponible.
- Cuándo usarlo: para presentar de dos a cuatro lugares o categorías por pantalla, dentro de un contenedor de alto acotado (fila con `CrossAxisAlignment.stretch` o columna con `Expanded`). Lo usa `home_usuario_screen.dart`.
- Cuándo NO usarlo: con alto sin acotar (la ilustración es flexible y da error de layout), en listas largas o scroll infinito, en rejillas de seis o más ítems (queda apretada y con demasiada mecánica: para eso sirven las tarjetas simples de módulo de `home_tienda_screen.dart`), o si solo se necesita título y descripción sin expansión.

## XoloyHeader — [tipo: componente]
- Ruta: `lib/core/widgets/xoloy_header.dart`
- Qué hace: barra superior con el logo, la marca "Xoloy", una etiqueta opcional del modo (`subtitulo`, p. ej. "Modo POS"), el control de letra grande (Aa) y el avatar, que cambia según el modo. La etiqueta se oculta cuando la marca no tiene hueco de sobra.
- Cuándo usarlo: en las pantallas principales de inicio (Usuario y Tienda), como primera pieza de la columna, antes del cuerpo desplazable.
- Cuándo NO usarlo: en flujos internos (registro, login, pagos, mapa, reseñas); ahí va `RegisterHeader` o el header propio de cada pantalla.
