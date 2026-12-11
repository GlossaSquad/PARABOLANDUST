"""Packages all Parabolan Dust project files into a ready-to-run Linux bundle and .tar.gz.

Runs on Windows or Linux without requiring WSL:
  - Checks all res:// references for Linux case-sensitivity safety.
  - Copies parabolan-dust/ (excluding Windows .godot/ cache and __pycache__).
  - Copies cross-platform Python tools and Linux .sh launcher/test/build/install scripts.
  - Normalizes .sh scripts to pure LF and sets Unix executable mode 0o755 inside the .tar.gz.
  - Verifies the generated archive before finishing.
"""

from __future__ import annotations

import argparse
import re
import shutil
import stat
import sys
import tarfile
from pathlib import Path
from typing import List, Tuple

ROOT_DIR = Path(__file__).resolve().parent
PROJECT_DIR = ROOT_DIR / "parabolan-dust"
SH_FILES = ("play_linux.sh", "test_linux.sh", "build_linux.sh", "install_linux.sh")
TOOL_FILES = ("eerie_sprite_pipeline.py", "generate_boss_art.py", "chafafy_folder.py")
META_FILES = ("VERSION", "LICENSE", "README.md")

LINUX_README = """Parabolan Dust — Linux Quick Start
===================================

1. Extract (if from .tar.gz):
   tar -xzf ParabolanDust-linux.tar.gz
   cd ParabolanDust-linux

2. First-time setup + consistency check (auto-downloads Godot 4.7.2 Linux x86_64):
   ./install_linux.sh

3. Launch the game:
   ./play_linux.sh

4. Optional — build standalone Linux x86_64 binary (builds/linux/ParabolanDust.x86_64):
   ./build_linux.sh --download-templates
"""

RES_PATTERN = re.compile(
    r"res://([A-Za-z0-9_./()\-\s]+?\.(?:gd|tscn|tres|png|ogg|wav|ttf|glb|gltf|gdshader|json|cfg))"
)


def check_res_case_sensitivity(project_dir: Path) -> List[Tuple[str, str, str]]:
    """Returns list of (source_file, referenced_path, actual_disk_path) for case mismatches."""
    exact = set()
    lower_map = {}
    for p in project_dir.rglob("*"):
        if ".godot" in p.parts or "__pycache__" in p.parts:
            continue
        rel = p.relative_to(project_dir).as_posix()
        exact.add(rel)
        lower_map[rel.lower()] = rel

    mismatches: List[Tuple[str, str, str]] = []
    scan_files = list(project_dir.rglob("*.gd")) + list(project_dir.rglob("*.tscn")) + [project_dir / "project.godot"]
    for src in scan_files:
        if not src.exists() or ".godot" in src.parts:
            continue
        txt = src.read_text(encoding="utf-8", errors="ignore")
        for m in RES_PATTERN.finditer(txt):
            rel = m.group(1)
            if "%" in rel or rel.endswith("/"):
                continue
            if rel not in exact:
                actual = lower_map.get(rel.lower())
                if actual:
                    mismatches.append((src.relative_to(project_dir).as_posix(), rel, actual))
    return mismatches


def _copy_project(dst_project: Path) -> int:
    def _ignore(_dir: str, names: List[str]) -> List[str]:
        return [n for n in names if n in (".godot", "__pycache__")]

    shutil.copytree(PROJECT_DIR, dst_project, ignore=_ignore)
    return sum(1 for p in dst_project.rglob("*") if p.is_file())


def _write_lf_text(src: Path, dst: Path) -> None:
    raw = src.read_bytes().replace(b"\r\n", b"\n").replace(b"\r", b"\n")
    dst.write_bytes(raw)
    try:
        dst.chmod(0o755)
    except OSError:
        pass


