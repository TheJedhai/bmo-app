#!/usr/bin/env bash
set -euo pipefail

REPO=~/Documents/bmo-app
WWW=/opt/homebrew/var/www/bmo
CADDYFILE_SRC="$REPO/deploy/Caddyfile"
CADDYFILE_DEST=/opt/homebrew/etc/Caddyfile

BMO_SERVER_URL="https://jedhais-mac-mini.taild5baed.ts.net"

cd "$REPO"

echo "==> garantindo symlinks de artefatos (fora do iCloud)"
"$REPO/dev/relink.sh"

# O Flutter não refaz a lista de plugins web quando entra um novo.
rm -rf "$REPO/.dart_tool/flutter_build"

echo "==> flutter build web"
flutter build web --release \
  --dart-define=BMO_SERVER_URL="$BMO_SERVER_URL"

echo "==> validando Caddyfile"
caddy fmt --overwrite "$CADDYFILE_SRC"
caddy validate --config "$CADDYFILE_SRC"

echo "==> sincronizando build para $WWW"
mkdir -p "$WWW"
rsync -a --delete "$REPO/build/web/" "$WWW/"

echo "==> aplicando Caddyfile"
cp "$CADDYFILE_SRC" "$CADDYFILE_DEST"

echo "==> recarregando caddy (brew services)"
brew services reload caddy

echo "==> pronto: $BMO_SERVER_URL"