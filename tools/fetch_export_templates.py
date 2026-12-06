"""Fetches Godot 4.7.2-stable Windows/Linux x86_64 export templates via HTTP Range requests.

Extracts only the requested target templates directly from the official `.tpz` (ZIP)
archive without downloading the full ~1 GB package.
"""

from __future__ import annotations

import argparse
import os
import struct
import sys
import urllib.request
import zlib
from pathlib import Path
from typing import Dict, Tuple

GODOT_VERSION = "4.7.2-stable"
TEMPLATE_VERSION_DIR = "4.7.2.stable"
TARGETS: Dict[str, Tuple[str, ...]] = {
    "windows": (
        "templates/windows_release_x86_64.exe",
        "templates/windows_debug_x86_64.exe",
    ),
    "linux": (
        "templates/linux_release.x86_64",
        "templates/linux_debug.x86_64",
    ),
}
OPTIONAL_ENTRIES: Tuple[str, ...] = ("templates/version.txt",)
URLS: Tuple[str, ...] = (
    f"https://github.com/godotengine/godot-builds/releases/download/{GODOT_VERSION}/Godot_v{GODOT_VERSION}_export_templates.tpz",
    f"https://github.com/godotengine/godot/releases/download/{GODOT_VERSION}/Godot_v{GODOT_VERSION}_export_templates.tpz",
)


def get_target_dir() -> Path:
    """Return the Godot 4.7.2.stable export_templates directory for the host OS."""
    if os.name == "nt":
        base = Path(os.environ.get("APPDATA", str(Path.home() / "AppData" / "Roaming")))
        return base / "Godot" / "export_templates" / TEMPLATE_VERSION_DIR
    base = Path(os.environ.get("XDG_DATA_HOME", str(Path.home() / ".local" / "share")))
    return base / "godot" / "export_templates" / TEMPLATE_VERSION_DIR


def _head_final_url(url: str) -> Tuple[str, int]:
    req = urllib.request.Request(
        url,
        method="HEAD",
        headers={"User-Agent": "ParabolanDust-TemplateFetcher/1.0"},
    )
    with urllib.request.urlopen(req, timeout=30) as resp:
        final_url = resp.geturl()
        cl = int(resp.headers.get("Content-Length", "0"))
    if cl <= 0:
        raise RuntimeError(f"Server did not return Content-Length for {url}")
    return final_url, cl


def _fetch_range(url: str, start: int, end: int) -> bytes:
    req = urllib.request.Request(
        url,
        headers={
            "Range": f"bytes={start}-{end}",
            "User-Agent": "ParabolanDust-TemplateFetcher/1.0",
        },
    )
    with urllib.request.urlopen(req, timeout=120) as resp:
        if resp.status not in (200, 206):
            raise RuntimeError(f"Unexpected HTTP {resp.status} for byte range {start}-{end}")
        data = resp.read()
    expected = end - start + 1
    if resp.status == 206 and len(data) != expected:
        raise RuntimeError(f"Short range read: got {len(data)}, expected {expected}")
    if resp.status == 200:
        return data[start : end + 1]
    return data


def _locate_central_dir(url: str, total_size: int) -> Tuple[int, int]:
    tail_len = min(total_size, 65557)
    tail_start = total_size - tail_len
    tail = _fetch_range(url, tail_start, total_size - 1)
    idx = tail.rfind(b"PK\x05\x06")
    if idx < 0 or idx + 22 > len(tail):
        raise RuntimeError("ZIP End-of-Central-Directory (EOCD) signature not found")
    _, _, _, _, _, cd_size, cd_offset, _ = struct.unpack_from("<IHHHHIIH", tail, idx)

    if cd_size == 0xFFFFFFFF or cd_offset == 0xFFFFFFFF:
        loc_idx = tail.rfind(b"PK\x06\x07", 0, idx)
        if loc_idx < 0 or loc_idx + 20 > len(tail):
            raise RuntimeError("ZIP64 EOCD locator not found")
        _, _, zip64_eocd_offset, _ = struct.unpack_from("<IIQI", tail, loc_idx)
        z64 = _fetch_range(url, zip64_eocd_offset, zip64_eocd_offset + 55)
        if z64[:4] != b"PK\x06\x06":
            raise RuntimeError("ZIP64 EOCD signature mismatch")
        cd_size, cd_offset = struct.unpack_from("<QQ", z64, 40)

    return int(cd_offset), int(cd_size)


