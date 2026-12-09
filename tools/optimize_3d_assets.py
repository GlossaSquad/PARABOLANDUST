#!/usr/bin/env python3
"""
Optimize 3D assets (.glb embedded textures + standalone model textures) for Parabolan Dust.
- Resizes embedded GLB images and companion PNG/JPG textures to retro-appropriate resolutions:
  * 512px max for first-person FlatHub3D props (`models/props/flat/`, `textures/flat/`)
  * 256px max for 360x270 pixelated 3D room props & enemies
- Re-encodes opaque GLB textures as compact JPEG (q=82) and preserves PNG alpha where needed.
- Preserves all geometry, UVs, rigs, animations, and material bindings losslessly.
"""

from __future__ import annotations

import io
import json
import os
import struct
import sys
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent / "parabolan-dust" / "assets"
MODELS_DIR = ROOT / "models"
TEXTURES_DIR = ROOT / "textures"

JPEG_QUALITY = 82


def has_meaningful_alpha(img: Image.Image) -> bool:
    if img.mode in ("RGBA", "LA") or (img.mode == "P" and "transparency" in img.info):
        rgba = img.convert("RGBA")
        alpha = rgba.getchannel("A")
        lo, _hi = alpha.getextrema()
        return lo < 250
    return False


def max_dim_for_path(p: Path) -> int:
    s = str(p).replace("\\", "/").lower()
    if "/flat/" in s or "/textures/" in s:
        return 512
    return 256


def optimize_image_bytes(raw: bytes, max_dim: int, keep_format: str | None = None) -> tuple[bytes, str]:
    with Image.open(io.BytesIO(raw)) as img:
        img.load()
        w, h = img.size
        needs_resize = max(w, h) > max_dim
        if needs_resize:
            scale = max_dim / float(max(w, h))
            nw = max(4, int(round(w * scale)))
            nh = max(4, int(round(h * scale)))
            img = img.resize((nw, nh), Image.Resampling.LANCZOS)

        uses_alpha = has_meaningful_alpha(img)
        out = io.BytesIO()
        if keep_format == "PNG" or (keep_format is None and uses_alpha):
            if uses_alpha:
                img.convert("RGBA").save(out, format="PNG", optimize=True, compress_level=9)
            else:
                img.convert("RGB").save(out, format="PNG", optimize=True, compress_level=9)
            return out.getvalue(), "image/png"
        else:
            img.convert("RGB").save(out, format="JPEG", quality=JPEG_QUALITY, optimize=True)
            return out.getvalue(), "image/jpeg"


