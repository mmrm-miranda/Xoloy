# corbro (Flutter Web)

Base web en Flutter derivada de `negocios_locales`, limpiada y adaptada para ejecutarse en navegador (sin carpetas ni plugins exclusivos de móvil/escritorio).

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
3. En web, cualquier valor inyectado acaba en el JavaScript público. Las claves privadas (`DATABASE_URL`, `PEY_API_KEY`, `GOOGLE_CLIENT_SECRET`, `SUPABASE_DB_PASSWORD`, `GEMINI_API_KEY`) van solo al backend; para la app usa únicamente claves restringidas por dominio (por ejemplo, Google Maps).
4. Si necesitas habilitar Google Maps en Web, revisa la clave configurada en `web/index.html`.
5. Si vas a conectar Firebase en Web, ejecuta `flutterfire configure` y pasa `options: DefaultFirebaseOptions.currentPlatform` en `Firebase.initializeApp(...)` dentro de `lib/main.dart`.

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
