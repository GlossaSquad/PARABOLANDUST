"""Local eerie sprite distortion, animation variation, and pixelation pipeline.

Supports two backends:
1) `local_fx` (default): Zero-dependency CPU Pillow + NumPy uncanny/liminal distortion
   that progressively ruins raw candid PNGs, generates idle/talk/attack/hurt variations,
   and pixelizes them for Godot's RoomBillboard2D.
2) `fastsd`: Connects to a local FastSD CPU Web UI / API server using weak-RAM settings
   (512x512, SD-Turbo / SDXS-512-DreamShaper, TAESD enabled, 2-4 steps, CFG 1.0-1.2,
   recursive 0.25 strength + 1% zoom morphing) with automatic cutout preservation.

Convention:
Reads `<pngs-dir>/<name>.png` and outputs `<pngs-dir>/<name>/*.png`.
"""

from __future__ import annotations

import argparse
import base64
import io
import json
import math
import sys
import urllib.error
import urllib.request
from collections import deque
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
from PIL import Image, ImageEnhance

DEFAULT_PNGS_DIR = Path(__file__).resolve().parent.parent / "parabolan-dust" / "assets" / "pngs"

# Weak-RAM FastSD CPU Web UI defaults (512x512, SD-Turbo / SDXS-512-DreamShaper + TAESD)
FASTSD_DEFAULTS: Dict[str, object] = {
    "size": 512,
    "steps": 3,  # 2..4 steps
    "guidance_scale": 1.1,  # CFG 1.0..1.2
    "use_taesd": True,
    "model": "sd-turbo",  # or "sdxs-512-dreamshaper"
    "morph_strength": 0.25,
    "morph_zoom": 1.01,
}

# Exact prompt presets for FastSD CPU img2img distortion
SUBTLE_UNCANNY = (
    "raw candid flash photography, waxy pale mannequin skin, wide unblinking eyes, "
    "slightly asymmetrical face, stiff unnatural smile, deadpan stare, harsh shadows, high contrast"
)
LIMINAL_WARP = (
    "eerie liminal space photograph, warped perspective, stretched shadows, eerie stillness, "
    "dim fluorescent lighting, analog film grain, unsettling atmosphere, high contrast"
)
PAINTED_MUTATION = (
    "dark vintage oil painting style, distorted facial proportions, hollow dark eyes, "
    "heavy impasto brushstrokes, stark chiaroscuro lighting, muted desaturated colors"
)
NEGATIVE_PROMPT = "smooth skin, beauty filter, studio lighting, symmetrical, cute, soft blur"

CHARACTER_SPECS: Dict[str, Dict[str, object]] = {
    "arp": {"pixel_h": 144, "close_file": "close-arp.png", "open_file": "open-arp.png"},
    "gio": {"pixel_h": 144, "close_file": "gio-closed.png", "open_file": "gio-open.png"},
}

EMMA_STAGES: List[Tuple[str, float, str]] = [
    ("stage_0_calm", 0.0, "normal"),
    ("stage_1_tense", 0.30, "uncanny"),
    ("stage_2_angry", 0.58, "liminal"),
    ("stage_3_furious", 0.86, "painted"),
]

ENEMY_SPECS: Dict[str, Dict[str, object]] = {
    "fluffy_rabbit": {"severity": 0.38, "preset": "uncanny", "pixel_h": 128, "seed": 301},
    "static_hound": {"severity": 0.52, "preset": "liminal", "pixel_h": 128, "seed": 402},
    "syntax_leech": {"severity": 0.64, "preset": "liminal", "pixel_h": 128, "seed": 503},
    "flag_jammer": {"severity": 0.72, "preset": "painted", "pixel_h": 128, "seed": 604},
    "rust_warden": {"severity": 0.82, "preset": "painted", "pixel_h": 144, "seed": 705},
    "null_auditor": {"severity": 0.92, "preset": "painted", "pixel_h": 144, "seed": 806},
    "door_boss": {"severity": 0.50, "preset": "painted", "pixel_h": 144, "seed": 911},
    "win95_bsod": {"severity": 0.45, "preset": "liminal", "pixel_h": 144, "seed": 922},
    "pencil_boss": {"severity": 0.58, "preset": "painted", "pixel_h": 144, "seed": 933},
    "rhythm_phantom": {"severity": 0.52, "preset": "liminal", "pixel_h": 144, "seed": 944},
}


