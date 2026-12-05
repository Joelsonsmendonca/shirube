#!/usr/bin/env bash
# Builds the Linux release bundle and installs Shirube for the current user
# (~/.local/share/shirube + ~/.local/share/applications/shirube.desktop + ~/.local/bin/shirube).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

cd "$APP_ROOT"
flutter build linux --release

INSTALL_DIR="$HOME/.local/share/shirube"
ICON_DIR="$HOME/.local/share/icons/hicolor/512x512/apps"
APP_DIR="$HOME/.local/share/applications"

rm -rf "$INSTALL_DIR"
rm -f "$HOME/.local/share/icons/hicolor/scalable/apps/shirube.svg"
mkdir -p "$INSTALL_DIR" "$ICON_DIR" "$APP_DIR" "$HOME/.local/bin"

cp -a build/linux/x64/release/bundle/. "$INSTALL_DIR/"
ln -sf "$INSTALL_DIR/shirube_app" "$HOME/.local/bin/shirube"
cp "$SCRIPT_DIR/shirube.png" "$ICON_DIR/shirube.png"

cat > "$APP_DIR/shirube.desktop" << EOF
[Desktop Entry]
Version=1.0
Type=Application
Name=Shirube
GenericName=Japanese Learning Companion
Comment=Calm daily Japanese writing, KanjiVG tracing, mini-words, and offline grammar
Exec=$INSTALL_DIR/shirube_app
Icon=shirube
Terminal=false
Categories=Education;Languages;
Keywords=japanese;kana;hiragana;katakana;kanji;anki;study;shirube;
StartupNotify=true
StartupWMClass=shirube_app
EOF

chmod +x "$APP_DIR/shirube.desktop"
update-desktop-database "$APP_DIR" 2>/dev/null || true
gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true

echo "Installed Shirube to $INSTALL_DIR with Kitsune icon at $ICON_DIR/shirube.png"
