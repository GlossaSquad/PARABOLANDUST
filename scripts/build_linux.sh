#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$ROOT_DIR/parabolan-dust"
GODOT_VERSION="4.7.2-stable"
GODOT_TPL_DIR_NAME="4.7.2.stable"
GODOT_ZIP_URL="https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip"
GODOT_TPZ_URL="https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_export_templates.tpz"
OUT_BIN="$ROOT_DIR/builds/linux/ParabolanDust.x86_64"

DOWNLOAD_TEMPLATES=0
for arg in "$@"; do
  if [[ "$arg" == "--download-templates" ]]; then
    DOWNLOAD_TEMPLATES=1
  fi
done

resolve_godot() {
  if [[ -n "${GODOT_BIN:-}" && -x "${GODOT_BIN}" ]]; then
    echo "$GODOT_BIN"
    return 0
  fi
  for cand in "$ROOT_DIR/godot/godot" "$ROOT_DIR/.godot-bin/godot"; do
    if [[ -x "$cand" ]]; then
      echo "$cand"
      return 0
    fi
  done
  for cmd in godot4 godot; do
    if command -v "$cmd" >/dev/null 2>&1; then
      command -v "$cmd"
      return 0
    fi
  done
  return 1
}

download_godot() {
  for tool in curl unzip; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      echo "ERROR: '$tool' is required to download Godot ${GODOT_VERSION} for Linux." >&2
      exit 1
    fi
  done
  mkdir -p "$ROOT_DIR/godot"
  local tmp_zip
  tmp_zip="$(mktemp /tmp/godot-XXXXXX.zip)"
  echo "Downloading Godot ${GODOT_VERSION} Linux x86_64..."
  curl -fsSL -o "$tmp_zip" "$GODOT_ZIP_URL"
  unzip -qo "$tmp_zip" -d "$ROOT_DIR/godot"
  rm -f "$tmp_zip"
  mv "$ROOT_DIR/godot/Godot_v${GODOT_VERSION}_linux.x86_64" "$ROOT_DIR/godot/godot"
  chmod +x "$ROOT_DIR/godot/godot"
  echo "$ROOT_DIR/godot/godot"
}

GODOT="$(resolve_godot || download_godot)"

TPL_BASE="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/${GODOT_TPL_DIR_NAME}"
if [[ ! -f "$TPL_BASE/linux_release.x86_64" ]]; then
  if [[ "$DOWNLOAD_TEMPLATES" -eq 1 ]]; then
    for tool in curl unzip; do
      if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: '$tool' is required to download export templates." >&2
        exit 1
      fi
    done
    mkdir -p "$TPL_BASE"
    tmp_tpz="$(mktemp /tmp/godot-tpl-XXXXXX.tpz)"
    tmp_dir="$(mktemp -d /tmp/godot-tpl-dir-XXXXXX)"
    echo "Downloading Godot ${GODOT_VERSION} export templates..."
    curl -fsSL -o "$tmp_tpz" "$GODOT_TPZ_URL"
    unzip -qo "$tmp_tpz" -d "$tmp_dir"
    cp -rf "$tmp_dir"/templates/* "$TPL_BASE/"
    rm -rf "$tmp_tpz" "$tmp_dir"
  else
    echo "Missing Linux export template at: $TPL_BASE/linux_release.x86_64" >&2
    echo "Run: ./build_linux.sh --download-templates" >&2
    exit 1
  fi
fi

mkdir -p "$ROOT_DIR/builds/linux"
"$GODOT" --headless --path "$PROJECT_DIR" --import --quit
"$GODOT" --headless --path "$PROJECT_DIR" --export-release "Linux" "$OUT_BIN"
chmod +x "$OUT_BIN"

ICON_OUT="$ROOT_DIR/builds/linux/parabolan-dust.png"
DESKTOP_OUT="$ROOT_DIR/builds/linux/ParabolanDust.desktop"
if [[ -f "$PROJECT_DIR/assets/logos/logo.png" ]]; then
  cp "$PROJECT_DIR/assets/logos/logo.png" "$ICON_OUT"
fi
cat > "$DESKTOP_OUT" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=Parabolan Dust
Comment=Parabolan Dust Demo
Exec=$OUT_BIN
Path=$ROOT_DIR/builds/linux
Icon=$ICON_OUT
Terminal=false
Categories=Game;
StartupWMClass=ParabolanDust
EOF
chmod +x "$DESKTOP_OUT"
echo "Done: $OUT_BIN (with $ICON_OUT & $DESKTOP_OUT)"
