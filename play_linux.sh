#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$ROOT_DIR/parabolan-dust"
GODOT_VERSION="4.7.2-stable"
GODOT_ZIP_URL="https://github.com/godotengine/godot-builds/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip"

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

if [[ ! -d "$PROJECT_DIR/.godot" ]]; then
  echo "Importing Parabolan Dust project for Linux..."
  "$GODOT" --headless --path "$PROJECT_DIR" --import --quit
fi

exec "$GODOT" --path "$PROJECT_DIR" "$@"
