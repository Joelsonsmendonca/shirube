#!/usr/bin/env bash
# Builds the Linux release bundle and installs Shirube for the current user
# (~/.local/share/shirube + ~/.local/share/applications/shirube.desktop + ~/.local/bin/shirube).
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

cd "$APP_ROOT"
flutter build linux --release

INSTALL_DIR="$HOME/.local/share/shirube"
ICON_DIR="$HOME/.local/share/icons/hicolor/scalable/apps"
APP_DIR="$HOME/.local/share/applications"

rm -rf "$INSTALL_DIR"
mkdir -p "$INSTALL_DIR" "$ICON_DIR" "$APP_DIR" "$HOME/.local/bin"

cp -a build/linux/x64/release/bundle/. "$INSTALL_DIR/"
ln -sf "$INSTALL_DIR/shirube_app" "$HOME/.local/bin/shirube"

cat > "$ICON_DIR/shirube.svg" << 'EOF'
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">
  <rect width="128" height="128" rx="26" fill="#C83E37"/>
  <rect x="8" y="8" width="112" height="112" rx="20" fill="none" stroke="#F2EFE9" stroke-opacity="0.35" stroke-width="3"/>
  <text x="64" y="86" text-anchor="middle" font-family="Noto Serif JP, serif" font-size="68" font-weight="700" fill="#FFFFFF">標</text>
</svg>
EOF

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

echo "Installed Shirube to $INSTALL_DIR and registered $APP_DIR/shirube.desktop"
