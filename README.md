# corbro (Flutter Web)

### 🎥 [Ver video de demostración](https://youtu.be/Mobdi7geX4A)

Base web en Flutter derivada de `negocios_locales`, limpiada y adaptada para ejecutarse en navegador (sin carpetas ni plugins exclusivos de móvil/escritorio).

## Negocios de ejemplo (demo)

El proyecto de Supabase ya tiene 3 negocios reales cargados (no inventados en el cliente) para que cualquiera pueda probar la app de punta a punta desde Modo Usuario → "Explorar" → "Cerca de ti":

| Negocio | Categoría | Productos |
|---|---|---|
| **Café Xolo** | Cafetería | Latte de olla ($55), Americano ($42), Concha de vainilla ($28) |
| **Mercado La Milpa** | Abarrotes | Canasta de temporada ($95), Miel de abeja 500 ml ($120) |
| **Tacos del Barrio** | Restaurante | Taco al pastor ($22), Taco de setas ($28), Agua de jamaica ($25) |

Búscalos por nombre (ej. "tacos") en el buscador de "Cerca de ti", o filtra por categoría. Al entrar a un negocio puedes **chatear con Xolito** para armar un pedido de su catálogo real y mandarlo por WhatsApp (ver [lib/screens/negocio](lib/screens/negocio)). Esquema y seed completos en [supabase/migrations](supabase/migrations) (ya aplicados al proyecto real).

## Requisitos

- Flutter SDK (`>= 3.11.1` de Dart) con soporte Web habilitado (`flutter config --enable-web`)
- Google Chrome o Edge para desarrollo local

## Configuración

1. Crea un archivo `.env` a partir de `.env.example` con tus llaves reales (está en `.gitignore`, nunca se commitea):
   ```powershell
   Copy-Item .env.example .env
   ```
2. El cliente no lee `.env` en runtime ni lo empaqueta: las variables se inyectan al compilar/ejecutar con `--dart-define-from-file=.env` (Flutter acepta el formato `.env` ahí):
   ```powershell
   flutter run -d chrome --dart-define-from-file=.env
   flutter build web --dart-define-from-file=.env
   ```
   Sin ese flag la app arranca igual; el asistente de IA avisa que no está configurado.
3. En web, cualquier valor inyectado acaba en el JavaScript público. Las claves privadas (`DATABASE_URL`, `PEY_API_KEY`, `GOOGLE_CLIENT_SECRET`, `SUPABASE_DB_PASSWORD`, `GEMINI_API_KEY`) van solo al backend; para la app usa únicamente claves restringidas por dominio (por ejemplo, Google Maps) y la URL del backend (`ASISTENTE_API_URL`).
4. Si necesitas habilitar Google Maps en Web, revisa la clave configurada en `web/index.html`.
5. Si vas a conectar Firebase en Web, ejecuta `flutterfire configure` y pasa `options: DefaultFirebaseOptions.currentPlatform` en `Firebase.initializeApp(...)` dentro de `lib/main.dart`.

## Asistente de IA (proxy en el backend)

El cliente **no** habla con Gemini: `lib/config/asistente_service.dart` llama a nuestro backend, que es el único que guarda la clave. Así la clave nunca viaja al JavaScript público.

- `POST /api/asistente/chat` con `{ "intent": "chat_general" | "registro_negocio", "mensajes": [{ "rol", "texto" }] }` → `{ respuesta, datosNegocio }`.
- `GET /api/asistente/estado` → `{ disponible, intents }`.
- `POST /api/empresas/:empresaId/asistente` con `{ "mensaje", "carrito": [{ "productoId", "cantidad" }] }` → `{ respuesta, itemsSugeridos, totalEstimado, catalogo }`. Es el chat de pedido de un negocio específico: busca por palabra clave en SU catálogo real (no usa Gemini, es el que arma el carrito en [`PedidoChatScreen`](lib/screens/negocio/pedido_chat_screen.dart)).
- Los prompts viven en el servidor y dependen del `intent`: el cliente nunca envía instrucciones de sistema.
- Límites por defecto: 15 mensajes por minuto por IP, 300 al día por IP y 1000 al día en total.
- Errores con mensaje amable para la persona: 400 (solicitud inválida), 429 (demasiado rápido), 502 (falla del proveedor) y 503 (asistente apagado, también cuando falta `ASISTENTE_API_URL`).

Para probarlo en local, levanta el backend y compila el cliente apuntando a él:

```powershell
cd backend
npm run dev
# en otra terminal, desde la raíz:
flutter run -d chrome --dart-define=ASISTENTE_API_URL=http://localhost:8080
```

Variables en [.env.example](.env.example) (cliente) y [backend/.env.example](backend/.env.example) (servidor).

## Comandos principales

```powershell
flutter pub get
flutter analyze
flutter run -d chrome
flutter build web
```

## Backend de Xolore (CoDi / Pey)

El backend está en [backend](backend) y mantiene la clave de Pey fuera de Flutter. Requiere PostgreSQL o Supabase.

```powershell
cd backend
npm install
# Desde la raíz del proyecto, conserva las variables de DB, PEY_API_KEY y PEY_WEBHOOK_SECRET en .env
psql "$env:DATABASE_URL" -f db/schema.sql
npm run dev
```

El servicio escucha en `http://localhost:8080`; prueba `GET /health`. Para recibir los webhooks de Pey en local, expón el puerto mediante un túnel HTTPS (por ejemplo, Cloudflare Tunnel o ngrok) y registra `https://tu-dominio/api/webhooks/pey` en Pey. En producción configura esa misma ruta como webhook público HTTPS y define `PEY_WEBHOOK_SECRET` si Pey lo proporciona.

La API expone catálogo (`/api/empresas`), pedido asistido, generación de QR (`POST /api/pagos/qr`), POS (`POST /api/pos/cobrar`), estados de pedido, finanzas, reseñas y el webhook idempotente de Pey. Consulta [backend/db/schema.sql](backend/db/schema.sql) para el esquema y los datos demo.
