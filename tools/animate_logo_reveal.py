#!/usr/bin/env python3
r"""Create staggered element-by-element reveal animations (MP4 + GIF) for ASCII/stroke logos.

Each distinct connected stroke element (\, /, _, ,, ., (, ), etc.) appears at its own
time so the full logo resolves over `--duration / --speed` seconds (default 3.0 s).

Usage examples:
  python tools/animate_logo_reveal.py --input references/logos/logoingame.png
  python tools/animate_logo_reveal.py --input references/logos/logoingame.png --speed 1.5 --order ltr
  python tools/animate_logo_reveal.py --input references/logos/logoingame.png --duration 3.0 --fade 0 --order slash-groups
"""

from __future__ import annotations

import argparse
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile
from collections import deque
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from PIL import Image


@dataclass
class Component:
    cid: int
    ys: np.ndarray
    xs: np.ndarray
    cx: float
    cy: float
    area: int
    angle_deg: float
    group: str  # "backslash", "slash", "horiz", "other"


def parse_hex_color(value: str) -> tuple[int, int, int]:
    cleaned = value.strip().lstrip("#")
    if len(cleaned) != 6 or not re.fullmatch(r"[0-9a-fA-F]{6}", cleaned):
        raise ValueError(f"Invalid hex color: {value!r} (expected #RRGGBB)")
    return (int(cleaned[0:2], 16), int(cleaned[2:4], 16), int(cleaned[4:6], 16))


def sanitize_stem(name: str) -> str:
    stem = Path(name).stem
    # Strip unicode control/separator chars (e.g. U+2028) and collapse spaces
    stem = "".join(ch if (ch.isalnum() or ch in "-_") else "_" for ch in stem)
    stem = re.sub(r"_+", "_", stem).strip("_")
    return stem or "logo"


def classify_component(ys: np.ndarray, xs: np.ndarray) -> tuple[float, str]:
    """Classify stroke orientation via 2D covariance principal axis."""
    if len(xs) < 8:
        return 0.0, "other"
    dx = xs.astype(np.float64) - xs.mean()
    dy = ys.astype(np.float64) - ys.mean()
    cov = np.cov(np.vstack([dx, dy]))
    eigvals, eigvecs = np.linalg.eigh(cov)
    # Principal eigenvector (largest eigenvalue is index 1)
    vx, vy = eigvecs[0, 1], eigvecs[1, 1]
    ratio = (eigvals[1] / (eigvals[0] + 1e-6)) if eigvals[1] > 0 else 1.0
    if ratio < 2.2:
        return 0.0, "other"
    # Image coords: +x right, +y down
    angle = math.degrees(math.atan2(vy, vx))
    # Normalize to (-90, 90]
    while angle <= -90.0:
        angle += 180.0
    while angle > 90.0:
        angle -= 180.0
    if abs(angle) < 18.0:
        return angle, "horiz"
    if 18.0 <= angle <= 75.0:
        return angle, "backslash"  # top-left to bottom-right
    if -75.0 <= angle <= -18.0:
        return angle, "slash"  # bottom-left to top-right
    return angle, "other"


