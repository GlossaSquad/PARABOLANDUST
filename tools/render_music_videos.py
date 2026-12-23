#!/usr/bin/env python3
"""Render ParabolanDust DVD-logo screensaver MP4 videos for all unique music tracks.

Replicates the TerminalUI.gd DVD screensaver bounce using parabolan-dust/assets/logos/logoingame.png
and the exact DVD_COLORS palette + logo_mask_tint.gdshader alpha curve on a black terminal screen.

Usage:
    python.exe tools/render_music_videos.py --aspect 16:9 --out gamemusic/videos
    python.exe tools/render_music_videos.py --aspect 9:16 --out gamemusic/videos_vertical
    python.exe tools/render_music_videos.py --aspect both
"""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import os
import shutil
import subprocess
import sys
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable

import numpy as np
from PIL import Image


REPO_ROOT = Path(__file__).resolve().parent.parent
LOGO_PATH = REPO_ROOT / "parabolan-dust" / "assets" / "logos" / "logoingame.png"

# Exact DVD_COLORS palette from parabolan-dust/scripts/ui/TerminalUI.gd
DVD_COLORS: list[tuple[int, int, int]] = [
    (255, 255, 255),  # White
    (77, 255, 115),   # Terminal green
    (64, 230, 255),   # CRT cyan
    (255, 217, 64),   # Warm amber
    (255, 89, 184),   # Neon pink
    (184, 122, 255),  # Violet
    (255, 128, 56),   # Orange
]

ASPECT_PRESETS: dict[str, dict[str, object]] = {
    "16:9": {
        "width": 1920,
        "height": 1080,
        "logo_width": 720,
        "vx": 285.0,
        "vy": 216.0,
        "default_out": "gamemusic/videos",
    },
    "9:16": {
        "width": 1080,
        "height": 1920,
        "logo_width": 680,
        "vx": 230.0,
        "vy": 290.0,
        "default_out": "gamemusic/videos_vertical",
    },
}


@dataclass(frozen=True)
class TrackEntry:
    slug: str
    audio_relpath: str
    title: str