def extract_cutout_rgba(img: Image.Image, bg_tol: float = 34.0) -> Image.Image:
    """Extracts a clean transparent cutout using corner-seeded BFS flood-fill.

    Never performs global white color-keying so white fur or pale skin stay intact.
    """
    rgba = img.convert("RGBA")
    arr = np.array(rgba, dtype=np.uint8)
    alpha = arr[:, :, 3]
    opaque_ratio = float(np.mean(alpha > 240))

    if opaque_ratio < 0.95:
        mask = alpha >= 128
    else:
        rgb = arr[:, :, :3].astype(np.float32)
        h, w = rgb.shape[:2]
        corners = np.array(
            [rgb[0, 0], rgb[0, w - 1], rgb[h - 1, 0], rgb[h - 1, w - 1]], dtype=np.float32
        )
        bg_ref = np.median(corners, axis=0)
        dist = np.linalg.norm(rgb - bg_ref, axis=2)

        visited = np.zeros((h, w), dtype=bool)
        is_bg = np.zeros((h, w), dtype=bool)
        q: deque[Tuple[int, int]] = deque()

        for x in range(w):
            for y in (0, h - 1):
                if not visited[y, x] and dist[y, x] <= bg_tol:
                    visited[y, x] = True
                    q.append((y, x))
        for y in range(h):
            for x in (0, w - 1):
                if not visited[y, x] and dist[y, x] <= bg_tol:
                    visited[y, x] = True
                    q.append((y, x))

        while q:
            cy, cx = q.popleft()
            is_bg[cy, cx] = True
            for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx]:
                    visited[ny, nx] = True
                    if dist[ny, nx] <= bg_tol:
                        q.append((ny, nx))

        # 1px anti-halo edge cleanup for bright fringe touching background
        fg = ~is_bg
        bg_up = np.pad(is_bg[:-1, :], ((1, 0), (0, 0)), constant_values=False)
        bg_dn = np.pad(is_bg[1:, :], ((0, 1), (0, 0)), constant_values=False)
        bg_lt = np.pad(is_bg[:, :-1], ((0, 0), (1, 0)), constant_values=False)
        bg_rt = np.pad(is_bg[:, 1:], ((0, 0), (0, 1)), constant_values=False)
        border_fg = fg & (bg_up | bg_dn | bg_lt | bg_rt)
        bright_halo = border_fg & (dist <= bg_tol * 1.45)
        mask = fg & (~bright_halo)
        arr[:, :, 3] = np.where(mask, 255, 0).astype(np.uint8)

    ys, xs = np.where(mask)
    if len(xs) == 0 or len(ys) == 0:
        return rgba

    x0, x1 = int(xs.min()), int(xs.max())
    y0, y1 = int(ys.min()), int(ys.max())
    bw = max(1, x1 - x0 + 1)
    bh = max(1, y1 - y0 + 1)
    pad_x = max(4, int(round(bw * 0.06)))
    pad_top = max(4, int(round(bh * 0.06)))
    pad_bot = max(2, int(round(bh * 0.02)))

    out_w = bw + pad_x * 2
    out_h = bh + pad_top + pad_bot
    cropped = Image.fromarray(arr[y0 : y1 + 1, x0 : x1 + 1], mode="RGBA")
    canvas = Image.new("RGBA", (out_w, out_h), (0, 0, 0, 0))
    canvas.paste(cropped, (pad_x, pad_top))
    return canvas