def build_bundle(bundle_parent: Path, tar_out: Path, skip_case_check: bool = False) -> None:
    if not PROJECT_DIR.is_dir():
        raise FileNotFoundError(f"Missing Godot project directory: {PROJECT_DIR}")

    if not skip_case_check:
        mismatches = check_res_case_sensitivity(PROJECT_DIR)
        if mismatches:
            lines = ["Linux case-sensitivity mismatches found in res:// paths:"]
            for src, ref, actual in mismatches[:20]:
                lines.append(f"  {src}: '{ref}' -> on disk '{actual}'")
            raise RuntimeError("\n".join(lines))

    bundle_root = bundle_parent / "ParabolanDust-linux"
    if bundle_root.exists():
        shutil.rmtree(bundle_root)
    bundle_root.mkdir(parents=True, exist_ok=True)

    proj_count = _copy_project(bundle_root / "parabolan-dust")

    tools_dst = bundle_root / "tools"
    tools_dst.mkdir(parents=True, exist_ok=True)
    for tname in TOOL_FILES:
        src_t = ROOT_DIR / "tools" / tname
        if src_t.exists():
            shutil.copy2(src_t, tools_dst / tname)

    for sh_name in SH_FILES:
        src_sh = ROOT_DIR / sh_name
        if not src_sh.exists():
            raise FileNotFoundError(f"Missing Linux shell script: {src_sh}")
        _write_lf_text(src_sh, bundle_root / sh_name)

    for meta in META_FILES:
        src_m = ROOT_DIR / meta
        if src_m.exists():
            shutil.copy2(src_m, bundle_root / meta)

    (bundle_root / "LINUX_README.txt").write_bytes(
        LINUX_README.replace("\r\n", "\n").encode("utf-8")
    )

    tar_out.parent.mkdir(parents=True, exist_ok=True)
    if tar_out.exists():
        tar_out.unlink()

    with tarfile.open(tar_out, "w:gz") as tf:
        all_paths = [bundle_root] + sorted(bundle_root.rglob("*"))
        for item in all_paths:
            arcname = item.relative_to(bundle_parent).as_posix()
            tinfo = tf.gettarinfo(str(item), arcname=arcname)
            tinfo.uid = 0
            tinfo.gid = 0
            tinfo.uname = "root"
            tinfo.gname = "root"
            if item.is_dir():
                tinfo.mode = 0o755
                tf.addfile(tinfo)
            else:
                tinfo.mode = 0o755 if item.suffix == ".sh" else 0o644
                with item.open("rb") as fh:
                    tf.addfile(tinfo, fh)

    # Verify archive integrity, executable bits, and LF endings for .sh files
    verified_sh = set()
    with tarfile.open(tar_out, "r:gz") as tf:
        for member in tf.getmembers():
            for sh_name in SH_FILES:
                expected = f"ParabolanDust-linux/{sh_name}"
                if member.name == expected:
                    if stat.S_IMODE(member.mode) != 0o755:
                        raise RuntimeError(f"Archive entry {member.name} mode is {oct(member.mode)}, expected 0o755")
                    data = tf.extractfile(member).read()
                    if b"\r" in data:
                        raise RuntimeError(f"Archive entry {member.name} contains CR (\\r) bytes")
                    verified_sh.add(sh_name)
    if verified_sh != set(SH_FILES):
        missing = sorted(set(SH_FILES) - verified_sh)
        raise RuntimeError(f"Archive missing .sh files: {missing}")

    size_mb = tar_out.stat().st_size / (1024.0 * 1024.0)
    print(f"[OK] Case check passed (0 mismatches)")
    print(f"[OK] Staged {proj_count} project files -> {bundle_root}")
    print(f"[OK] Verified Linux archive -> {tar_out} ({size_mb:.2f} MB)")


def main() -> int:
    parser = argparse.ArgumentParser(description="Package Parabolan Dust files for Linux.")
    parser.add_argument(
        "--bundle-dir",
        type=Path,
        default=ROOT_DIR / "builds" / "linux-bundle",
        help="Staging folder for extracted Linux bundle",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=ROOT_DIR / "builds" / "ParabolanDust-linux.tar.gz",
        help="Output .tar.gz archive path",
    )
    parser.add_argument(
        "--skip-case-check",
        action="store_true",
        help="Skip res:// case-sensitivity verification",
    )
    args = parser.parse_args()
    build_bundle(args.bundle_dir, args.output, skip_case_check=args.skip_case_check)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
