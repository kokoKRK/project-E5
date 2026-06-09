#!/usr/bin/env bash
set -eu

if [ -z "${SUPABASE_URL:-}" ]; then
  echo "ERREUR: ajoute SUPABASE_URL dans Netlify > Environment variables"
  exit 1
fi
if [ -z "${SUPABASE_ANON_KEY:-}" ]; then
  echo "ERREUR: ajoute SUPABASE_ANON_KEY dans Netlify > Environment variables"
  exit 1
fi

SITE_URL="${SITE_URL:-${URL:-${DEPLOY_PRIME_URL:-}}}"

FLUTTER_HOME="${FLUTTER_HOME:-/opt/buildhome/flutter}"
if [ ! -d "$FLUTTER_HOME/bin" ]; then
  echo "Installation Flutter..."
  git clone https://github.com/flutter/flutter.git -b stable --depth 1 "$FLUTTER_HOME"
fi
export PATH="$FLUTTER_HOME/bin:$PATH"

flutter config --enable-web
flutter pub get

EXTRA=""
if [ -n "$SITE_URL" ]; then
  EXTRA="--dart-define=SITE_URL=$SITE_URL"
fi

flutter build web --release \
  --dart-define=SUPABASE_URL="$SUPABASE_URL" \
  --dart-define=SUPABASE_ANON_KEY="$SUPABASE_ANON_KEY" \
  $EXTRA

echo "Build OK"