# 37 unique non-SFX compositions (30 normalized OST tracks + 7 extra tracks in gamemusic/)
TRACKS: list[TrackEntry] = [
    TrackEntry("avery", "parabolan-dust/assets/audio/music/avery.ogg", "Avery"),
    TrackEntry("badhabit", "parabolan-dust/assets/audio/music/badhabit.ogg", "Bad Habit"),
    TrackEntry("beforeintro", "gamemusic/beforeintro/beforeintro.ogg", "Before Intro"),
    TrackEntry("completewaste", "parabolan-dust/assets/audio/music/completewaste.ogg", "Complete Waste"),
    TrackEntry("deception", "parabolan-dust/assets/audio/music/deception.ogg", "Deception"),
    TrackEntry("dercdes", "parabolan-dust/assets/audio/music/dercdes.ogg", "Dercdes"),
    TrackEntry("does_doors_dream_of_no_kicks", "parabolan-dust/assets/audio/music/does doors dream of no kicks.ogg", "Does Doors Dream of No Kicks"),
    TrackEntry("duo_of_literacy", "parabolan-dust/assets/audio/music/duo of literacy.ogg", "Duo of Literacy"),
    TrackEntry("duo_of_loneliness", "parabolan-dust/assets/audio/music/duo of loneliness.ogg", "Duo of Loneliness"),
    TrackEntry("duo_of_one", "gamemusic/OGGS/characters/duo of one.ogg", "Duo of One"),
    TrackEntry("FirstEncounter", "parabolan-dust/assets/audio/music/FirstEncounter.ogg", "First Encounter"),
    TrackEntry("gublslsl", "gamemusic/OGGS/amb_rooms/gublslsl.ogg", "Gublslsl"),
    TrackEntry("intro", "parabolan-dust/assets/audio/music/intro.ogg", "Intro"),
    TrackEntry("mainmenu", "parabolan-dust/assets/audio/music/mainmenu.ogg", "Main Menu"),
    TrackEntry("mainmenuplain", "parabolan-dust/assets/audio/music/mainmenuplain.ogg", "Main Menu (Plain)"),
    TrackEntry("mine", "gamemusic/mp3/mine.flac", "Mine"),
    TrackEntry("nyaaaanveryooour", "parabolan-dust/assets/audio/music/nyaaaanveryooour.ogg", "Nyaaaanveryooour"),
    TrackEntry("nyanbert", "parabolan-dust/assets/audio/music/nyanbert.ogg", "Nyanbert"),
    TrackEntry("plsssgetfrompccc", "parabolan-dust/assets/audio/music/plsssgetfrompccc.ogg", "Plsss Get From PC"),
    TrackEntry("Project_19", "parabolan-dust/assets/audio/music/Project_19.ogg", "Project 19"),
    TrackEntry("Project_5", "parabolan-dust/assets/audio/music/Project_5.ogg", "Project 5"),
    TrackEntry("Project_8", "gamemusic/OGGS/menu/Project_8.ogg", "Project 8"),
    TrackEntry("Project_9", "parabolan-dust/assets/audio/music/Project_9.ogg", "Project 9"),
    TrackEntry("purrrrrweyour", "parabolan-dust/assets/audio/music/purrrrrweyour.ogg", "Purrrrrweyour"),
    TrackEntry("rare_intro", "parabolan-dust/assets/audio/music/rare intro.ogg", "Rare Intro"),
    TrackEntry("rebel", "parabolan-dust/assets/audio/music/rebel.ogg", "Rebel"),
    TrackEntry("shoegaze_example", "parabolan-dust/assets/audio/music/shoegaze example.ogg", "Shoegaze Example"),
    TrackEntry("shopisclosed", "gamemusic/OGGS/characters/shopisclosednostockisawailableandeitherwayyouarenotgettinganydiscoundsfurther.ogg", "Shop Is Closed"),
    TrackEntry("sorry", "parabolan-dust/assets/audio/music/sorry.ogg", "Sorry"),
    TrackEntry("sun", "gamemusic/OGGS/mp3/sun.mp3", "Sun"),
    TrackEntry("testautoeq", "parabolan-dust/assets/audio/music/testautoeq.ogg", "Test Auto EQ"),
    TrackEntry("thefurtehdskls", "parabolan-dust/assets/audio/music/thefurtehdskls.ogg", "Thefurtehdskls"),
    TrackEntry("uponyour_unglyheir", "parabolan-dust/assets/audio/music/uponyour unglyheir.ogg", "Upon Your Ungly Heir"),
    TrackEntry("uppeal", "parabolan-dust/assets/audio/music/uppeal.ogg", "Uppeal"),
    TrackEntry("waldkfr2", "parabolan-dust/assets/audio/music/waldkfr2.ogg", "Waldkfr2"),
    TrackEntry("walktrhouht", "parabolan-dust/assets/audio/music/walktrhouht.ogg", "Walktrhouht"),
    TrackEntry("WHAT_ARE_YOUWAINTINFOOOOR", "parabolan-dust/assets/audio/music/WHAT ARE YOUWAINTINFOOOOR.ogg", "WHAT ARE YOU WAITING FOR"),
]


def resolve_tool(name: str) -> str:
    """Resolve ffmpeg/ffprobe binary across Windows/WSL or native Linux."""
    candidates = [f"{name}.exe", name] if os.name == "nt" else [name, f"{name}.exe"]
    for cand in candidates:
        found = shutil.which(cand)
        if found:
            return found
    return candidates[0]


FFMPEG_BIN = resolve_tool("ffmpeg")
FFPROBE_BIN = resolve_tool("ffprobe")


def probe_duration(audio_path: Path) -> float:
    """Return duration in seconds using ffprobe."""
    cmd = [
        FFPROBE_BIN,
        "-v", "quiet",
        "-print_format", "json",
        "-show_format",
        str(audio_path),
    ]
    res = subprocess.run(cmd, stdin=subprocess.DEVNULL, capture_output=True, text=True, check=True)
    data = json.loads(res.stdout)
    return float(data["format"]["duration"])


