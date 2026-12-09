# corbro (Flutter Web)

Base web en Flutter derivada de `negocios_locales`, limpiada y adaptada para ejecutarse en navegador (sin carpetas ni plugins exclusivos de móvil/escritorio).

## Requisitos

- Flutter SDK (`>= 3.11.1` de Dart) con soporte Web habilitado (`flutter config --enable-web`)
- Google Chrome o Edge para desarrollo local

## Configuración

1. Crea un archivo `.env` a partir de `.env.example` con tus llaves reales (nunca se sube a Git):
   ```powershell
   Copy-Item .env.example .env
   ```
2. Si necesitas habilitar Google Maps en Web, revisa la clave configurada en `web/index.html`.
3. Si vas a conectar Firebase en Web, ejecuta `flutterfire configure` y pasa `options: DefaultFirebaseOptions.currentPlatform` en `Firebase.initializeApp(...)` dentro de `lib/main.dart`.

## Comandos principales

```powershell
flutter pub get
flutter analyze
flutter run -d chrome
flutter build web
```
