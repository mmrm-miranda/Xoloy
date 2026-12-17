# Decisiones del proyecto

Registro de decisiones de arquitectura, seguridad y UX. Las entradas no se
borran: si algo se reemplaza, se agrega una nueva que referencia la anterior.

---

## 2026-12-16 — Los formularios de registro se comparten entre la pantalla con switch y las rutas viejas

- **Decisión:** la lógica de registro (controladores, validación, guardado, geolocación) vive en widgets compartidos `RegistroUsuarioContenido` y `RegistroNegocioContenido`, montados por tres marcos: `RegisterScreen` (panel dividido con switch usuario/tienda), `RegisterUsuarioScreen` y `RegisterBusinessScreen` (las rutas que sigue usando Perfil).
- **Alternativas:** duplicar la lógica dentro de la pantalla nueva / unificar todo en una sola pantalla y borrar las viejas.
- **Motivo:** un solo lugar para el guardado sin duplicar código, y sin cambiar el flujo de Perfil, que navega a las rutas viejas. La opción unificada habría obligado a tocar `perfil_screen.dart` fuera del alcance pedido.
- **Propuesta:** usuario (aprobó conservar las pantallas viejas y compartir la lógica); implementación del equipo.

## 2026-12-14 — El `.env` deja de empaquetarse en el build web

- **Decisión:** las variables del cliente se inyectan con `--dart-define` / `--dart-define-from-file` y el `.env` ya no se declara como asset.
- **Alternativas:** seguir copiando `.env` a `assets/` (lo que había) / leerlo en runtime con `flutter_dotenv`.
- **Motivo:** `build/web/assets/.env` quedaba descargable por cualquiera y contenía `DATABASE_URL`, `SUPABASE_DB_PASSWORD`, `PEY_API_KEY`, `GOOGLE_CLIENT_SECRET`, `GEMINI_API_KEY`, `GOOGLE_MAPS_API_KEY` y `ORS_API_KEY`. En web todo valor inyectado acaba en el JavaScript público de todas formas, así que las claves privadas se quedan solo en el backend.
- **Propuesta:** equipo, a partir del hallazgo de seguridad.

## 2026-12-14 — El asistente de IA pasa por un proxy propio en el backend

- **Decisión:** el cliente llama a `POST /api/asistente/chat` en nuestro backend, que es el único que guarda la clave de Gemini.
- **Alternativas:** inyectar la clave de Gemini en el cliente (lo anterior) / llamar a Google directamente con una clave restringida por dominio / proxy en el backend.
- **Motivo:** una clave restringida por dominio sigue siendo visible en el navegador y se puede reutilizar desde otro origen; el proxy además permite límites de uso y prompts fijos, y deja la app funcionando con un `503` claro cuando el asistente está apagado.
- **Propuesta:** usuario (aprobó el contrato del proxy); implementación del equipo.

## 2026-12-14 — Prompts fijos por `intent` en el servidor

- **Decisión:** el cliente envía solo `intent` (`chat_general` | `registro_negocio`) y los turnos; las instrucciones de sistema viven en el backend.
- **Alternativas:** mandar el prompt desde el cliente / prompts por intent definidos en el servidor.
- **Motivo:** evita que el navegador inyecte instrucciones (prompt injection) y mantiene el tono, el alcance y el límite de tokens en un solo lugar. El esquema estricto de entrada rechaza campos extra con `400`.
- **Propuesta:** equipo.

## 2026-12-14 — El backend habla con Gemini por `fetch` nativo, sin SDK

- **Decisión:** una llamada REST a `generateContent` con `AbortSignal.timeout(...)`, sin librería de Google.
- **Alternativas:** `@google/generative-ai` (retirada) / `@google/genai` / `fetch` nativo.
- **Motivo:** no agregar dependencias nuevas ni apoyarse en un SDK deprecado; la API REST es estable y el cuerpo que usamos es pequeño (mensajes, `systemInstruction`, `generationConfig`).
- **Propuesta:** equipo.

## 2026-12-14 — Rate limit del asistente en memoria

- **Decisión:** 15 mensajes por minuto por IP, 300 al día por IP y 1000 al día en total, contados en memoria por proceso.
- **Alternativas:** Redis o `express-rate-limit` (dependencia nueva) / contador en memoria.
- **Motivo:** un solo proceso y tráfico de demo; alcanza para frenar abuso y responde `429` sin agregar infraestructura. Si el backend pasa a varias instancias, el contador debe moverse a un almacén compartido.
- **Propuesta:** equipo.

## 2026-12-14 — El cliente Dart usa `package:http` y un resultado tipado

- **Decisión:** `AsistenteService.responder(...)` devuelve `ResultadoAsistente` (`respuesta`, `datosNegocio`, `disponible`, `limiteAlcanzado`) y nunca lanza.
- **Alternativas:** `dio` (dependencia nueva) / propagar excepciones a la pantalla / resultado tipado.
- **Motivo:** `http` ya estaba en `pubspec.yaml`; el resultado tipado permite que las pantallas muestren un mensaje amable por código (`400`, `429`, `502`, `503`, red) y deja de exponer `$e` al usuario. El historial se recorta en el cliente con los mismos límites del servidor.
- **Propuesta:** equipo.

## 2026-12-14 — Se quita `google_generative_ai` del cliente

- **Decisión:** la dependencia sale de `pubspec.yaml` y se borra `lib/config/gemini_service.dart`.
- **Alternativas:** dejarla instalada sin uso.
- **Motivo:** después de la migración nada la importa, y mantenerla deja una vía directa a Gemini que puede reintroducir la fuga de la clave.
- **Propuesta:** equipo.

## 2026-12-14 — El chat del asistente ya no pregunta si eres local o turista

- **Decisión:** se elimina el paso de persona; queda un estado vacío único con accesos rápidos ("Comer rico", "Explorar", "Ir de compras", "Entretenimiento").
- **Alternativas:** mantener el paso de persona / estado vacío único.
- **Motivo:** el paso no cambiaba lo que el asistente podía hacer y alargaba el arranque de la conversación. De paso desaparece el `Row` con dos botones que podía desbordar en pantallas estrechas.
- **Propuesta:** usuario.

---

## Pendientes conocidos

- Rotar las claves que llegaron a estar publicadas (Gemini, Pey, Google OAuth, Maps, ORS y la contraseña de Supabase) y republicar el sitio.
- El campo `details` que devuelve zod en los `400` viene en inglés; si la interfaz llega a mostrarlo, hay que traducirlo.
- Los endpoints de alta/edición de catálogo (`POST`/`PATCH /api/empresas/:id/productos`, `/categorias`) no tienen `requireAuth`: cualquiera puede editar el catálogo de cualquier negocio, no solo el que seleccionó en el POS. Es la misma raíz que la falta de registro/auth real (Fase 3); decisión del usuario (2026-12-16): dejarlo así para el hackathon y resolverlo junto con Fase 3, no antes.
