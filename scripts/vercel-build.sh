#!/usr/bin/env bash
# Build de Vercel para Flutter web (ver lo largo en vez de vercel.json,
# que limita buildCommand a 256 caracteres).
set -euo pipefail

# Flutter 3.41.3 = versión local (pubspec pide Dart ^3.11.1).
if [ ! -d flutter ]; then
  git clone --depth 1 -b 3.41.3 https://github.com/flutter/flutter.git flutter
fi

export PATH="$PWD/flutter/bin:$PATH"

flutter config --no-analytics
flutter pub get
flutter build web --release \
  --dart-define=ASISTENTE_API_URL="${ASISTENTE_API_URL:-}" \
  --dart-define=GOOGLE_MAPS_API_KEY="${GOOGLE_MAPS_API_KEY:-}" \
  --dart-define=ORS_API_KEY="${ORS_API_KEY:-}" \
  --dart-define=SUPABASE_URL="${SUPABASE_URL:-}" \
  --dart-define=SUPABASE_PUBLISHABLE_KEY="${SUPABASE_PUBLISHABLE_KEY:-}"