def remove_small_alpha_specks(rgba: Image.Image, min_ratio: float = 0.01) -> Image.Image:
    """Zeros alpha for disconnected opaque islands smaller than min_ratio of the largest component."""
    arr = np.array(rgba.convert("RGBA"), dtype=np.uint8)
    mask = arr[:, :, 3] >= 128
    h, w = mask.shape
    visited = np.zeros((h, w), dtype=bool)
    components: List[List[Tuple[int, int]]] = []

    ys, xs = np.where(mask)
    for sy, sx in zip(ys.tolist(), xs.tolist()):
        if visited[sy, sx]:
            continue
        comp: List[Tuple[int, int]] = []
        stack: List[Tuple[int, int]] = [(sy, sx)]
        visited[sy, sx] = True
        while stack:
            cy, cx = stack.pop()
            comp.append((cy, cx))
            for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and mask[ny, nx]:
                    visited[ny, nx] = True
                    stack.append((ny, nx))
        components.append(comp)

    if not components:
        return rgba.convert("RGBA")

    max_area = max(len(c) for c in components)
    threshold = max(1.0, float(max_area) * min_ratio)
    keep = np.zeros((h, w), dtype=bool)
    for comp in components:
        if len(comp) >= threshold:
            for cy, cx in comp:
                keep[cy, cx] = True

    arr[:, :, 3] = np.where(keep, arr[:, :, 3], 0).astype(np.uint8)
    return Image.fromarray(arr, mode="RGBA")


def crop_pair_shared_bbox(
    img_a: Image.Image,
    img_b: Image.Image,
    pad_side_ratio: float = 0.06,
    pad_bottom_ratio: float = 0.02,
) -> Tuple[Image.Image, Image.Image]:
    """Crops two paired RGBA frames to one shared union bounding box so mouth flaps never shift."""
    rgba_a = img_a.convert("RGBA")
    rgba_b = img_b.convert("RGBA")
    if rgba_a.size != rgba_b.size:
        rgba_b = rgba_b.resize(rgba_a.size, Image.Resampling.NEAREST)

    arr_a = np.array(rgba_a, dtype=np.uint8)
    arr_b = np.array(rgba_b, dtype=np.uint8)
    union_mask = (arr_a[:, :, 3] >= 128) | (arr_b[:, :, 3] >= 128)
    ys, xs = np.where(union_mask)
    if len(xs) == 0 or len(ys) == 0:
        return rgba_a, rgba_b

    x0, x1 = int(xs.min()), int(xs.max())
    y0, y1 = int(ys.min()), int(ys.max())
    bw = max(1, x1 - x0 + 1)
    bh = max(1, y1 - y0 + 1)
    pad_x = max(4, int(round(bw * pad_side_ratio)))
    pad_top = max(4, int(round(bh * pad_side_ratio)))
    pad_bot = max(2, int(round(bh * pad_bottom_ratio)))

    out_w = bw + pad_x * 2
    out_h = bh + pad_top + pad_bot

    def _paste_cropped(arr: np.ndarray) -> Image.Image:
        cropped = Image.fromarray(arr[y0 : y1 + 1, x0 : x1 + 1], mode="RGBA")
        canvas = Image.new("RGBA", (out_w, out_h), (0, 0, 0, 0))
        canvas.paste(cropped, (pad_x, pad_top))
        return canvas

    return _paste_cropped(arr_a), _paste_cropped(arr_b)


def _sample_bilinear_rgba(arr: np.ndarray, grid_x: np.ndarray, grid_y: np.ndarray) -> np.ndarray:
    """Samples an RGBA uint8 array at floating-point coordinates via bilinear interpolation."""
    h, w = arr.shape[:2]
    x0 = np.floor(grid_x).astype(np.int32)
    y0 = np.floor(grid_y).astype(np.int32)
    x1 = x0 + 1
    y1 = y0 + 1

    wx = (grid_x - x0)[:, :, None]
    wy = (grid_y - y0)[:, :, None]

    valid00 = (x0 >= 0) & (x0 < w) & (y0 >= 0) & (y0 < h)
    valid10 = (x1 >= 0) & (x1 < w) & (y0 >= 0) & (y0 < h)
    valid01 = (x0 >= 0) & (x0 < w) & (y1 >= 0) & (y1 < h)
    valid11 = (x1 >= 0) & (x1 < w) & (y1 >= 0) & (y1 < h)

    cx0 = np.clip(x0, 0, w - 1)
    cx1 = np.clip(x1, 0, w - 1)
    cy0 = np.clip(y0, 0, h - 1)
    cy1 = np.clip(y1, 0, h - 1)

    f = arr.astype(np.float32)
    p00 = f[cy0, cx0] * valid00[:, :, None]
    p10 = f[cy0, cx1] * valid10[:, :, None]
    p01 = f[cy1, cx0] * valid01[:, :, None]
    p11 = f[cy1, cx1] * valid11[:, :, None]

    top = p00 * (1.0 - wx) + p10 * wx
    bot = p01 * (1.0 - wx) + p11 * wx
    out = top * (1.0 - wy) + bot * wy
    return np.clip(out, 0, 255).astype(np.uint8)


