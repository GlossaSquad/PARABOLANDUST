$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$root = Split-Path -Parent $scriptDir
$godot = Join-Path $root "godot\Godot_v4.7.2-stable_win64_console.exe"
$project = Join-Path $root "parabolan-dust"
$buildsDir = Join-Path $root "builds"
$outBin = Join-Path $buildsDir "ParabolanDust.x86_64"
$outTar = Join-Path $buildsDir "ParabolanDust-Linux.tar.gz"
$logoSrc = Join-Path $project "assets\logos\logo.png"

if (-not (Test-Path $godot)) {
    throw "Godot binary not found at: $godot"
}
if (-not (Test-Path $logoSrc)) {
    throw "Project icon not found at: $logoSrc"
}

$tplDir = Join-Path $env:APPDATA "Godot\export_templates\4.7.2.stable"
$tplRel = Join-Path $tplDir "linux_release.x86_64"
$tplDbg = Join-Path $tplDir "linux_debug.x86_64"
if (-not (Test-Path $tplRel) -or -not (Test-Path $tplDbg)) {
    Write-Host "Fetching Godot 4.7.2 Linux export templates..." -ForegroundColor Cyan
    python (Join-Path $root "tools\fetch_linux_templates.py")
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to fetch Linux export templates (exit code $LASTEXITCODE)"
    }
}

New-Item -ItemType Directory -Force -Path $buildsDir | Out-Null
Write-Host "Exporting ParabolanDust.x86_64..." -ForegroundColor Cyan
& $godot --headless --path $project --export-release "Linux" $outBin
if ($LASTEXITCODE -ne 0) {
    throw "Godot Linux export failed with exit code $LASTEXITCODE"
}

if (-not (Test-Path $outBin)) {
    throw "Expected Linux executable missing at: $outBin"
}

$pyScript = @'
import io, stat, sys, tarfile, time
from pathlib import Path
from PIL import Image

bin_path = Path(sys.argv[1])
tar_path = Path(sys.argv[2])
logo_path = Path(sys.argv[3])

im = Image.open(logo_path).convert("RGBA")
scale = min(256.0 / im.width, 256.0 / im.height)
nw, nh = max(1, round(im.width * scale)), max(1, round(im.height * scale))
resized = im.resize((nw, nh), Image.Resampling.LANCZOS)
icon_canvas = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
icon_canvas.paste(resized, ((256 - nw) // 2, (256 - nh) // 2))
icon_buf = io.BytesIO()
icon_canvas.save(icon_buf, format="PNG")
icon_bytes = icon_buf.getvalue()

desktop_text = """[Desktop Entry]
Type=Application
Version=1.0
Name=Parabolan Dust
Comment=Parabolan Dust Demo
Exec=sh -c 'dir="$(dirname "$1")"; exec "$dir/ParabolanDust.x86_64"' _ %k
Icon=parabolan-dust
Terminal=false
Categories=Game;
StartupWMClass=ParabolanDust
""".replace("\r\n", "\n").encode("utf-8")

install_icon_sh = """#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
ICON_DIR="$DATA_HOME/icons/hicolor/256x256/apps"
APP_DIR="$DATA_HOME/applications"

mkdir -p "$ICON_DIR" "$APP_DIR"
cp "$DIR/parabolan-dust.png" "$ICON_DIR/parabolan-dust.png"

write_desktop() {
  local out="$1"
  cat > "$out" <<EOF
[Desktop Entry]
Type=Application
Version=1.0
Name=Parabolan Dust
Comment=Parabolan Dust Demo
Exec=$DIR/ParabolanDust.x86_64
Path=$DIR
Icon=$DIR/parabolan-dust.png
Terminal=false
Categories=Game;
StartupWMClass=ParabolanDust
EOF
  chmod +x "$out"
}

write_desktop "$DIR/ParabolanDust.desktop"
write_desktop "$APP_DIR/parabolan-dust.desktop"
chmod +x "$DIR/ParabolanDust.x86_64"

if command -v gio >/dev/null 2>&1; then
  gio set "$DIR/ParabolanDust.desktop" metadata::trusted true >/dev/null 2>&1 || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t "$DATA_HOME/icons/hicolor" >/dev/null 2>&1 || true
fi
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$APP_DIR" >/dev/null 2>&1 || true
fi
echo "Installed Parabolan Dust icon & desktop launcher!"
""".replace("\r\n", "\n").encode("utf-8")

if tar_path.exists():
    tar_path.unlink()

now = int(time.time())

def add_bytes(tf: tarfile.TarFile, arcname: str, data: bytes, mode: int) -> None:
    ti = tarfile.TarInfo(name=arcname)
    ti.size = len(data)
    ti.mode = mode
    ti.mtime = now
    ti.uid = 0
    ti.gid = 0
    ti.uname = "root"
    ti.gname = "root"
    tf.addfile(ti, io.BytesIO(data))

with tarfile.open(tar_path, "w:gz") as tf:
    dinfo = tarfile.TarInfo(name="ParabolanDust")
    dinfo.type = tarfile.DIRTYPE
    dinfo.mode = 0o755
    dinfo.mtime = now
    dinfo.uid = 0
    dinfo.gid = 0
    dinfo.uname = "root"
    dinfo.gname = "root"
    tf.addfile(dinfo)

    b_ti = tf.gettarinfo(str(bin_path), arcname="ParabolanDust/ParabolanDust.x86_64")
    b_ti.uid = 0
    b_ti.gid = 0
    b_ti.uname = "root"
    b_ti.gname = "root"
    b_ti.mode = 0o755
    with bin_path.open("rb") as fh:
        tf.addfile(b_ti, fh)

    add_bytes(tf, "ParabolanDust/parabolan-dust.png", icon_bytes, 0o644)
    add_bytes(tf, "ParabolanDust/ParabolanDust.desktop", desktop_text, 0o755)
    add_bytes(tf, "ParabolanDust/install_icon.sh", install_icon_sh, 0o755)

expected_modes = {
    "ParabolanDust/ParabolanDust.x86_64": 0o755,
    "ParabolanDust/parabolan-dust.png": 0o644,
    "ParabolanDust/ParabolanDust.desktop": 0o755,
    "ParabolanDust/install_icon.sh": 0o755,
}
with tarfile.open(tar_path, "r:gz") as tf:
    for ename, emode in expected_modes.items():
        m = tf.getmember(ename)
        assert stat.S_IMODE(m.mode) == emode, f"{ename}: got {oct(m.mode)}, expected {oct(emode)}"
        if ename.endswith((".desktop", ".sh")):
            raw = tf.extractfile(m).read()
            assert b"\r" not in raw, f"{ename} contains CR bytes"
'@
$pyScript | python - $outBin $outTar $logoSrc
if ($LASTEXITCODE -ne 0) {
    throw "Failed to package $outTar"
}

$binInfo = Get-Item $outBin
$tarInfo = Get-Item $outTar
Write-Host ("Done: {0} ({1:N1} MB)" -f $binInfo.FullName, ($binInfo.Length / 1MB)) -ForegroundColor Green
Write-Host ("Done: {0} ({1:N1} MB, icon + .desktop + 0755)" -f $tarInfo.FullName, ($tarInfo.Length / 1MB)) -ForegroundColor Green