def _parse_central_dir(cd_bytes: bytes) -> Dict[str, Tuple[int, int, int, int]]:
    entries: Dict[str, Tuple[int, int, int, int]] = {}
    pos = 0
    n = len(cd_bytes)
    while pos + 46 <= n:
        sig = cd_bytes[pos : pos + 4]
        if sig != b"PK\x01\x02":
            break
        (
            _,
            _ver_made,
            _ver_need,
            _flags,
            method,
            _mtime,
            _mdate,
            _crc,
            comp_size,
            uncomp_size,
            fname_len,
            extra_len,
            comment_len,
            _disk_start,
            _int_attr,
            _ext_attr,
            local_offset,
        ) = struct.unpack_from("<IHHHHHHIIIHHHHHII", cd_bytes, pos)
        name_start = pos + 46
        name_end = name_start + fname_len
        fname = cd_bytes[name_start:name_end].decode("utf-8", errors="replace")

        if comp_size == 0xFFFFFFFF or uncomp_size == 0xFFFFFFFF or local_offset == 0xFFFFFFFF:
            ep = name_end
            e_end = name_end + extra_len
            while ep + 4 <= e_end:
                eid, esz = struct.unpack_from("<HH", cd_bytes, ep)
                ep += 4
                if eid == 0x0001:
                    off = ep
                    if uncomp_size == 0xFFFFFFFF and off + 8 <= ep + esz:
                        uncomp_size = struct.unpack_from("<Q", cd_bytes, off)[0]
                        off += 8
                    if comp_size == 0xFFFFFFFF and off + 8 <= ep + esz:
                        comp_size = struct.unpack_from("<Q", cd_bytes, off)[0]
                        off += 8
                    if local_offset == 0xFFFFFFFF and off + 8 <= ep + esz:
                        local_offset = struct.unpack_from("<Q", cd_bytes, off)[0]
                    break
                ep += esz

        entries[fname] = (int(method), int(comp_size), int(uncomp_size), int(local_offset))
        pos = name_end + extra_len + comment_len
    return entries


def _download_entry(url: str, entry_name: str, info: Tuple[int, int, int, int], dst_path: Path) -> None:
    method, comp_size, uncomp_size, local_offset = info
    # Fetch enough headroom for local header + filename + extra field + compressed payload
    fetch_end = local_offset + 30 + len(entry_name.encode("utf-8")) + 1024 + comp_size - 1
    blob = _fetch_range(url, local_offset, fetch_end)
    if blob[:4] != b"PK\x03\x04":
        raise RuntimeError(f"Invalid local ZIP header for {entry_name}")
    l_fname_len, l_extra_len = struct.unpack_from("<HH", blob, 26)
    payload_start = 30 + l_fname_len + l_extra_len
    payload_end = payload_start + comp_size
    if payload_end > len(blob):
        extra_needed_start = local_offset + len(blob)
        extra_needed_end = local_offset + payload_end - 1
        blob += _fetch_range(url, extra_needed_start, extra_needed_end)
    payload = blob[payload_start:payload_end]

    if method == 8:
        data = zlib.decompress(payload, -15)
    elif method == 0:
        data = payload
    else:
        raise RuntimeError(f"Unsupported ZIP compression method {method} for {entry_name}")

    if len(data) != uncomp_size:
        raise RuntimeError(f"Decompressed size mismatch for {entry_name}: {len(data)} != {uncomp_size}")

    dst_path.parent.mkdir(parents=True, exist_ok=True)
    tmp_path = dst_path.with_suffix(dst_path.suffix + ".tmp")
    tmp_path.write_bytes(data)
    tmp_path.replace(dst_path)
    if os.name != "nt" and dst_path.name.endswith(".x86_64"):
        try:
            dst_path.chmod(0o755)
        except OSError:
            pass
    print(f"[OK] Installed {dst_path} ({len(data) / (1024 * 1024):.1f} MB)")


def _resolve_required_entries(target: str) -> Tuple[str, ...]:
    if target == "all":
        return TARGETS["windows"] + TARGETS["linux"]
    return TARGETS[target]


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Fetch Godot 4.7.2-stable Windows/Linux x86_64 export templates via HTTP Range requests."
    )
    parser.add_argument(
        "--target",
        choices=("windows", "linux", "all"),
        default="all",
        help="Which platform export templates to ensure are installed (default: all).",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    target_dir = get_target_dir()
    required = _resolve_required_entries(args.target)
    missing = [e for e in required if not (target_dir / Path(e).name).exists()]
    if not missing:
        print(f"[OK] Export templates ({args.target}) already installed in {target_dir}")
        return 0

    optional_missing = [e for e in OPTIONAL_ENTRIES if not (target_dir / Path(e).name).exists()]

    last_err: Exception | None = None
    for url in URLS:
        try:
            print(f"Probing {url} ...")
            final_url, total_size = _head_final_url(url)
            cd_offset, cd_size = _locate_central_dir(final_url, total_size)
            cd_bytes = _fetch_range(final_url, cd_offset, cd_offset + cd_size - 1)
            entries = _parse_central_dir(cd_bytes)
            for req_entry in missing:
                if req_entry not in entries:
                    raise RuntimeError(f"Entry '{req_entry}' not found in export templates archive")
                _download_entry(final_url, req_entry, entries[req_entry], target_dir / Path(req_entry).name)
            for opt_entry in optional_missing:
                if opt_entry in entries:
                    _download_entry(final_url, opt_entry, entries[opt_entry], target_dir / Path(opt_entry).name)
            return 0
        except Exception as exc:  # noqa: BLE001
            last_err = exc
            print(f"[WARN] Failed {url}: {exc}", file=sys.stderr)

    print(f"[ERROR] Could not fetch export templates ({args.target}): {last_err}", file=sys.stderr)
    return 1


if __name__ == "__main__":
    raise SystemExit(main())