def _apply_zoom(rgba: Image.Image, zoom: float) -> Image.Image:
    """Applies centered zoom while preserving the bottom anchor."""
    if abs(zoom - 1.0) < 1e-4:
        return rgba
    w, h = rgba.size
    nw = max(4, int(round(w * zoom)))
    nh = max(4, int(round(h * zoom)))
    scaled = rgba.resize((nw, nh), Image.Resampling.BILINEAR)
    canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    ox = (w - nw) // 2
    oy = h - nh  # Anchor feet at bottom edge
    canvas.paste(scaled, (ox, oy))
    return canvas


def distort_image_local(
    rgba: Image.Image,
    severity: float,
    variant: str = "idle",
    frame_idx: int = 0,
    seed: int = 42,
) -> Image.Image:
    """Applies progressive uncanny distortion and animation variations offline."""
    rng = np.random.default_rng(seed + frame_idx * 97 + sum(ord(c) for c in variant))
    work = rgba.copy()

    # Animation zoom / scale variations
    if variant == "idle" and frame_idx > 0:
        work = _apply_zoom(work, float(FASTSD_DEFAULTS["morph_zoom"]) ** frame_idx)
    elif variant == "attack":
        work = _apply_zoom(work, 1.07 if frame_idx == 0 else 1.14)
    elif variant == "hurt":
        work = _apply_zoom(work, 0.94)

    arr = np.array(work, dtype=np.uint8)
    h, w = arr.shape[:2]
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = xs / max(w - 1, 1) * 2.0 - 1.0
    ny = ys / max(h - 1, 1) * 2.0 - 1.0

    # 1. Geometric / uncanny facial & silhouette displacement
    dx = np.zeros_like(xs)
    dy = np.zeros_like(ys)

    if severity > 0.01:
        phase = frame_idx * 1.15 + (seed % 17) * 0.37
        # Asymmetric uncanny warp (stronger in upper/middle body & face)
        face_weight = np.exp(-((ny + 0.25) ** 2) * 2.4)
        warp_amp = (severity ** 1.25) * w * 0.042
        dx += np.sin(ny * 5.2 + phase) * warp_amp * (0.45 + 0.85 * face_weight)
        dx += nx * face_weight * severity * w * 0.025 * (1.0 if (seed % 2 == 0) else -1.0)
        dy += np.cos(nx * 4.4 - phase * 0.7) * (severity * h * 0.022)
        # Elongate slightly at high severity
        dy += (ny + 0.4) * (severity ** 1.5) * h * 0.035

    # Animation-specific pose warps (works even at severity=0.0 for talk)
    if variant == "talk":
        jaw_band = np.exp(-((ny + 0.08) ** 2) * 14.0)
        dy -= jaw_band * h * 0.032
        dx += ny * w * 0.014
    elif variant == "idle" and frame_idx > 0:
        breath_amp = (0.008 + severity * 0.014) * h
        dy += np.sin(frame_idx * 2.1 + nx * 1.5) * breath_amp * (1.0 - np.clip((ny + 1.0) * 0.5, 0.0, 1.0))
    elif variant == "attack":
        lunge_dir = 1.0 if frame_idx == 0 else -1.0
        dx += (1.0 - np.abs(ny)) * w * (0.045 + severity * 0.04) * lunge_dir
        dy -= np.exp(-((ny + 0.15) ** 2) * 8.0) * h * 0.045
    elif variant == "hurt":
        dx += np.sin(ny * 16.0) * w * 0.055
        dy += np.abs(nx) * h * 0.03

    # VHS/scanline tear distortion at medium/high severity or attack/hurt
    if severity >= 0.45 or variant in ("attack", "hurt"):
        tear_count = int(2 + severity * 7 + (3 if variant in ("attack", "hurt") else 0))
        for _ in range(tear_count):
            ty = int(rng.integers(0, max(1, h - 3)))
            th = int(rng.integers(1, max(2, int(h * 0.035))))
            shift = float(rng.integers(-int(max(2, w * (0.03 + severity * 0.06))), int(max(3, w * (0.03 + severity * 0.06)))))
            y_end = min(h, ty + th)
            dx[ty:y_end, :] += shift

    if np.any(dx != 0.0) or np.any(dy != 0.0):
        arr = _sample_bilinear_rgba(arr, xs + dx, ys + dy)

    # 2. Tonal / eerie flash / chiaroscuro / painted mutation passes
    rgb = arr[:, :, :3].astype(np.float32)
    alpha = arr[:, :, 3]
    fg_mask = alpha >= 128

    if severity > 0.01:
        # Desaturate + sickly pale / chiaroscuro tone curve
        luma = rgb[:, :, 0] * 0.299 + rgb[:, :, 1] * 0.587 + rgb[:, :, 2] * 0.114
        desat = min(0.78, severity * 0.72)
        rgb = rgb * (1.0 - desat) + luma[:, :, None] * desat

        # Waxy pale midtones + crushed dark shadows (subtle uncanny -> painted chiaroscuro)
        norm = rgb / 255.0
        contrast = 1.0 + severity * 0.95
        norm = np.clip((norm - 0.48) * contrast + 0.48, 0.0, 1.0)
        # Hollow dark eye/socket crushing in low luma
        dark_crush = np.where(norm < (0.22 + severity * 0.12), norm * (1.0 - severity * 0.55), norm)
        rgb = dark_crush * 255.0

        # Color cast: waxy cold cyan/gray at medium, harsh blood/sepia chiaroscuro at high
        if severity < 0.65:
            tint = np.array([0.96, 1.02, 0.99], dtype=np.float32)
        else:
            tint = np.array([1.08, 0.86, 0.82], dtype=np.float32)
        rgb = np.clip(rgb * tint, 0, 255)

        # Analog film grain inside foreground
        grain_sigma = 4.0 + severity * 16.0
        noise = rng.normal(0.0, grain_sigma, size=(h, w, 1)).astype(np.float32)
        rgb = np.where(fg_mask[:, :, None], np.clip(rgb + noise, 0, 255), rgb)

    # Variant color FX
    if variant == "attack":
        # Aggressive crimson flash / dark chiaroscuro surge
        threat = np.array([1.28, 0.78, 0.74], dtype=np.float32) if frame_idx == 1 else np.array([1.14, 0.88, 0.86], dtype=np.float32)
        rgb = np.clip(rgb * threat, 0, 255)
    elif variant == "hurt":
        # Bright red-white flash
        flash = np.array([255.0, 72.0, 72.0], dtype=np.float32)
        rgb = np.clip(rgb * 0.45 + flash * 0.55, 0, 255)

    out_arr = np.dstack([rgb.astype(np.uint8), alpha])
    out = Image.fromarray(out_arr, mode="RGBA")
    if severity > 0.55:
        out = ImageEnhance.Sharpness(out).enhance(1.0 + severity * 0.9)
    return out


