# COMPONENTS.md — Inventario de componentes reutilizables

## XoloyFooter — [tipo: componente]
- Ruta: `lib/core/widgets/xoloy_footer.dart`
- Qué hace: pie de página con marca "Xoloy", slogan "Cobros CoDi sin comisión con Pey", accesos para cambiar entre modo Usuario/Tienda y abrir el Mapa, más el aviso de versión demo. Se coloca al final del scroll (no flota) y deja libre la zona del FAB.
- Cuándo usarlo: al final del contenido scrollable de pantallas principales que necesiten el cierre de marca y el cambio de modo (lo usan `home_usuario_screen.dart` y `home_tienda_screen.dart`).
- Cuándo NO usarlo: en pantallas secundarias (login, mapa, pagos, reseñas) o si se necesita un footer con otro contenido; tampoco como barra flotante o fija.

## RegisterHeader — [tipo: componente]
- Ruta: `lib/screens/register/widgets/register_header.dart`
- Qué hace: encabezado del flujo de registro: barra Painted Mesa con el logo y la marca XOLOY, título, subtítulo y (opcional) botón de atrás. Respetado por la escala de letra grande.
- Cuándo usarlo: en cualquier pantalla nueva dentro del flujo de registro (lo usan `register_screen.dart` y `register_usuario_screen.dart`), y como encabezado del login, que reutiliza el mismo componente (`login_header.dart`).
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

## XoloyPerfilCard — [tipo: componente]
- Ruta: `lib/core/widgets/xoloy_perfil_card.dart`
- Qué hace: tarjeta de perfil con giro 3D (520 ms): el frente muestra retrato, nombre, subtítulo, folio, modo y, si se pasa, categoría; el reverso enseña el código de referencia con su detalle. Gira con hover, toque y teclado (Tab + Enter/Espacio), se anuncia con `expanded` y respeta "reducir movimiento". La altura escala con el tamaño de letra para que el giro nunca cambie el tamaño de la caja.
- Cuándo usarlo: para presentar la identidad de una cuenta o negocio con un dato de verificación detrás (lo usa `perfil_screen.dart`).
- Cuándo NO usarlo: para listas de tarjetas, datos operativos (cobros, pedidos) o cuando el reverso no aporta nada; tampoco dentro de filas de alto flexible (`Spacer` necesita alto acotado).

## PagoConfirmado — [tipo: componente]
- Ruta: `lib/core/widgets/pago_confirmado.dart`
- Qué hace: comprobante de pago aprobado con entrada en tres tiempos (cae la tarjeta, se imprime el comprobante, aparece el monto y el check) en 1.2 s, una sola vez. Formatea pesos sin `intl`, anuncia "Pago confirmado por $X" al terminar y se salta la animación con "reducir movimiento".
- Cuándo usarlo: al cerrar un cobro CoDi/Pey o al verificar un adelanto (lo usa la demo de `pagos_screen.dart`).
- Cuándo NO usarlo: para estados pendientes o rechazados (hay `PagoRechazado`), en pantallas sin un monto real o como reemplazo de un `SnackBar` de confirmación breve.

## PagoRechazado — [tipo: componente]
- Ruta: `lib/core/widgets/pago_rechazado.dart`
- Qué hace: tarjeta de cobro no completado con un único gesto de sacudida (620 ms, sin bucle), el motivo en región viva y hasta dos salidas (`onReintentar`, `onRevisar`). Con "reducir movimiento" aparece ya quieta.
- Cuándo usarlo: cuando un cobro o adelanto no se pudo verificar y hay que explicar por qué y ofrecer recuperación (lo usa la demo de `pagos_screen.dart`).
- Cuándo NO usarlo: para errores de formulario o de red genéricos (usa el error del campo o un `SnackBar`), o cuando no hay nada que el usuario pueda corregir.

## formatearPesos — [tipo: util]
- Ruta: `lib/core/widgets/pago_confirmado.dart`
- Qué hace: formatea un `num` como pesos mexicanos con separador de miles y dos decimales (`1250` → `$1,250.00`), redondeando a centavos y aceptando negativos. Es a mano porque `intl` no está en `pubspec.yaml`.
- Cuándo usarlo: en cualquier texto de dinero del cliente (montos, saldos, totales de la demo de pagos).
- Cuándo NO usarlo: para fechas o cantidades no monetarias, ni si algún día se añade `intl` (ahí conviene su `NumberFormat`).