def optimize_glb(path: Path) -> tuple[int, int]:
    orig_data = path.read_bytes()
    orig_size = len(orig_data)
    if orig_size < 20 or orig_data[:4] != b"glTF":
        return orig_size, orig_size

    version, _total_len = struct.unpack("<II", orig_data[4:12])
    if version != 2:
        return orig_size, orig_size

    offset = 12
    json_bytes = None
    bin_bytes = None
    while offset + 8 <= orig_size:
        chunk_len, chunk_type = struct.unpack("<I4s", orig_data[offset : offset + 8])
        chunk_data = orig_data[offset + 8 : offset + 8 + chunk_len]
        if chunk_type == b"JSON":
            json_bytes = chunk_data
        elif chunk_type == b"BIN\x00":
            bin_bytes = chunk_data
        offset += 8 + chunk_len

    if json_bytes is None or bin_bytes is None:
        return orig_size, orig_size

    gltf = json.loads(json_bytes.decode("utf-8"))
    images = gltf.get("images", [])
    buffer_views = gltf.get("bufferViews", [])
    if not images or not buffer_views:
        return orig_size, orig_size

    # Collect bufferView indices used by non-image structures (safety check)
    non_image_bvs: set[int] = set()
    for acc in gltf.get("accessors", []):
        if "bufferView" in acc:
            non_image_bvs.add(acc["bufferView"])
        sp = acc.get("sparse", {})
        if "indices" in sp and "bufferView" in sp["indices"]:
            non_image_bvs.add(sp["indices"]["bufferView"])
        if "values" in sp and "bufferView" in sp["values"]:
            non_image_bvs.add(sp["values"]["bufferView"])

    bv_to_images: dict[int, list[dict]] = {}
    for im in images:
        bv_idx = im.get("bufferView")
        if bv_idx is not None and bv_idx not in non_image_bvs:
            bv_to_images.setdefault(bv_idx, []).append(im)

    if not bv_to_images:
        return orig_size, orig_size

    max_dim = max_dim_for_path(path)
    new_bin = bytearray()

    for bv_idx, bv in enumerate(buffer_views):
        old_off = bv.get("byteOffset", 0)
        old_len = bv["byteLength"]
        raw_slice = bin_bytes[old_off : old_off + old_len]

        # 4-byte align start offset
        pad = (-len(new_bin)) % 4
        if pad:
            new_bin.extend(b"\x00" * pad)
        new_off = len(new_bin)

        if bv_idx in bv_to_images:
            try:
                opt_bytes, mime = optimize_image_bytes(raw_slice, max_dim=max_dim)
                if len(opt_bytes) < len(raw_slice):
                    new_bin.extend(opt_bytes)
                    bv["byteOffset"] = new_off
                    bv["byteLength"] = len(opt_bytes)
                    for im in bv_to_images[bv_idx]:
                        im["mimeType"] = mime
                else:
                    new_bin.extend(raw_slice)
                    bv["byteOffset"] = new_off
                    bv["byteLength"] = len(raw_slice)
            except Exception as exc:
                print(f"  [warn] {path.name} bv={bv_idx}: {exc}")
                new_bin.extend(raw_slice)
                bv["byteOffset"] = new_off
                bv["byteLength"] = len(raw_slice)
        else:
            new_bin.extend(raw_slice)
            bv["byteOffset"] = new_off
            bv["byteLength"] = len(raw_slice)

    # Pad BIN chunk to 4 bytes
    bin_pad = (-len(new_bin)) % 4
    if bin_pad:
        new_bin.extend(b"\x00" * bin_pad)

    if gltf.get("buffers"):
        gltf["buffers"][0]["byteLength"] = len(new_bin)

    new_json = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    json_pad = (-len(new_json)) % 4
    if json_pad:
        new_json += b" " * json_pad

    total_len = 12 + 8 + len(new_json) + 8 + len(new_bin)
    if total_len >= orig_size:
        return orig_size, orig_size

    out = bytearray()
    out.extend(struct.pack("<4sII", b"glTF", 2, total_len))
    out.extend(struct.pack("<I4s", len(new_json), b"JSON"))
    out.extend(new_json)
    out.extend(struct.pack("<I4s", len(new_bin), b"BIN\x00"))
    out.extend(new_bin)

    path.write_bytes(bytes(out))
    return orig_size, len(out)


def optimize_standalone_image(path: Path) -> tuple[int, int]:
    orig_bytes = path.read_bytes()
    orig_size = len(orig_bytes)
    ext = path.suffix.lower()
    max_dim = max_dim_for_path(path)
    keep_fmt = "PNG" if ext == ".png" else "JPEG"
    try:
        opt_bytes, _mime = optimize_image_bytes(orig_bytes, max_dim=max_dim, keep_format=keep_fmt)
        if len(opt_bytes) < orig_size:
            path.write_bytes(opt_bytes)
            return orig_size, len(opt_bytes)
    except Exception as exc:
        print(f"  [warn] {path.name}: {exc}")
    return orig_size, orig_size


def main() -> int:
    glb_before = glb_after = 0
    glb_count = 0
    for p in sorted(MODELS_DIR.rglob("*.glb")):
        b, a = optimize_glb(p)
        glb_before += b
        glb_after += a
        glb_count += 1

    img_before = img_after = 0
    img_count = 0
    for base in (MODELS_DIR, TEXTURES_DIR):
        if not base.exists():
            continue
        for ext in ("*.png", "*.jpg", "*.jpeg"):
            for p in sorted(base.rglob(ext)):
                b, a = optimize_standalone_image(p)
                img_before += b
                img_after += a
                img_count += 1

    print(f"GLB files ({glb_count}): {glb_before/1e6:.1f} MB -> {glb_after/1e6:.1f} MB (saved {(glb_before-glb_after)/1e6:.1f} MB)")
    print(f"Standalone textures ({img_count}): {img_before/1e6:.1f} MB -> {img_after/1e6:.1f} MB (saved {(img_before-img_after)/1e6:.1f} MB)")
    tot_b = glb_before + img_before
    tot_a = glb_after + img_after
    print(f"TOTAL: {tot_b/1e6:.1f} MB -> {tot_a/1e6:.1f} MB (saved {(tot_b-tot_a)/1e6:.1f} MB, -{100*(1-tot_a/max(tot_b,1)):.1f}%)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