def build_tinted_sprites(logo_path: Path, target_width: int) -> list[tuple[np.ndarray, np.ndarray, np.ndarray]]:
    """Load logoingame.png and precompute 7 tinted YUV420p sprites matching logo_mask_tint.gdshader."""
    im = Image.open(logo_path).convert("RGBA")
    aspect = im.height / im.width
    # Keep even dimensions so 4:2:0 chroma planes align cleanly.
    even_width = target_width & ~1
    even_height = max(2, int(round(even_width * aspect)) & ~1)
    im = im.resize((even_width, even_height), Image.Resampling.LANCZOS)
    alpha = np.asarray(im, dtype=np.float32)[:, :, 3] / 255.0
    # Matches logo_mask_tint.gdshader: float mask = clamp(tex.a * 1.85, 0.0, 1.0);
    mask = np.clip(alpha * 1.85, 0.0, 1.0)

    sprites: list[tuple[np.ndarray, np.ndarray, np.ndarray]] = []
    for rgb in DVD_COLORS:
        r = mask * rgb[0]
        g = mask * rgb[1]
        b = mask * rgb[2]
        # BT.601 studio-range (TV) YUV420p so Y=16,U=128,V=128 renders pure #000000 black
        y_plane = np.clip(np.round(16.0 + (65.738 * r + 129.057 * g + 25.064 * b) / 256.0), 16, 235).astype(np.uint8)
        r2 = r.reshape(even_height // 2, 2, even_width // 2, 2).mean(axis=(1, 3))
        g2 = g.reshape(even_height // 2, 2, even_width // 2, 2).mean(axis=(1, 3))
        b2 = b.reshape(even_height // 2, 2, even_width // 2, 2).mean(axis=(1, 3))
        u_plane = np.clip(np.round(128.0 + (-37.945 * r2 - 74.494 * g2 + 112.439 * b2) / 256.0), 16, 240).astype(np.uint8)
        v_plane = np.clip(np.round(128.0 + (112.439 * r2 - 94.154 * g2 - 18.285 * b2) / 256.0), 16, 240).astype(np.uint8)
        sprites.append((y_plane, u_plane, v_plane))
    return sprites


def render_track(
    track: TrackEntry,
    out_dir: Path,
    width: int,
    height: int,
    fps: int,
    vx_init: float,
    vy_init: float,
    sprites: list[tuple[np.ndarray, np.ndarray, np.ndarray]],
    force: bool,
) -> tuple[str, float, int]:
    """Render one track MP4 with DVD-bouncing logo."""
    audio_path = REPO_ROOT / track.audio_relpath
    if not audio_path.is_file():
        raise FileNotFoundError(f"Missing audio file: {audio_path}")

    out_path = out_dir / f"{track.slug}.mp4"
    if out_path.exists() and not force and out_path.stat().st_size > 10_000:
        return (track.slug, 0.0, out_path.stat().st_size)

    duration = probe_duration(audio_path)
    total_frames = max(1, int(np.ceil(duration * fps)) + 1)

    lh, lw = sprites[0][0].shape
    x = (width - lw) * 0.5
    y = (height - lh) * 0.5
    vx = vx_init
    vy = vy_init
    dt = 1.0 / fps
    color_idx = 0

    y_size = width * height
    uv_size = (width // 2) * (height // 2)
    buf = np.empty(y_size + 2 * uv_size, dtype=np.uint8)
    y_buf = buf[:y_size].reshape((height, width))
    u_buf = buf[y_size:y_size + uv_size].reshape((height // 2, width // 2))
    v_buf = buf[y_size + uv_size:].reshape((height // 2, width // 2))
    y_buf.fill(16)
    u_buf.fill(128)
    v_buf.fill(128)

    prev_ix = int(round(x)) & ~1
    prev_iy = int(round(y)) & ~1

    tmp_path = out_dir / f".{track.slug}.tmp.mp4"
    cmd = [
        FFMPEG_BIN,
        "-y",
        "-loglevel", "error",
        "-f", "rawvideo",
        "-pix_fmt", "yuv420p",
        "-s", f"{width}x{height}",
        "-r", str(fps),
        "-i", "-",
        "-i", str(audio_path),
        "-c:v", "libx264",
        "-preset", "superfast",
        "-crf", "18",
        "-pix_fmt", "yuv420p",
        "-c:a", "aac",
        "-b:a", "256k",
        "-ar", "48000",
        "-movflags", "+faststart",
        "-shortest",
        str(tmp_path),
    ]

    t0 = time.monotonic()
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    assert proc.stdin is not None
    raw_view = memoryview(buf)
    try:
        for frame_idx in range(total_frames):
            y_buf[prev_iy:prev_iy + lh, prev_ix:prev_ix + lw] = 16
            u_buf[prev_iy // 2:(prev_iy + lh) // 2, prev_ix // 2:(prev_ix + lw) // 2] = 128
            v_buf[prev_iy // 2:(prev_iy + lh) // 2, prev_ix // 2:(prev_ix + lw) // 2] = 128
            if frame_idx > 0:
                x += vx * dt
                y += vy * dt
                bounced = False
                if x <= 0.0:
                    x = 0.0
                    vx = abs(vx)
                    bounced = True
                elif x + lw >= width:
                    x = max(width - lw, 0.0)
                    vx = -abs(vx)
                    bounced = True
                if y <= 0.0:
                    y = 0.0
                    vy = abs(vy)
                    bounced = True
                elif y + lh >= height:
                    y = max(height - lh, 0.0)
                    vy = -abs(vy)
                    bounced = True
                if bounced:
                    color_idx = (color_idx + 1) % len(sprites)

            ix = min(int(round(x)) & ~1, width - lw)
            iy = min(int(round(y)) & ~1, height - lh)
            ys, us, vs = sprites[color_idx]
            y_buf[iy:iy + lh, ix:ix + lw] = ys
            u_buf[iy // 2:(iy + lh) // 2, ix // 2:(ix + lw) // 2] = us
            v_buf[iy // 2:(iy + lh) // 2, ix // 2:(ix + lw) // 2] = vs
            prev_ix, prev_iy = ix, iy
            proc.stdin.write(raw_view)
        proc.stdin.close()
    except BrokenPipeError:
        pass

    stderr = proc.stderr.read().decode("utf-8", errors="replace") if proc.stderr else ""
    ret = proc.wait()
    if ret != 0:
        if tmp_path.exists():
            tmp_path.unlink()
        raise RuntimeError(f"ffmpeg failed for {track.slug} (exit {ret}): {stderr}")

    tmp_path.replace(out_path)
    return (track.slug, time.monotonic() - t0, out_path.stat().st_size)


def run_aspect(
    aspect: str,
    out_dir: Path | None,
    fps: int,
    workers: int,
    force: bool,
    only: set[str] | None,
) -> None:
    preset = ASPECT_PRESETS[aspect]
    width = int(preset["width"])
    height = int(preset["height"])
    logo_width = int(preset["logo_width"])
    vx = float(preset["vx"])
    vy = float(preset["vy"])
    target_dir = out_dir if out_dir is not None else (REPO_ROOT / str(preset["default_out"]))
    target_dir.mkdir(parents=True, exist_ok=True)

    sprites = build_tinted_sprites(LOGO_PATH, logo_width)
    selected = [t for t in TRACKS if not only or t.slug in only]

    print(f"Rendering {len(selected)} tracks ({aspect} {width}x{height} @ {fps}fps) -> {target_dir}")
    t_start = time.monotonic()
    with concurrent.futures.ThreadPoolExecutor(max_workers=workers) as pool:
        futures = {
            pool.submit(render_track, track, target_dir, width, height, fps, vx, vy, sprites, force): track
            for track in selected
        }
        for idx, fut in enumerate(concurrent.futures.as_completed(futures), start=1):
            slug, elapsed, size_bytes = fut.result()
            status = "skipped" if elapsed == 0.0 else f"{elapsed:.1f}s"
            print(f"[{idx}/{len(selected)}] {slug}.mp4 ({size_bytes / 1024:.0f} KB, {status})", flush=True)

    print(f"Done ({aspect}) in {time.monotonic() - t_start:.1f}s")


def parse_args(argv: Iterable[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Render ParabolanDust DVD-logo music videos.")
    parser.add_argument("--aspect", choices=["16:9", "9:16", "both"], default="16:9", help="Video aspect ratio preset.")
    parser.add_argument("--out", type=Path, default=None, help="Output directory (overrides preset default when single aspect).")
    parser.add_argument("--fps", type=int, default=30, help="Frames per second (default: 30).")
    parser.add_argument("--workers", type=int, default=3, help="Parallel ffmpeg workers (default: 3).")
    parser.add_argument("--force", action="store_true", help="Re-render existing MP4 files.")
    parser.add_argument("--only", nargs="*", help="Optional list of track slugs to render.")
    return parser.parse_args(list(argv) if argv is not None else None)


def main(argv: Iterable[str] | None = None) -> int:
    args = parse_args(argv)
    only_set = set(args.only) if args.only else None
    aspects = ["16:9", "9:16"] if args.aspect == "both" else [args.aspect]
    for aspect in aspects:
        out_dir = args.out if (args.out is not None and len(aspects) == 1) else None
        run_aspect(aspect, out_dir, args.fps, args.workers, args.force, only_set)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
