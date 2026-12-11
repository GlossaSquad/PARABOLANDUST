#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

chmod +x "$ROOT_DIR/play_linux.sh" "$ROOT_DIR/test_linux.sh" "$ROOT_DIR/build_linux.sh" "$ROOT_DIR/install_linux.sh"

for tool in curl unzip; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "ERROR: '$tool' is missing. Install it with your distro package manager (e.g. sudo apt install curl unzip)." >&2
    exit 1
  fi
done

"$ROOT_DIR/test_linux.sh"

DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
ICON_DIR="$DATA_HOME/icons/hicolor/256x256/apps"
APP_DIR="$DATA_HOME/applications"
ICON_SRC="$ROOT_DIR/parabolan-dust/assets/logos/logo.png"
ICON_DST="$ICON_DIR/parabolan-dust.png"

mkdir -p "$ICON_DIR" "$APP_DIR"
if [[ -f "$ICON_SRC" ]]; then
  cp "$ICON_SRC" "$ICON_DST"
fi

write_desktop() {
  local out="$1"
  cat > "$out" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=Parabolan Dust
Comment=Parabolan Dust Demo
Exec=$ROOT_DIR/play_linux.sh
Path=$ROOT_DIR
Icon=$ICON_DST
Terminal=false
Categories=Game;
StartupWMClass=ParabolanDust
EOF
  chmod +x "$out"
}

write_desktop "$ROOT_DIR/ParabolanDust.desktop"
write_desktop "$APP_DIR/parabolan-dust.desktop"

if command -v gio >/dev/null 2>&1; then
  gio set "$ROOT_DIR/ParabolanDust.desktop" metadata::trusted true >/dev/null 2>&1 || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t "$DATA_HOME/icons/hicolor" >/dev/null 2>&1 || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$APP_DIR" >/dev/null 2>&1 || true
fi

# Initialize fresh per-PC DB (loops, characters, clues, tutorial)
USER_DATA_DIR="$DATA_HOME/godot/app_userdata/ParabolanDust"
mkdir -p "$USER_DATA_DIR"
rm -f \
  "$USER_DATA_DIR/parabolan_player_save.json" \
  "$USER_DATA_DIR/parabolan_player_save.json.bak" \
  "$USER_DATA_DIR/parabolan_player_save.json.tmp" \
  "$USER_DATA_DIR/parabolan_player_tutorial.json" \
  "$USER_DATA_DIR/parabolan_player_tutorial.json.bak" \
  "$USER_DATA_DIR/parabolan_player_tutorial.json.tmp" \
  "$USER_DATA_DIR/save_profile.json" \
  "$USER_DATA_DIR/save_profile.json.bak" \
  "$USER_DATA_DIR/tutorial_machine.json"

if command -v uuidgen >/dev/null 2>&1; then
  INSTALL_ID="$(uuidgen | tr '[:upper:]' '[:lower:]')"
elif [[ -r /proc/sys/kernel/random/uuid ]]; then
  INSTALL_ID="$(cat /proc/sys/kernel/random/uuid)"
else
  INSTALL_ID="linux-$(date +%s)-$$"
fi
APP_VER="0.1.6-demo"
[[ -f "$ROOT_DIR/VERSION" ]] && APP_VER="$(tr -d '\r\n' < "$ROOT_DIR/VERSION")"
cat > "$USER_DATA_DIR/install_manifest.json" <<EOF
{
  "version": 1,
  "app_version": "$APP_VER",
  "install_id": "$INSTALL_ID",
  "fresh_db": true
}
EOF

echo "Linux setup complete! Fresh DB ID: $INSTALL_ID"
echo "Launch the game with: ./play_linux.sh (or Parabolan Dust app icon)"
