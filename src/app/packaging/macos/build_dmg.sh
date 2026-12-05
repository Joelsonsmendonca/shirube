#!/usr/bin/env bash
# Builds a native macOS .dmg installer from a Flutter macOS release build.
# Usage: bash packaging/macos/build_dmg.sh <version>
set -euo pipefail

VERSION="${1:-0.2.0}"
APP_PATH="build/macos/Build/Products/Release/shirube_app.app"
OUT_DIR="dist/macos"
STAGING="$(mktemp -d)"
trap 'rm -rf "$STAGING"' EXIT

if [ ! -d "$APP_PATH" ]; then
  echo "Release .app not found at $APP_PATH. Run 'flutter build macos --release' first." >&2
  exit 1
fi

mkdir -p "$OUT_DIR"
cp -R "$APP_PATH" "$STAGING/Shirube.app"
ln -s /Applications "$STAGING/Applications"

DMG_OUT="$OUT_DIR/Shirube-${VERSION}-macos.dmg"
rm -f "$DMG_OUT"
hdiutil create -volname "Shirube ${VERSION}" -srcfolder "$STAGING" -ov -format UDZO "$DMG_OUT"

echo "Built macOS DMG installer:"
ls -lh "$DMG_OUT"