def extract_components(
    alpha: np.ndarray,
    alpha_threshold: int = 20,
    min_area: int = 10,
) -> list[Component]:
    """Find 8-connected components on the alpha mask and merge tiny specks into nearest neighbor."""
    mask = alpha > alpha_threshold
    ys_all, xs_all = np.where(mask)
    if len(ys_all) == 0:
        raise ValueError("Input image has no visible pixels above alpha threshold.")

    h, w = mask.shape
    labels = np.full((h, w), -1, dtype=np.int32)
    raw: list[tuple[np.ndarray, np.ndarray]] = []

    for y0, x0 in zip(ys_all, xs_all):
        yi = int(y0)
        xi = int(x0)
        if labels[yi, xi] != -1:
            continue
        cid = len(raw)
        q = deque([(yi, xi)])
        labels[yi, xi] = cid
        cys: list[int] = []
        cxs: list[int] = []
        while q:
            y, x = q.popleft()
            cys.append(y)
            cxs.append(x)
            y_lo = 0 if y == 0 else y - 1
            y_hi = h - 1 if y == h - 1 else y + 1
            x_lo = 0 if x == 0 else x - 1
            x_hi = w - 1 if x == w - 1 else x + 1
            for ny in range(y_lo, y_hi + 1):
                for nx in range(x_lo, x_hi + 1):
                    if mask[ny, nx] and labels[ny, nx] == -1:
                        labels[ny, nx] = cid
                        q.append((ny, nx))
        raw.append((np.array(cys, dtype=np.int32), np.array(cxs, dtype=np.int32)))

    major_idx = [i for i, (cys, _) in enumerate(raw) if len(cys) >= min_area]
    if not major_idx:
        major_idx = list(range(len(raw)))

    # Map major indices to compact list
    groups_y: dict[int, list[np.ndarray]] = {i: [raw[i][0]] for i in major_idx}
    groups_x: dict[int, list[np.ndarray]] = {i: [raw[i][1]] for i in major_idx}
    major_centers = np.array(
        [[raw[i][0].mean(), raw[i][1].mean()] for i in major_idx],
        dtype=np.float64,
    )

    # Attach tiny anti-alias specks to nearest major component
    major_set = set(major_idx)
    for i, (cys, cxs) in enumerate(raw):
        if i in major_set:
            continue
        pt = np.array([cys.mean(), cxs.mean()], dtype=np.float64)
        dists = np.sum((major_centers - pt) ** 2, axis=1)
        nearest = major_idx[int(np.argmin(dists))]
        groups_y[nearest].append(cys)
        groups_x[nearest].append(cxs)

    components: list[Component] = []
    for new_id, orig_i in enumerate(major_idx):
        ys = np.concatenate(groups_y[orig_i])
        xs = np.concatenate(groups_x[orig_i])
        angle, group = classify_component(ys, xs)
        components.append(
            Component(
                cid=new_id,
                ys=ys,
                xs=xs,
                cx=float(xs.mean()),
                cy=float(ys.mean()),
                area=int(len(ys)),
                angle_deg=angle,
                group=group,
            )
        )
    return components


def order_components(
    components: list[Component],
    order: str,
    width: int,
    height: int,
    seed: int,
) -> list[Component]:
    rng = np.random.default_rng(seed)
    items = list(components)
    if order == "random":
        rng.shuffle(items)
        return items
    if order == "ltr":
        return sorted(items, key=lambda c: (c.cx, c.cy))
    if order == "rtl":
        return sorted(items, key=lambda c: (-c.cx, c.cy))
    if order == "ttb":
        return sorted(items, key=lambda c: (c.cy, c.cx))
    if order == "btt":
        return sorted(items, key=lambda c: (-c.cy, c.cx))
    if order == "center-out":
        mx, my = width / 2.0, height / 2.0
        return sorted(items, key=lambda c: math.hypot(c.cx - mx, c.cy - my))
    if order == "edges-in":
        mx, my = width / 2.0, height / 2.0
        return sorted(items, key=lambda c: -math.hypot(c.cx - mx, c.cy - my))
    if order == "slash-groups":
        rank = {"backslash": 0, "horiz": 1, "slash": 2, "other": 3}
        return sorted(items, key=lambda c: (rank.get(c.group, 3), c.cx, c.cy))
    raise ValueError(f"Unsupported order: {order}")


def build_label_map(components: list[Component], h: int, w: int) -> np.ndarray:
    """Return int32 map of shape (h, w) where each pixel holds its ordered component index or -1."""
    label_map = np.full((h, w), -1, dtype=np.int32)
    for idx, comp in enumerate(components):
        label_map[comp.ys, comp.xs] = idx
    return label_map


def choose_background(fg_rgb: np.ndarray, alpha: np.ndarray, bg_arg: str) -> tuple[int, int, int]:
    if bg_arg.lower() != "auto":
        return parse_hex_color(bg_arg)
    mask = alpha > 20
    mean_rgb = fg_rgb[mask].mean(axis=0)
    lum = 0.299 * mean_rgb[0] + 0.587 * mean_rgb[1] + 0.114 * mean_rgb[2]
    return (13, 15, 18) if lum >= 128.0 else (255, 255, 255)