## AsistenteService — [tipo: util]
- Ruta: `lib/config/asistente_service.dart`
- Qué hace: cliente HTTP del asistente; ya no habla con Gemini, llama al proxy `POST /api/asistente/chat`. Se configura con `--dart-define=ASISTENTE_API_URL=<url>`, vacío = asistente apagado. Devuelve `ResultadoAsistente` con mensajes amigables para 400/429/502/503 y nunca lanza.
- Cuándo usarlo: en cualquier pantalla que necesite chatear con el asistente Xolito (lo usan `chat_screen.dart` y `business_assistant_chat_screen.dart`).
- Cuándo NO usarlo: para llamar directamente a un proveedor de IA (Gemini u otro) desde el cliente; esa integración vive solo en el backend.

## PanelIlustracion — [tipo: componente]
- Ruta: `lib/screens/register/widgets/panel_ilustracion.dart`
- Qué hace: panel de ilustración del registro en panel dividido. En pantalla ancha es el gran panel blanco izquierdo recortado con un borde derecho ondulado (curva orgánica, no recta) que muestra la ilustración del modo sobre una mancha de fondo suave, con título y descripción; en pantalla angosta (`compacto: true`) se apila arriba como banda compacta con esquinas inferiores redondeadas. La ilustración cambia con fundido corto al alternar el asset.
- Cuándo usarlo: en el lado izquierdo de la pantalla de registro dividida (`register_screen.dart`), cambiando `asset` según el modo (alebrije del usuario o kawaii de la tienda), y en el login, con el asset fijo `assets/principal_u.png` y sin switch (`login_screen.dart`).
- Cuándo NO usarlo: con alto sin acotado en su versión de panel completo (mide el alto disponible; en ese caso usa `compacto: true`), ni como contenido scrollable de una pantalla completa sin el marco dividido.

## RegistroUsuarioContenido — [tipo: componente]
- Ruta: `lib/screens/register_usuario/widgets/registro_usuario_contenido.dart`
- Qué hace: cuerpo completo del registro de usuario sin Scaffold ni encabezado: controladores, validación con `validarTelefono`, guardado del perfil (`Navigator.popUntil` a la raíz al terminar) y el formulario (`RegisterUsuarioForm`). Acepta un `pie` opcional que se pinta al final del formulario.
- Cuándo usarlo: dentro de cualquier marco que quiera el formulario de usuario — lo usan `RegisterUsuarioScreen` (ruta `/registro-usuario`) y el panel dividido de `RegisterScreen`.
- Cuándo NO usarlo: como pantalla completa por sí solo (no trae Scaffold, header ni fondo); para eso está `RegisterUsuarioScreen`.

## RegistroNegocioContenido — [tipo: componente]
- Ruta: `lib/screens/register_business/widgets/registro_negocio_contenido.dart`
- Qué hace: cuerpo completo del registro de negocio sin Scaffold ni header: controladores, geolocación con `Geolocator` + reverse geocode, validación, guardado (`_irATienda` al panel de tienda), entrada demo, la barra fija con "Entrar a mi tienda" y "Probar la Tienda Demo", y un `pie` opcional al final del formulario.
- Cuándo usarlo: dentro de cualquier marco que quiera el formulario de negocio — lo usan `RegisterBusinessScreen` (ruta `/registro-negocio`) y el panel dividido de `RegisterScreen`.
- Cuándo NO usarlo: como pantalla completa por sí solo (no trae Scaffold ni header); para eso está `RegisterBusinessScreen`.

## XoloyHeader — [tipo: componente]
- Ruta: `lib/core/widgets/xoloy_header.dart`
- Qué hace: barra superior con el logo, la marca "Xoloy", una etiqueta opcional del modo (`subtitulo`, p. ej. "Modo POS"), el control de letra grande (Aa) y el avatar, que cambia según el modo. La etiqueta se oculta cuando la marca no tiene hueco de sobra.
- Cuándo usarlo: en las pantallas principales de inicio (Usuario y Tienda), como primera pieza de la columna, antes del cuerpo desplazable.
- Cuándo NO usarlo: en flujos internos (registro, login, pagos, mapa, reseñas); ahí va `RegisterHeader` o el header propio de cada pantalla.
