#!/usr/bin/env bash
# Builds a native Linux .deb package and portable .tar.gz from a Flutter Linux release bundle.
# Usage: bash packaging/linux/build_deb.sh <version>
set -euo pipefail

VERSION="${1:-0.3.1}"
BUNDLE_DIR="build/linux/x64/release/bundle"
OUT_DIR="dist/linux"
PKG_ROOT="$(mktemp -d)"
trap 'rm -rf "$PKG_ROOT"' EXIT

if [ ! -f "$BUNDLE_DIR/shirube_app" ]; then
  echo "Release bundle not found at $BUNDLE_DIR. Run 'flutter build linux --release' first." >&2
  exit 1
fi

mkdir -p "$OUT_DIR"
mkdir -p "$PKG_ROOT/DEBIAN"
mkdir -p "$PKG_ROOT/opt/shirube"
mkdir -p "$PKG_ROOT/usr/local/bin"
mkdir -p "$PKG_ROOT/usr/share/applications"
mkdir -p "$PKG_ROOT/usr/share/icons/hicolor/512x512/apps"

cp -a "$BUNDLE_DIR/." "$PKG_ROOT/opt/shirube/"
ln -sf "/opt/shirube/shirube_app" "$PKG_ROOT/usr/local/bin/shirube"
cp "packaging/linux/shirube.png" "$PKG_ROOT/usr/share/icons/hicolor/512x512/apps/shirube.png"

cat > "$PKG_ROOT/usr/share/applications/shirube.desktop" << 'EOF'
[Desktop Entry]
Name=Shirube
Comment=Local-first Japanese writing and recall companion
Exec=/opt/shirube/shirube_app
Icon=shirube
Terminal=false
Type=Application
Categories=Education;Languages;
StartupWMClass=shirube_app
EOF

cat > "$PKG_ROOT/DEBIAN/control" << EOF
Package: shirube
Version: ${VERSION}
Section: education
Priority: optional
Architecture: amd64
Depends: libgtk-3-0, libsqlite3-0, libsecret-1-0, libgstreamer1.0-0, gstreamer1.0-plugins-base, gstreamer1.0-plugins-good, gstreamer1.0-libav
Maintainer: Shirube Contributors <noreply@users.noreply.github.com>
Description: Open-source, local-first Japanese learning companion
 Visual mnemonics, KanjiVG stroke tracing, dynamic mini-words,
 zero-beginner offline grammar, and FSRS-5 spaced repetition.
EOF

dpkg-deb --build "$PKG_ROOT" "$OUT_DIR/shirube_${VERSION}_amd64.deb"
tar -C "$BUNDLE_DIR" -czf "$OUT_DIR/shirube-${VERSION}-linux-x64.tar.gz" .

echo "Built Linux installers in $OUT_DIR:"
ls -lh "$OUT_DIR"
