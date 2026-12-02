#!/usr/bin/env bash
set -euo pipefail

if ! command -v flutter >/dev/null 2>&1; then
  if [ ! -d "$HOME/flutter" ]; then
    git clone https://github.com/flutter/flutter.git --depth 1 -b stable "$HOME/flutter"
  fi
  export PATH="$HOME/flutter/bin:$PATH"
fi

flutter --version
flutter config --enable-web
flutter pub get

API_URL="${API_BASE_URL:-${MINDCHECK_API_URL:-}}"
echo "Building MindCheck Campus Flutter Web (API_BASE_URL=${API_URL:-same-origin})..."

flutter build web --release \
  --no-web-resources-cdn \
  --dart-define=API_BASE_URL="${API_URL}" \
  --dart-define=MINDCHECK_PRODUCTION=true \
  --dart-define=MINDCHECK_SEED_DEMO=false