def _prompt_for_preset(preset: str, variant: str) -> str:
    if preset == "uncanny":
        base = SUBTLE_UNCANNY
    elif preset == "liminal":
        base = LIMINAL_WARP
    else:
        base = PAINTED_MUTATION
    if variant == "attack":
        return base + ", lunging forward, wide open jaw, aggressive eerie glare"
    if variant == "hurt":
        return base + ", recoiling from impact, glitch distortion, harsh red flash"
    if variant == "talk":
        return base + ", mouth slightly open mid-sentence, eerie deadpan stare"
    return base


def distort_image_fastsd(
    rgba: Image.Image,
    fastsd_url: str,
    model_name: str,
    strength: float,
    preset: str,
    variant: str,
    seed: int,
) -> Image.Image:
    """Runs img2img against a local FastSD CPU Web UI / API endpoint."""
    size = int(FASTSD_DEFAULTS["size"])
    orig_w, orig_h = rgba.size
    alpha_mask = rgba.split()[3].resize((size, size), Image.Resampling.BILINEAR)
    # Composite on neutral dark gray before img2img, then reapply original silhouette alpha
    bg = Image.new("RGBA", rgba.size, (26, 26, 28, 255))
    comp = Image.alpha_composite(bg, rgba).convert("RGB").resize((size, size), Image.Resampling.BILINEAR)

    buf = io.BytesIO()
    comp.save(buf, format="PNG")
    b64_in = base64.b64encode(buf.getvalue()).decode("ascii")

    payload = {
        "init_images": [b64_in],
        "prompt": _prompt_for_preset(preset, variant),
        "negative_prompt": NEGATIVE_PROMPT,
        "steps": int(FASTSD_DEFAULTS["steps"]),
        "cfg_scale": float(FASTSD_DEFAULTS["guidance_scale"]),
        "denoising_strength": float(np.clip(strength, 0.15, 0.75)),
        "width": size,
        "height": size,
        "seed": seed,
        "use_taesd": bool(FASTSD_DEFAULTS["use_taesd"]),
        "model": model_name,
    }

    last_err: Optional[Exception] = None
    for endpoint in ("/sdapi/v1/img2img", "/api/v1/img2img", "/img2img"):
        url = fastsd_url.rstrip("/") + endpoint
        req = urllib.request.Request(
            url,
            data=json.dumps(payload).encode("utf-8"),
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        try:
            with urllib.request.urlopen(req, timeout=45) as resp:
                data = json.loads(resp.read().decode("utf-8"))
            images = data.get("images") or ([data["image"]] if "image" in data else [])
            if not images:
                raise RuntimeError(f"FastSD returned no images from {url}")
            raw_b64 = images[0].split(",", 1)[-1]
            out_rgb = Image.open(io.BytesIO(base64.b64decode(raw_b64))).convert("RGB")
            out_rgb = out_rgb.resize((size, size), Image.Resampling.BILINEAR)
            out_rgba = out_rgb.convert("RGBA")
            out_rgba.putalpha(alpha_mask)
            return out_rgba.resize((orig_w, orig_h), Image.Resampling.BILINEAR)
        except Exception as exc:  # noqa: BLE001
            last_err = exc
    raise RuntimeError(f"FastSD request failed at {fastsd_url}: {last_err}")


def pixelate_cutout(rgba: Image.Image, pixel_h: int = 128, colors: int = 40) -> Image.Image:
    """Downscales with NEAREST, quantizes RGB palette, and snaps crisp binary alpha."""
    w, h = rgba.size
    target_h = max(16, int(pixel_h))
    aspect = float(w) / max(float(h), 1.0)
    target_w = max(8, int(round(target_h * aspect)))
    small = rgba.resize((target_w, target_h), Image.Resampling.NEAREST)

    arr = np.array(small, dtype=np.uint8)
    alpha = np.where(arr[:, :, 3] >= 128, 255, 0).astype(np.uint8)

    if colors > 0:
        rgb_img = Image.fromarray(arr[:, :, :3], mode="RGB")
        quant = rgb_img.quantize(colors=max(4, int(colors)), method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
        rgb_q = np.array(quant.convert("RGB"), dtype=np.uint8)
    else:
        rgb_q = arr[:, :, :3]

    out = np.dstack([rgb_q, alpha])
    return Image.fromarray(out, mode="RGBA")


def pixelate_clean_nyanbert(rgba: Image.Image, pixel_h: int = 144) -> Image.Image:
    """Downsamples cleanly with NEAREST and binary alpha like Nyanbert — zero eerie distortion."""
    w, h = rgba.size
    target_h = max(16, int(pixel_h))
    aspect = float(w) / max(float(h), 1.0)
    target_w = max(8, int(round(target_h * aspect)))
    small = rgba.convert("RGBA").resize((target_w, target_h), Image.Resampling.NEAREST)
    arr = np.array(small, dtype=np.uint8)
    arr[:, :, 3] = np.where(arr[:, :, 3] >= 128, 255, 0).astype(np.uint8)
    return Image.fromarray(arr, mode="RGBA")


def _generate_frame(
    cutout: Image.Image,
    severity: float,
    preset: str,
    variant: str,
    frame_idx: int,
    seed: int,
    backend: str,
    fastsd_url: str,
    fastsd_model: str,
    fastsd_warned: List[bool],
) -> Image.Image:
    if backend == "fastsd" and severity > 0.01:
        try:
            if variant == "idle" and frame_idx > 0:
                # Recursive 0.25-strength img2img + 1% zoom morphing across frames
                cur = cutout
                for step_i in range(frame_idx + 1):
                    st_strength = severity if step_i == 0 else float(FASTSD_DEFAULTS["morph_strength"])
                    if step_i > 0:
                        cur = _apply_zoom(cur, float(FASTSD_DEFAULTS["morph_zoom"]))
                    cur = distort_image_fastsd(cur, fastsd_url, fastsd_model, st_strength, preset, variant, seed + step_i)
                return cur
            return distort_image_fastsd(cutout, fastsd_url, fastsd_model, severity, preset, variant, seed + frame_idx)
        except Exception as exc:  # noqa: BLE001
            if not fastsd_warned[0]:
                print(f"[WARN] FastSD CPU unreachable ({exc}); falling back to local_fx.", file=sys.stderr)
                fastsd_warned[0] = True
    return distort_image_local(cutout, severity=severity, variant=variant, frame_idx=frame_idx, seed=seed)


def process_entity(
    name: str,
    pngs_dir: Path,
    default_pixel_h: int,
    colors: int,
    backend: str,
    fastsd_url: str,
    fastsd_model: str,
    fastsd_warned: List[bool],
) -> int:
    out_dir = pngs_dir / name
    out_dir.mkdir(parents=True, exist_ok=True)
    written = 0

    if name in CHARACTER_SPECS:
        spec = CHARACTER_SPECS[name]
        pixel_h = default_pixel_h if default_pixel_h != 128 else int(spec["pixel_h"])
        close_path = out_dir / str(spec.get("close_file", ""))
        open_path = out_dir / str(spec.get("open_file", ""))

        if close_path.exists() and open_path.exists():
            clean_close = remove_small_alpha_specks(Image.open(close_path))
            clean_open = remove_small_alpha_specks(Image.open(open_path))
            crop_close, crop_open = crop_pair_shared_bbox(clean_close, clean_open)
            crop_close.save(pngs_dir / f"{name}.png")
            pix_close = pixelate_clean_nyanbert(crop_close, pixel_h=pixel_h)
            pix_open = pixelate_clean_nyanbert(crop_open, pixel_h=pixel_h)
            pix_close.save(out_dir / "idle_0.png")
            pix_close.save(out_dir / "idle_1.png")
            pix_open.save(out_dir / "talk.png")
            written = 3
            print(f"[OK] {name} (clean pair): generated {written} Nyanbert-style frames -> {out_dir}")
            return written

        src_path = pngs_dir / f"{name}.png"
        if not src_path.exists():
            print(f"[SKIP] Missing source image: {src_path}")
            return 0
        cutout = extract_cutout_rgba(Image.open(src_path))
        pix_clean = pixelate_clean_nyanbert(cutout, pixel_h=pixel_h)
        pix_clean.save(out_dir / "idle_0.png")
        pix_clean.save(out_dir / "idle_1.png")
        pix_clean.save(out_dir / "talk.png")
        written = 3
        print(f"[OK] {name} (clean single): generated {written} frames -> {out_dir}")
        return written

    src_path = pngs_dir / f"{name}.png"
    if not src_path.exists():
        print(f"[SKIP] Missing source image: {src_path}")
        return 0

    src_img = Image.open(src_path)
    cutout = extract_cutout_rgba(src_img)

    if name == "emma":
        pixel_h = max(default_pixel_h, 128)
        for idx, (stage_name, sev, preset) in enumerate(EMMA_STAGES):
            if sev <= 0.01:
                pixelate_clean_nyanbert(cutout, pixel_h=pixel_h).save(out_dir / f"{stage_name}.png")
                talk_frame = distort_image_local(cutout, severity=0.0, variant="talk", frame_idx=0, seed=901)
                pixelate_clean_nyanbert(talk_frame, pixel_h=pixel_h).save(out_dir / f"{stage_name}_talk.png")
            else:
                base_frame = _generate_frame(cutout, sev, preset, "idle", 0, 900 + idx * 31, backend, fastsd_url, fastsd_model, fastsd_warned)
                pixelate_cutout(base_frame, pixel_h=pixel_h, colors=colors).save(out_dir / f"{stage_name}.png")
                talk_frame = _generate_frame(cutout, sev, preset, "talk", 0, 901 + idx * 31, backend, fastsd_url, fastsd_model, fastsd_warned)
                pixelate_cutout(talk_frame, pixel_h=pixel_h, colors=colors).save(out_dir / f"{stage_name}_talk.png")
            written += 2

        boss_h = max(pixel_h, 144)
        for atk_idx in (0, 1):
            atk_frame = _generate_frame(cutout, 0.88, "painted", "attack", atk_idx, 950 + atk_idx, backend, fastsd_url, fastsd_model, fastsd_warned)
            pixelate_cutout(atk_frame, pixel_h=boss_h, colors=colors).save(out_dir / f"attack_{atk_idx}.png")
            written += 1
        hurt_frame = _generate_frame(cutout, 0.88, "painted", "hurt", 0, 955, backend, fastsd_url, fastsd_model, fastsd_warned)
        pixelate_cutout(hurt_frame, pixel_h=boss_h, colors=colors).save(out_dir / "hurt.png")
        written += 1
        print(f"[OK] {name}: generated {written} frames -> {out_dir}")
        return written

    spec = ENEMY_SPECS[name]
    sev = float(spec["severity"])
    preset = str(spec["preset"])
    pixel_h = default_pixel_h if default_pixel_h != 128 else int(spec["pixel_h"])
    seed = int(spec["seed"])

    for fi in (0, 1, 2):
        fr = _generate_frame(cutout, sev, preset, "idle", fi, seed, backend, fastsd_url, fastsd_model, fastsd_warned)
        pixelate_cutout(fr, pixel_h=pixel_h, colors=colors).save(out_dir / f"idle_{fi}.png")
        written += 1
    for atk_idx in (0, 1):
        fr = _generate_frame(cutout, sev, preset, "attack", atk_idx, seed + 20, backend, fastsd_url, fastsd_model, fastsd_warned)
        pixelate_cutout(fr, pixel_h=pixel_h, colors=colors).save(out_dir / f"attack_{atk_idx}.png")
        written += 1
    hurt_fr = _generate_frame(cutout, sev, preset, "hurt", 0, seed + 40, backend, fastsd_url, fastsd_model, fastsd_warned)
    pixelate_cutout(hurt_fr, pixel_h=pixel_h, colors=colors).save(out_dir / "hurt.png")
    written += 1

    print(f"[OK] {name} (severity={sev:.2f}): generated {written} frames -> {out_dir}")
    return written


def main() -> int:
    parser = argparse.ArgumentParser(description="Parabolan Dust eerie 2D sprite distortion & pixelation pipeline.")
    parser.add_argument("--backend", choices=("local_fx", "fastsd"), default="local_fx")
    parser.add_argument("--fastsd-url", default="http://127.0.0.1:8000")
    parser.add_argument("--fastsd-model", default=str(FASTSD_DEFAULTS["model"]))
    parser.add_argument("--pngs-dir", type=Path, default=DEFAULT_PNGS_DIR)
    parser.add_argument("--pixel-h", type=int, default=128)
    parser.add_argument("--colors", type=int, default=40)
    parser.add_argument("--only", default="", help="Optional single entity name (e.g. emma, fluffy_rabbit)")
    args = parser.parse_args()

    all_names = list(CHARACTER_SPECS.keys()) + ["emma"] + list(ENEMY_SPECS.keys())
    targets = [args.only.strip().lower()] if args.only.strip() else all_names
    unknown = [t for t in targets if t not in all_names]
    if unknown:
        print(f"[ERROR] Unknown entity name(s): {', '.join(unknown)}", file=sys.stderr)
        return 1

    fastsd_warned = [False]
    total = 0
    for name in targets:
        total += process_entity(
            name=name,
            pngs_dir=args.pngs_dir,
            default_pixel_h=args.pixel_h,
            colors=args.colors,
            backend=args.backend,
            fastsd_url=args.fastsd_url,
            fastsd_model=args.fastsd_model,
            fastsd_warned=fastsd_warned,
        )

    print(f"Done. Generated {total} sprite frames in {args.pngs_dir}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