def compute_canvas_geometry(
    src_w: int, src_h: int, target_width: int, padding: int
) -> tuple[int, int, int, int, int, int]:
    """Return even (canvas_w, canvas_h) plus scaled logo (logo_w, logo_h, offset_x, offset_y)."""
    inner_w = max(64, target_width - 2 * padding)
    scale = inner_w / src_w
    logo_w = max(1, int(round(src_w * scale)))
    logo_h = max(1, int(round(src_h * scale)))
    canvas_w = logo_w + 2 * padding
    canvas_h = logo_h + 2 * padding
    # H.264 yuv420p requires even dimensions
    if canvas_w % 2 != 0:
        canvas_w += 1
    if canvas_h % 2 != 0:
        canvas_h += 1
    offset_x = (canvas_w - logo_w) // 2
    offset_y = (canvas_h - logo_h) // 2
    return canvas_w, canvas_h, logo_w, logo_h, offset_x, offset_y


def probe_audio_duration(audio_path: Path) -> float:
    """Return exact duration in seconds of an audio file using ffprobe."""
    ffprobe = shutil.which("ffprobe")
    if not ffprobe:
        raise RuntimeError("ffprobe not found on PATH.")
    res = subprocess.run(
        [
            ffprobe,
            "-v",
            "error",
            "-show_entries",
            "format=duration",
            "-of",
            "csv=p=0",
            str(audio_path),
        ],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    if res.returncode != 0 or not res.stdout.strip():
        raise RuntimeError(f"ffprobe failed for {audio_path}: {res.stderr.strip()}")
    return float(res.stdout.strip())


def render_animation(
    input_path: Path,
    out_dir: Path,
    prefix: str | None,
    duration: float,
    speed: float,
    hold: float,
    fps: int,
    order: str,
    fade: float,
    seed: int,
    bg_arg: str,
    fg_arg: str | None,
    padding: int,
    target_width: int,
    gif_width: int,
    alpha_threshold: int,
    min_area: int,
    formats: list[str],
    audio_path: Path | None = None,
) -> dict[str, Path]:
    if duration <= 0:
        raise ValueError("--duration must be > 0")
    if speed <= 0:
        raise ValueError("--speed must be > 0")
    if hold < 0:
        raise ValueError("--hold must be >= 0")
    if fps <= 0:
        raise ValueError("--fps must be > 0")
    if fade < 0:
        raise ValueError("--fade must be >= 0")

    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        raise RuntimeError("ffmpeg not found on PATH.")

    img = Image.open(input_path).convert("RGBA")
    arr = np.array(img, dtype=np.uint8)
    src_h, src_w, _ = arr.shape
    src_rgb = arr[:, :, :3]
    src_alpha = arr[:, :, 3]

    if fg_arg:
        fg_color = np.array(parse_hex_color(fg_arg), dtype=np.uint8)
        src_rgb = np.empty_like(src_rgb)
        src_rgb[:, :, :] = fg_color

    bg_rgb = np.array(choose_background(src_rgb, src_alpha, bg_arg), dtype=np.float32)

    components = extract_components(src_alpha, alpha_threshold=alpha_threshold, min_area=min_area)
    ordered = order_components(components, order=order, width=src_w, height=src_h, seed=seed)
    n_comp = len(ordered)

    reveal_duration = duration / speed
    eff_fade = min(fade / speed, reveal_duration) if fade > 0 else 0.0
    if audio_path is not None:
        audio_duration = probe_audio_duration(audio_path)
        effective_hold = max(hold, max(0.0, audio_duration - reveal_duration))
    else:
        audio_duration = None
        effective_hold = hold
    total_duration = reveal_duration + effective_hold
    n_frames = max(2, int(round(total_duration * fps)))

    # Spread element start times evenly across [0, reveal_duration - eff_fade]
    span = max(0.0, reveal_duration - eff_fade)
    if n_comp == 1:
        start_times = np.array([0.0], dtype=np.float32)
    else:
        start_times = np.linspace(0.0, span, n_comp, dtype=np.float32)

    label_map = build_label_map(ordered, src_h, src_w)
    active_mask = label_map >= 0
    active_ys, active_xs = np.where(active_mask)
    active_ids = label_map[active_ys, active_xs]
    active_rgb = src_rgb[active_ys, active_xs].astype(np.float32)
    active_alpha = src_alpha[active_ys, active_xs].astype(np.float32) / 255.0

    canvas_w, canvas_h, logo_w, logo_h, ox, oy = compute_canvas_geometry(
        src_w, src_h, target_width=target_width, padding=padding
    )

    out_dir.mkdir(parents=True, exist_ok=True)
    stem = prefix or sanitize_stem(input_path.name)
    base_name = f"{stem}_{order}_{reveal_duration:.2f}s"

    # Pre-allocate reusable buffers
    frame_rgb_src = np.empty((src_h, src_w, 3), dtype=np.uint8)
    bg_u8 = bg_rgb.astype(np.uint8)
    canvas_arr = np.empty((canvas_h, canvas_w, 3), dtype=np.uint8)
    canvas_arr[:, :] = bg_u8

    results: dict[str, Path] = {}
    mp4_path = out_dir / f"{base_name}.mp4"
    gif_path = out_dir / f"{base_name}.gif"
    webm_path = out_dir / f"{base_name}_alpha.webm"

    need_opaque_stream = ("mp4" in formats) or ("gif" in formats)
    need_alpha_stream = "webm" in formats

    # Group counts for log summary
    group_counts: dict[str, int] = {}
    for c in ordered:
        group_counts[c.group] = group_counts.get(c.group, 0) + 1

    audio_note = f" | audio={audio_path.name} ({audio_duration:.2f}s)" if audio_path and audio_duration else ""
    print(
        f"[{input_path.name}] {src_w}x{src_h} -> {canvas_w}x{canvas_h} | "
        f"{n_comp} elements ({group_counts}) | reveal={reveal_duration:.2f}s + hold={effective_hold:.2f}s "
        f"@ {fps}fps ({n_frames} frames) | order={order} | fade={eff_fade:.3f}s | bg={tuple(int(x) for x in bg_u8)}{audio_note}"
    )

    if need_alpha_stream:
        frame_rgba_src = np.zeros((src_h, src_w, 4), dtype=np.uint8)
        canvas_rgba = np.zeros((canvas_h, canvas_w, 4), dtype=np.uint8)
        cmd_webm = [
            ffmpeg,
            "-y",
            "-f",
            "rawvideo",
            "-vcodec",
            "rawvideo",
            "-pix_fmt",
            "rgba",
            "-s",
            f"{canvas_w}x{canvas_h}",
            "-r",
            str(fps),
            "-i",
            "-",
        ]
        if audio_path is not None:
            cmd_webm += ["-i", str(audio_path), "-map", "0:v:0", "-map", "1:a:0"]
        cmd_webm += [
            "-c:v",
            "libvpx-vp9",
            "-pix_fmt",
            "yuva420p",
            "-auto-alt-ref",
            "0",
            "-crf",
            "24",
            "-b:v",
            "0",
            "-deadline",
            "good",
            "-cpu-used",
            "2",
        ]
        if audio_path is not None:
            cmd_webm += ["-c:a", "libopus", "-b:a", "160k"]
        cmd_webm.append(str(webm_path))

        proc_w = subprocess.Popen(cmd_webm, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        assert proc_w.stdin is not None
        try:
            for f in range(n_frames):
                t = f / fps
                if t >= reveal_duration:
                    comp_vis = np.ones(n_comp, dtype=np.float32)
                elif eff_fade > 0.0:
                    comp_vis = np.clip((t - start_times) / eff_fade, 0.0, 1.0)
                    comp_vis = comp_vis * comp_vis * (3.0 - 2.0 * comp_vis)
                else:
                    comp_vis = (t >= start_times).astype(np.float32)

                frame_rgba_src[:, :, :] = 0
                vis_alpha = active_alpha * comp_vis[active_ids]
                if np.any(vis_alpha > 0.0):
                    frame_rgba_src[active_ys, active_xs, :3] = np.clip(active_rgb + 0.5, 0, 255).astype(np.uint8)
                    frame_rgba_src[active_ys, active_xs, 3] = np.clip(vis_alpha * 255.0 + 0.5, 0, 255).astype(np.uint8)

                if logo_w != src_w or logo_h != src_h:
                    resized_a = Image.fromarray(frame_rgba_src, mode="RGBA").resize(
                        (logo_w, logo_h), resample=Image.Resampling.LANCZOS
                    )
                    canvas_rgba[:, :, :] = 0
                    canvas_rgba[oy : oy + logo_h, ox : ox + logo_w] = np.asarray(resized_a, dtype=np.uint8)
                else:
                    canvas_rgba[:, :, :] = 0
                    canvas_rgba[oy : oy + logo_h, ox : ox + logo_w] = frame_rgba_src

                proc_w.stdin.write(canvas_rgba.tobytes())
        finally:
            proc_w.stdin.close()

        stderr_w = proc_w.stderr.read().decode("utf-8", errors="replace") if proc_w.stderr else ""
        ret_w = proc_w.wait()
        if ret_w != 0:
            raise RuntimeError(f"ffmpeg WebM alpha encode failed (code {ret_w}):\n{stderr_w}")
        results["webm"] = webm_path

    # Stream raw RGB frames into a temporary MP4 first (needed for both MP4 and high-quality GIF palette)
    if need_opaque_stream:
      with tempfile.TemporaryDirectory() as tmpdir:
        tmp_mp4 = (Path(tmpdir) / "temp.mp4") if (audio_path is not None or "mp4" not in formats) else mp4_path
        cmd_mp4 = [
            ffmpeg,
            "-y",
            "-f",
            "rawvideo",
            "-vcodec",
            "rawvideo",
            "-pix_fmt",
            "rgb24",
            "-s",
            f"{canvas_w}x{canvas_h}",
            "-r",
            str(fps),
            "-i",
            "-",
            "-c:v",
            "libx264",
            "-preset",
            "medium",
            "-crf",
            "18",
            "-pix_fmt",
            "yuv420p",
            "-movflags",
            "+faststart",
            str(tmp_mp4),
        ]
        proc = subprocess.Popen(cmd_mp4, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
        assert proc.stdin is not None

        try:
            for f in range(n_frames):
                t = f / fps
                if t >= reveal_duration:
                    comp_vis = np.ones(n_comp, dtype=np.float32)
                elif eff_fade > 0.0:
                    comp_vis = np.clip((t - start_times) / eff_fade, 0.0, 1.0)
                    # Smoothstep ease-out feel
                    comp_vis = comp_vis * comp_vis * (3.0 - 2.0 * comp_vis)
                else:
                    comp_vis = (t >= start_times).astype(np.float32)

                frame_rgb_src[:, :] = bg_u8
                vis_alpha = active_alpha * comp_vis[active_ids]
                if np.any(vis_alpha > 0.0):
                    inv_a = 1.0 - vis_alpha
                    blended = active_rgb * vis_alpha[:, None] + bg_rgb[None, :] * inv_a[:, None]
                    frame_rgb_src[active_ys, active_xs] = np.clip(blended + 0.5, 0, 255).astype(np.uint8)

                if logo_w != src_w or logo_h != src_h:
                    resized = Image.fromarray(frame_rgb_src, mode="RGB").resize(
                        (logo_w, logo_h), resample=Image.Resampling.LANCZOS
                    )
                    canvas_arr[oy : oy + logo_h, ox : ox + logo_w] = np.asarray(resized, dtype=np.uint8)
                else:
                    canvas_arr[oy : oy + logo_h, ox : ox + logo_w] = frame_rgb_src

                proc.stdin.write(canvas_arr.tobytes())
        finally:
            proc.stdin.close()

        stderr = proc.stderr.read().decode("utf-8", errors="replace") if proc.stderr else ""
        ret = proc.wait()
        if ret != 0:
            raise RuntimeError(f"ffmpeg MP4 encode failed (code {ret}):\n{stderr}")

        if "mp4" in formats:
            if audio_path is not None:
                cmd_mux = [
                    ffmpeg,
                    "-y",
                    "-i",
                    str(tmp_mp4),
                    "-i",
                    str(audio_path),
                    "-map",
                    "0:v:0",
                    "-map",
                    "1:a:0",
                    "-c:v",
                    "copy",
                    "-c:a",
                    "aac",
                    "-b:a",
                    "192k",
                    "-movflags",
                    "+faststart",
                    str(mp4_path),
                ]
                res_mux = subprocess.run(cmd_mux, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
                if res_mux.returncode != 0:
                    err = res_mux.stderr.decode("utf-8", errors="replace")
                    raise RuntimeError(f"ffmpeg audio mux failed:\n{err}")
            results["mp4"] = mp4_path

        if "gif" in formats:
            gw = min(gif_width, canvas_w)
            vf = (
                f"fps={min(fps, 30)},scale={gw}:-1:flags=lanczos,"
                f"split[s0][s1];[s0]palettegen=stats_mode=diff[p];[s1][p]paletteuse=dither=bayer:bayer_scale=3"
            )
            cmd_gif = [
                ffmpeg,
                "-y",
                "-i",
                str(tmp_mp4),
                "-vf",
                vf,
                "-loop",
                "0",
                str(gif_path),
            ]
            res = subprocess.run(cmd_gif, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
            if res.returncode != 0:
                err = res.stderr.decode("utf-8", errors="replace")
                raise RuntimeError(f"ffmpeg GIF encode failed:\n{err}")
            results["gif"] = gif_path

    return results


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Generate staggered stroke-reveal MP4/GIF animations from transparent logo PNGs."
    )
    parser.add_argument("--input", required=True, type=Path, help="Input transparent PNG logo path.")
    parser.add_argument(
        "--out-dir",
        type=Path,
        default=Path(__file__).resolve().parent.parent / "builds" / "logo_animations",
        help="Output directory (default: builds/logo_animations).",
    )
    parser.add_argument("--prefix", type=str, default=None, help="Output filename prefix.")
    parser.add_argument("--duration", type=float, default=3.0, help="Base reveal duration in seconds (default: 3.0).")
    parser.add_argument("--speed", type=float, default=1.0, help="Speed multiplier (2.0 = twice as fast, 0.5 = half).")
    parser.add_argument("--hold", type=float, default=1.0, help="Hold completed logo in seconds (default: 1.0).")
    parser.add_argument("--fps", type=int, default=30, help="Frames per second (default: 30).")
    parser.add_argument(
        "--order",
        choices=["random", "ltr", "rtl", "ttb", "btt", "center-out", "edges-in", "slash-groups"],
        default="random",
        help="Element reveal order (default: random).",
    )
    parser.add_argument(
        "--fade",
        type=float,
        default=0.12,
        help="Per-element fade-in duration in seconds; 0 = instant snap (default: 0.12).",
    )
    parser.add_argument("--seed", type=int, default=42, help="Seed for random order (default: 42).")
    parser.add_argument("--bg", type=str, default="auto", help="Background hex (#RRGGBB) or 'auto' (default: auto).")
    parser.add_argument("--fg", type=str, default=None, help="Optional foreground tint hex (#RRGGBB).")
    parser.add_argument("--padding", type=int, default=48, help="Outer padding in px (default: 48).")
    parser.add_argument("--width", type=int, default=1600, help="Output video width in px (default: 1600).")
    parser.add_argument("--gif-width", type=int, default=960, help="Max GIF width in px (default: 960).")
    parser.add_argument("--alpha-threshold", type=int, default=20, help="Alpha threshold for element mask (default: 20).")
    parser.add_argument("--min-area", type=int, default=10, help="Min px area to be its own element (default: 10).")
    parser.add_argument("--formats", type=str, default="mp4,gif", help="Comma-separated: mp4,gif,webm (default: mp4,gif).")
    parser.add_argument("--audio", type=Path, default=None, help="Optional audio file (MP4/WebM; extends hold to full audio length).")
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    if not args.input.is_file():
        print(f"Error: file not found: {args.input}", file=sys.stderr)
        return 1
    if args.audio is not None and not args.audio.is_file():
        print(f"Error: audio file not found: {args.audio}", file=sys.stderr)
        return 1
    formats = [f.strip().lower() for f in args.formats.split(",") if f.strip()]
    for fmt in formats:
        if fmt not in ("mp4", "gif", "webm"):
            print(f"Error: unsupported format {fmt!r} (use mp4,gif,webm)", file=sys.stderr)
            return 1

    outputs = render_animation(
        input_path=args.input,
        out_dir=args.out_dir,
        prefix=args.prefix,
        duration=args.duration,
        speed=args.speed,
        hold=args.hold,
        fps=args.fps,
        order=args.order,
        fade=args.fade,
        seed=args.seed,
        bg_arg=args.bg,
        fg_arg=args.fg,
        padding=args.padding,
        target_width=args.width,
        gif_width=args.gif_width,
        alpha_threshold=args.alpha_threshold,
        min_area=args.min_area,
        formats=formats,
        audio_path=args.audio,
    )
    for fmt, path in outputs.items():
        size_kb = os.path.getsize(path) / 1024.0
        print(f"  -> {fmt.upper()}: {path} ({size_kb:.1f} KB)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
