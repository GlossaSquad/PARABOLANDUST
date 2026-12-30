#!/usr/bin/env python3
"""Render a 27.5s 9:16 (1080x1920 @ 60fps) YouTube Short for the Parabolan Dust BSOD Boss.

Matches the reference Short style (videos/ref/fPWzMY-MndPbi_iuRodRQQ.mp4):
  - Crisp nearest-neighbor pixel scaling (never blurs pixel art)
  - Black safe-zone top caption header with 2-color bold monospace punchlines
  - 3-way stacked horizontal split-screen (Minesweeper / Paint / Solitaire)
  - Beat-synced spring punch-ins, impact shake, RGB chromatic glitch split, red 1-HP vignette
  - ADHD mid-fight chill vibe-shift (MS Paint flower drawing timelapse over purrrrrweyour.ogg)
  - Layered game OST + real game SFX + synthesized Windows XP chimes normalized to -14 LUFS
  - Reference-identical blurred-backdrop typing Outro Card

Usage:
    python tools/render_bsod_short.py
"""

from __future__ import annotations

import math
import subprocess
import tempfile
import time
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont


REPO_ROOT = Path(__file__).resolve().parent.parent
RAW_VIDEO = REPO_ROOT / "videos" / "2026-12-24 22-19-38.mp4"
OUT_VIDEO = REPO_ROOT / "videos" / "bsod_boss_short.mp4"
FONT_PATH = REPO_ROOT / "parabolan-dust" / "assets" / "fonts" / "consolab.ttf"
LOGO_SQUARE = REPO_ROOT / "parabolan-dust" / "assets" / "logos" / "logo.png"
LOGO_WIDE = REPO_ROOT / "parabolan-dust" / "assets" / "logos" / "logoingame.png"
MUSIC_DIR = REPO_ROOT / "parabolan-dust" / "assets" / "audio" / "music"
SFX_DIR = REPO_ROOT / "parabolan-dust" / "assets" / "audio" / "sfx"

W, H = 1080, 1920
FPS = 60
SR = 48000
TOTAL_DUR = 27.5
TOTAL_FRAMES = int(round(TOTAL_DUR * FPS))

# Colors (matching ref palette)
COL_WHITE = (245, 250, 245)
COL_YELLOW = (255, 214, 68)
COL_CYAN = (72, 238, 242)
COL_RED = (255, 78, 84)
COL_GREEN = (98, 224, 128)
COL_PINK = (255, 118, 194)
COL_DIM = (180, 195, 185)


@dataclass(frozen=True)
class CaptionLine:
    text: str
    color: tuple[int, int, int]
    size: int = 86


@dataclass(frozen=True)
class Shot:
    t0: float
    t1: float
    kind: str  # "clip", "stack3", "outro"
    src_start: float = 0.0
    speed: float = 1.0
    crop: tuple[float, float, float, float] = (0.22, 0.0, 0.78, 1.0)  # nx0, ny0, nx1, ny1
    captions: tuple[CaptionLine, ...] = ()
    punch: float = 0.08
    shake_at: tuple[float, ...] = ()  # local seconds inside shot
    glitch_at: tuple[float, ...] = ()
    flash_at: tuple[tuple[float, tuple[int, int, int]], ...] = ()
    red_vignette: float = 0.0
    # For stack3: list of (src_t, crop, label, color, appear_local_t)
    stack_rows: tuple[tuple[float, tuple[float, float, float, float], str, tuple[int, int, int], float], ...] = ()


SHOTS: list[Shot] = [
    # 0.00 - 1.25: Instant Hook (NO fade-up) — BSOD CRT Robot face
    Shot(
        t0=0.00, t1=1.25, kind="clip",
        src_start=14.05, speed=1.0,
        crop=(0.24, 0.00, 0.76, 0.56),
        captions=(
            CaptionLine("THIS BOSS", COL_WHITE, 88),
            CaptionLine("IS WINDOWS 95.", COL_CYAN, 92),
        ),
        punch=0.14,
        shake_at=(0.02,),
        glitch_at=(0.02, 0.65),
        flash_at=((0.0, (90, 180, 255)),),
    ),
    # 1.25 - 2.50: 3D Finger poking Win95 desktop on tablet
    Shot(
        t0=1.25, t1=2.50, kind="clip",
        src_start=15.30, speed=1.0,
        crop=(0.14, 0.14, 0.86, 1.00),
        captions=(
            CaptionLine("TO BEAT IT,", COL_WHITE, 84),
            CaptionLine("PLAY WINDOWS.", COL_YELLOW, 90),
        ),
        punch=0.08,
    ),
    # 2.50 - 4.40: Ref-style 3-WAY STACKED SPLIT SCREEN (Minesweep / Paint / Solitaire)
    Shot(
        t0=2.50, t1=4.40, kind="stack3",
        captions=(
            CaptionLine("CLEAR ALL 3", COL_WHITE, 82),
            CaptionLine("TO REBOOT IT", COL_GREEN, 84),
        ),
        punch=0.06,
        stack_rows=(
            (25.5, (0.20, 0.42, 0.80, 0.94), "1. MINESWEEPER", COL_YELLOW, 0.00),
            (138.0, (0.20, 0.42, 0.80, 0.94), "2. MS PAINT", COL_PINK, 0.52),
            (164.8, (0.20, 0.42, 0.80, 0.94), "3. SOLITAIRE", COL_CYAN, 1.04),
        ),
        shake_at=(0.02, 0.54, 1.06),
        glitch_at=(0.52, 1.04),
    ),
    # 4.40 - 5.45: XP Error Popup #1 slamming onto tablet
    Shot(
        t0=4.40, t1=5.45, kind="clip",
        src_start=57.60, speed=1.0,
        crop=(0.17, 0.34, 0.83, 0.98),
        captions=(
            CaptionLine("WINDOWS SPAMS", COL_WHITE, 82),
            CaptionLine("ERROR POPUPS", COL_RED, 88),
        ),
        punch=0.11,
        shake_at=(0.08,),
        glitch_at=(0.08,),
        flash_at=((0.06, (255, 70, 70)),),
    ),
    # 5.45 - 6.35: XP Error Popup #2 + boss yanks your 3D finger!
    Shot(
        t0=5.45, t1=6.35, kind="clip",
        src_start=81.65, speed=1.0,
        crop=(0.16, 0.30, 0.84, 0.98),
        captions=(
            CaptionLine("AND YANKS", COL_WHITE, 84),
            CaptionLine("YOUR FINGER.", COL_YELLOW, 90),
        ),
        punch=0.10,
        shake_at=(0.05,),
        glitch_at=(0.05,),
    ),
    # 6.35 - 8.15: Minesweeper cleared -> Parry Barrage + hit flash
    Shot(
        t0=6.35, t1=8.15, kind="clip",
        src_start=117.75, speed=1.0,
        crop=(0.16, 0.00, 0.84, 0.98),
        captions=(
            CaptionLine("CLEAR AN APP...", COL_WHITE, 78),
            CaptionLine("PARRY THE CRASH", COL_CYAN, 82),
        ),
        punch=0.09,
        shake_at=(1.45,),
        glitch_at=(1.45,),
        flash_at=((1.45, (255, 80, 120)),),
    ),
    # 8.15 - 9.45: Boss flashes white -> upgrades to WINDOWS 98!
    Shot(
        t0=8.15, t1=9.45, kind="clip",
        src_start=120.45, speed=1.0,
        crop=(0.18, 0.00, 0.82, 0.96),
        captions=(
            CaptionLine("PHASE 2:", COL_WHITE, 82),
            CaptionLine("WINDOWS 98", COL_YELLOW, 94),
        ),
        punch=0.12,
        shake_at=(0.25,),
        glitch_at=(0.25,),
        flash_at=((0.25, (140, 220, 255)),),
    ),
    # 9.45 - 10.65: ADHD VIBE SHIFT! Deadpan stare from BSOD CRT robot
    Shot(
        t0=9.45, t1=10.65, kind="clip",
        src_start=132.20, speed=0.8,
        crop=(0.24, 0.00, 0.74, 0.52),
        captions=(
            CaptionLine("MID-BOSS FIGHT...", COL_WHITE, 78),
            CaptionLine("IT MAKES YOU", COL_YELLOW, 86),
        ),
        punch=0.06,
    ),
    # 10.65 - 14.85: PEAK ADHD — 2.4x Timelapse drawing a flower in MS Paint!
    Shot(
        t0=10.65, t1=14.85, kind="clip",
        src_start=134.20, speed=2.45,
        crop=(0.17, 0.34, 0.83, 0.98),
        captions=(
            CaptionLine("DRAW A FLOWER", COL_PINK, 88),
            CaptionLine("IN MS PAINT.", COL_WHITE, 86),
        ),
        punch=0.07,
        glitch_at=(2.10,),
    ),
    # 14.85 - 16.25: Clicking RATE FLOWER! -> PASS!
    Shot(
        t0=14.85, t1=16.25, kind="clip",
        src_start=144.40, speed=1.0,
        crop=(0.16, 0.24, 0.84, 0.98),
        captions=(
            CaptionLine("FLOWER AI:", COL_WHITE, 82),
            CaptionLine("\"PASS.\"", COL_GREEN, 98),
        ),
        punch=0.12,
        shake_at=(0.55,),
        flash_at=((0.55, (100, 255, 140)),),
    ),
    # 16.25 - 18.45: TWO-HANDED TABLET PARRY (at 147.3!) — energy slams back!
    Shot(
        t0=16.25, t1=18.45, kind="clip",
        src_start=146.55, speed=0.88,
        crop=(0.14, 0.04, 0.86, 0.98),
        captions=(
            CaptionLine("PARRY WITH", COL_CYAN, 88),
            CaptionLine("THE TABLET.", COL_YELLOW, 92),
        ),
        punch=0.14,
        shake_at=(0.82,),
        glitch_at=(0.82,),
        flash_at=((0.82, (80, 240, 255)),),
    ),
    # 18.45 - 19.75: Upgrades to WINDOWS XP!
    Shot(
        t0=18.45, t1=19.75, kind="clip",
        src_start=148.80, speed=1.0,
        crop=(0.16, 0.00, 0.84, 0.96),
        captions=(
            CaptionLine("FINAL PHASE:", COL_WHITE, 80),
            CaptionLine("WINDOWS XP", COL_GREEN, 94),
        ),
        punch=0.11,
        shake_at=(0.20,),
        glitch_at=(0.20,),
        flash_at=((0.20, (120, 255, 160)),),
    ),
    # 19.75 - 21.55: Mini Klondike Solitaire -> BOUNCING CARD WATERFALL (at 166.6!)
    Shot(
        t0=19.75, t1=21.55, kind="clip",
        src_start=165.45, speed=1.0,
        crop=(0.17, 0.34, 0.83, 0.98),
        captions=(
            CaptionLine("SOLITAIRE WIN", COL_WHITE, 82),
            CaptionLine("CARD WATERFALL", COL_YELLOW, 84),
        ),
        punch=0.09,
        shake_at=(1.10,),
        flash_at=((1.10, (255, 240, 120)),),
    ),
    # 21.55 - 23.55: BLOOD-RED 1 HP PANIC -> CLUTCH TABLET PARRY AT 171.0!!
    Shot(
        t0=21.55, t1=23.55, kind="clip",
        src_start=169.55, speed=0.95,
        crop=(0.14, 0.00, 0.86, 0.98),
        captions=(
            CaptionLine("1 HP LEFT...", COL_RED, 88),
            CaptionLine("CLUTCH PARRY!", COL_CYAN, 90),
        ),
        punch=0.14,
        shake_at=(0.08, 1.50),
        glitch_at=(0.08, 1.50),
        flash_at=((0.05, (255, 45, 55)), (1.50, (80, 255, 255))),
        red_vignette=0.65,
    ),
    # 23.55 - 24.75: BSOD VANISHES — WINDOWS 95 UNINSTALLED!
    Shot(
        t0=23.55, t1=24.75, kind="clip",
        src_start=172.00, speed=1.0,
        crop=(0.16, 0.06, 0.84, 0.98),
        captions=(
            CaptionLine("WINDOWS 95", COL_GREEN, 90),
            CaptionLine("UNINSTALLED.", COL_WHITE, 90),
        ),
        punch=0.12,
        shake_at=(0.25,),
        flash_at=((0.25, (140, 255, 180)),),
    ),
    # 24.75 - 27.50: Reference-identical Outro Card
    Shot(
        t0=24.75, t1=27.50, kind="outro",
        src_start=172.80,
    ),
]


# --- Procedural Windows SFX (matches WinSfxSynth.gd) -------------------------

def synth_tone(buf: np.ndarray, start_t: float, dur: float, f0: float, f1: float, amp: float, wave: str = "sine", decay: float = 5.0) -> None:
    i0 = max(0, int(round(start_t * SR)))
    cnt = int(round(dur * SR))
    i1 = min(len(buf), i0 + cnt)
    if i1 <= i0:
        return
    t = np.arange(i1 - i0, dtype=np.float64) / SR
    u = t / max(dur, 1e-4)
    freq = f0 + (f1 - f0) * u
    phase = np.cumsum(2.0 * np.pi * freq / SR)
    if wave == "square":
        raw = np.where(np.sin(phase) >= 0.0, 1.0, -1.0)
    elif wave == "saw":
        raw = (np.mod(phase / (2.0 * np.pi), 1.0) * 2.0) - 1.0
    elif wave == "tri":
        cyc = np.mod(phase / (2.0 * np.pi), 1.0)
        raw = 4.0 * np.abs(cyc - 0.5) - 1.0
    else:
        raw = np.sin(phase)
    env = np.minimum(1.0, t / 0.004) * np.exp(-decay * u) * (1.0 - np.maximum(0.0, (u - 0.9) / 0.1))
    buf[i0:i1] += (raw * amp * env).astype(np.float32)


def make_win_sfx(kind: str) -> np.ndarray:
    if kind == "xp_crit":
        b = np.zeros(int(0.38 * SR), dtype=np.float32)
        synth_tone(b, 0.0, 0.16, 220.0, 185.0, 0.30, "square", 3.2)
        synth_tone(b, 0.0, 0.18, 207.65, 174.61, 0.24, "saw", 3.5)
        synth_tone(b, 0.08, 0.28, 146.83, 110.0, 0.36, "saw", 4.0)
        return b
    if kind == "xp_error":
        b = np.zeros(int(0.24 * SR), dtype=np.float32)
        synth_tone(b, 0.0, 0.14, 330.0, 310.0, 0.36, "tri", 5.5)
        synth_tone(b, 0.0, 0.16, 247.0, 233.0, 0.30, "sine", 5.0)
        synth_tone(b, 0.06, 0.16, 196.0, 185.0, 0.26, "tri", 6.0)
        return b
    if kind == "xp_ding":
        b = np.zeros(int(0.26 * SR), dtype=np.float32)
        synth_tone(b, 0.0, 0.25, 1046.5, 1046.5, 0.42, "sine", 7.0)
        synth_tone(b, 0.0, 0.18, 2093.0, 2093.0, 0.18, "sine", 9.0)
        return b
    if kind == "xp_startup":
        b = np.zeros(int(0.72 * SR), dtype=np.float32)
        for idx, f in enumerate([261.63, 329.63, 392.0, 523.25, 659.25]):
            synth_tone(b, idx * 0.085, 0.38, f, f, 0.24, "sine", 3.0)
        return b
    if kind == "xp_tada":
        b = np.zeros(int(0.78 * SR), dtype=np.float32)
        for f, st, dr in [(523.25, 0.0, 0.14), (659.25, 0.11, 0.14), (783.99, 0.22, 0.15), (1046.5, 0.34, 0.40)]:
            synth_tone(b, st, dr, f, f, 0.24, "saw", 3.2)
            synth_tone(b, st, dr, f * 0.5, f * 0.5, 0.18, "tri", 3.0)
        return b
    if kind == "bonk":
        b = np.zeros(int(0.28 * SR), dtype=np.float32)
        synth_tone(b, 0.0, 0.22, 420.0, 145.0, 0.65, "sine", 8.5)
        synth_tone(b, 0.0, 0.14, 780.0, 290.0, 0.35, "tri", 11.0)
        return b
    # ram_tick
    b = np.zeros(int(0.06 * SR), dtype=np.float32)
    synth_tone(b, 0.0, 0.05, 1320.0, 1480.0, 0.24, "square", 11.0)
    return b


def decode_audio_stereo(path: Path, start: float = 0.0, dur: float | None = None) -> np.ndarray:
    cmd = ["ffmpeg", "-v", "error"]
    if start > 0:
        cmd += ["-ss", f"{start:.3f}"]
    cmd += ["-i", str(path)]
    if dur is not None:
        cmd += ["-t", f"{dur:.3f}"]
    cmd += ["-ac", "2", "-ar", str(SR), "-f", "f32le", "pipe:1"]
    raw = subprocess.check_output(cmd)
    arr = np.frombuffer(raw, dtype=np.float32)
    if arr.size % 2 != 0:
        arr = arr[:-1]
    return arr.reshape(-1, 2).copy()


def mix_clip(dst: np.ndarray, clip: np.ndarray, at_sec: float, gain: float = 1.0, fade_in: float = 0.0, fade_out: float = 0.0) -> None:
    if clip.ndim == 1:
        clip = np.stack([clip, clip], axis=1)
    i0 = max(0, int(round(at_sec * SR)))
    n = min(len(clip), len(dst) - i0)
    if n <= 0:
        return
    seg = clip[:n].copy() * gain
    if fade_in > 0:
        fi = min(n, int(round(fade_in * SR)))
        if fi > 1:
            seg[:fi] *= np.linspace(0.0, 1.0, fi, dtype=np.float32)[:, None]
    if fade_out > 0:
        fo = min(n, int(round(fade_out * SR)))
        if fo > 1:
            seg[n - fo:] *= np.linspace(1.0, 0.0, fo, dtype=np.float32)[:, None]
    dst[i0:i0 + n] += seg


def build_soundtrack(out_wav: Path) -> None:
    mix = np.zeros((int(round(TOTAL_DUR * SR)), 2), dtype=np.float32)

    # 1. Act 1 (0.00 - 9.45): High-energy BSOD theme (deception.ogg)
    bed1 = decode_audio_stereo(MUSIC_DIR / "deception.ogg", start=12.0, dur=9.55)
    mix_clip(mix, bed1, 0.00, gain=0.62, fade_in=0.05, fade_out=0.12)

    # 2. Act 2 ADHD Vibe-Shift (9.45 - 16.25): Goofy chill cat shop groove (purrrrrweyour.ogg)
    bed2 = decode_audio_stereo(MUSIC_DIR / "purrrrrweyour.ogg", start=4.0, dur=6.95)
    mix_clip(mix, bed2, 9.45, gain=0.70, fade_in=0.10, fade_out=0.15)

    # 3. Act 3 Final Climax (16.25 - 24.75): Urgent chaotic boss music (WHAT ARE YOUWAINTINFOOOOR.ogg)
    bed3 = decode_audio_stereo(MUSIC_DIR / "WHAT ARE YOUWAINTINFOOOOR.ogg", start=6.0, dur=8.65)
    mix_clip(mix, bed3, 16.25, gain=0.58, fade_in=0.08, fade_out=0.25)

    # 4. Outro (24.75 - 27.50): Crisp atmospheric tail (mainmenu.ogg)
    bed4 = decode_audio_stereo(MUSIC_DIR / "mainmenu.ogg", start=0.0, dur=2.85)
    mix_clip(mix, bed4, 24.75, gain=0.52, fade_in=0.15, fade_out=0.75)

    # Real game SFX
    sfx_bonk = make_win_sfx("bonk")
    sfx_boom = decode_audio_stereo(SFX_DIR / "BOOOOM.ogg", dur=0.55)
    sfx_hb = decode_audio_stereo(SFX_DIR / "heartbeat(fatsrr and fstr).ogg", dur=1.6)
    sfx_parry = decode_audio_stereo(SFX_DIR / "goodoneshot.ogg", dur=0.45)
    sfx_nice = decode_audio_stereo(SFX_DIR / "NICCCCCCCCESHOT.ogg", dur=0.60)
    sfx_shine = decode_audio_stereo(SFX_DIR / "oohhhhshiine.ogg", dur=0.65)
    sfx_hurt = decode_audio_stereo(SFX_DIR / "hurtem.ogg", dur=0.45)
    sfx_type = decode_audio_stereo(SFX_DIR / "tabletwriting.ogg", dur=0.14)

    # Synthesized retro Windows chimes
    w_crit = make_win_sfx("xp_crit")
    w_err = make_win_sfx("xp_error")
    w_ding = make_win_sfx("xp_ding")
    w_start = make_win_sfx("xp_startup")
    w_tada = make_win_sfx("xp_tada")
    w_tick = make_win_sfx("ram_tick")

    # Beat-synced SFX placements
    mix_clip(mix, w_crit, 0.02, gain=0.75)
    mix_clip(mix, sfx_type, 1.45, gain=0.55)
    mix_clip(mix, sfx_type, 1.85, gain=0.55)
    # 3-stack pop-ins
    mix_clip(mix, w_ding, 2.50, gain=0.65)
    mix_clip(mix, w_ding, 3.02, gain=0.68)
    mix_clip(mix, w_ding, 3.54, gain=0.72)
    # XP Error popups
    mix_clip(mix, w_err, 4.46, gain=0.80)
    mix_clip(mix, w_crit, 5.50, gain=0.78)
    # Barrage 1 hit + Win98 upgrade
    mix_clip(mix, sfx_hurt, 7.80, gain=0.62)
    mix_clip(mix, w_start, 8.35, gain=0.72)
    # ADHD flower timelapse clicks
    for k in range(10):
        mix_clip(mix, w_tick, 10.85 + k * 0.36, gain=0.32)
    # Flower PASS!
    mix_clip(mix, sfx_shine, 15.35, gain=0.68)
    mix_clip(mix, w_ding, 15.40, gain=0.65)
    # Two-handed Tablet Parry!
    mix_clip(mix, sfx_parry, 17.02, gain=0.78)
    mix_clip(mix, sfx_bonk, 17.08, gain=0.72)
    # WinXP upgrade
    mix_clip(mix, w_start, 18.62, gain=0.75)
    # Card waterfall ticks
    for k in range(5):
        mix_clip(mix, w_tick, 20.80 + k * 0.11, gain=0.40)
    # 1-HP red panic -> CLUTCH PARRY!
    mix_clip(mix, sfx_hb, 21.55, gain=0.65, fade_out=0.25)
    mix_clip(mix, sfx_hurt, 21.60, gain=0.65)
    mix_clip(mix, sfx_parry, 23.02, gain=0.85)
    mix_clip(mix, sfx_bonk, 23.04, gain=0.92)
    mix_clip(mix, sfx_boom, 23.06, gain=0.42)
    mix_clip(mix, sfx_nice, 23.14, gain=0.62)
    # Victory uninstall fanfare
    mix_clip(mix, w_tada, 23.78, gain=0.82)
    # Outro typing clicks
    for k in range(12):
        mix_clip(mix, sfx_type, 25.05 + k * 0.10, gain=0.30)

    # Soft-clip & write 16-bit WAV
    mix = np.tanh(mix * 0.92).astype(np.float32)
    pcm = np.clip(mix * 32767.0, -32768.0, 32767.0).astype(np.int16)
    import wave
    with wave.open(str(out_wav), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


# --- Frame Decoding & Effects ------------------------------------------------

def decode_video_segment(src_start: float, src_dur: float, out_w: int = 960, out_h: int = 540) -> list[Image.Image]:
    """Decode a slice of RAW_VIDEO at 60fps into crisp PIL RGB frames."""
    cmd = [
        "ffmpeg", "-v", "error",
        "-ss", f"{src_start:.3f}",
        "-t", f"{src_dur + 0.15:.3f}",
        "-i", str(RAW_VIDEO),
        "-vf", f"fps={FPS},scale={out_w}:{out_h}:flags=neighbor",
        "-pix_fmt", "rgb24",
        "-f", "rawvideo",
        "pipe:1",
    ]
    raw = subprocess.check_output(cmd)
    frame_bytes = out_w * out_h * 3
    count = len(raw) // frame_bytes
    frames: list[Image.Image] = []
    for i in range(count):
        buf = raw[i * frame_bytes:(i + 1) * frame_bytes]
        frames.append(Image.frombytes("RGB", (out_w, out_h), buf))
    return frames


def spring_scale(local_t: float, amp: float) -> float:
    if amp <= 0.001 or local_t < 0.0:
        return 1.0
    # Snappy spring punch-in that settles cleanly inside ~0.35s
    return 1.0 + amp * math.exp(-10.5 * local_t) * math.cos(18.0 * local_t)


def crop_and_scale_nearest(img: Image.Image, crop_norm: tuple[float, float, float, float], target_w: int, target_h: int, zoom: float = 1.0, offset: tuple[int, int] = (0, 0)) -> Image.Image:
    iw, ih = img.size
    x0, y0, x1, y1 = crop_norm
    cx = (x0 + x1) * 0.5
    cy = (y0 + y1) * 0.5
    cw = (x1 - x0) / max(zoom, 0.5)
    ch = (y1 - y0) / max(zoom, 0.5)

    # Match target aspect ratio cleanly without stretching pixel art
    src_ar = (cw * iw) / max(1.0, ch * ih)
    tgt_ar = target_w / max(1.0, target_h)
    if src_ar > tgt_ar:
        cw = (ch * ih * tgt_ar) / iw
    else:
        ch = (cw * iw / tgt_ar) / ih

    px0 = int(round((cx - cw * 0.5) * iw)) + offset[0]
    py0 = int(round((cy - ch * 0.5) * ih)) + offset[1]
    px1 = px0 + int(round(cw * iw))
    py1 = py0 + int(round(ch * ih))

    px0 = max(0, min(iw - 8, px0))
    py0 = max(0, min(ih - 8, py0))
    px1 = max(px0 + 8, min(iw, px1))
    py1 = max(py0 + 8, min(ih, py1))

    cropped = img.crop((px0, py0, px1, py1))
    return cropped.resize((target_w, target_h), Image.Resampling.NEAREST)


def apply_rgb_glitch(img: Image.Image, shift: int = 12) -> Image.Image:
    arr = np.array(img)
    out = arr.copy()
    out[:, :, 0] = np.roll(arr[:, :, 0], shift, axis=1)
    out[:, :, 2] = np.roll(arr[:, :, 2], -shift, axis=1)
    return Image.fromarray(out)


def apply_flash(img: Image.Image, col: tuple[int, int, int], alpha: float) -> Image.Image:
    if alpha <= 0.01:
        return img
    arr = np.array(img, dtype=np.float32)
    c = np.array(col, dtype=np.float32)[None, None, :]
    out = np.clip(arr * (1.0 - alpha) + c * alpha, 0, 255).astype(np.uint8)
    return Image.fromarray(out)


def apply_red_vignette(img: Image.Image, strength: float, pulse_t: float) -> Image.Image:
    if strength <= 0.01:
        return img
    arr = np.array(img, dtype=np.float32)
    h, w, _ = arr.shape
    yy, xx = np.ogrid[:h, :w]
    nx = (xx - w * 0.5) / (w * 0.5)
    ny = (yy - h * 0.5) / (h * 0.5)
    dist = np.clip((nx * nx + ny * ny) - 0.35, 0.0, 1.0)
    p = strength * (0.65 + 0.35 * math.sin(pulse_t * 14.0))
    mask = (dist * p)[:, :, None]
    red = np.array([235.0, 18.0, 24.0], dtype=np.float32)[None, None, :]
    out = np.clip(arr * (1.0 - mask) + red * mask, 0, 255).astype(np.uint8)
    return Image.fromarray(out)


def draw_centered_text(draw: ImageDraw.ImageDraw, text: str, y: int, font: ImageFont.FreeTypeFont, color: tuple[int, int, int], shadow: int = 5) -> None:
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    x = (W - tw) // 2
    draw.text((x + shadow, y + shadow), text, font=font, fill=(0, 0, 0))
    draw.text((x, y), text, font=font, fill=color)


def main() -> None:
    t_start = time.time()
    print(f"[BSOD Short] Pre-decoding raw clips from {RAW_VIDEO.name}...")

    # Pre-load video segments for each shot
    shot_frames: dict[int, list[Image.Image]] = {}
    stack_stills: dict[tuple[int, int], list[Image.Image]] = {}
    for idx, sh in enumerate(SHOTS):
        dur = sh.t1 - sh.t0
        if sh.kind == "clip":
            shot_frames[idx] = decode_video_segment(sh.src_start, dur * sh.speed + 0.25)
        elif sh.kind == "stack3":
            for r_i, row in enumerate(sh.stack_rows):
                stack_stills[(idx, r_i)] = decode_video_segment(row[0], dur + 0.2)
        elif sh.kind == "outro":
            shot_frames[idx] = decode_video_segment(sh.src_start, 0.25)

    # Pre-load fonts & brand logos
    fonts: dict[int, ImageFont.FreeTypeFont] = {}
    def get_font(sz: int) -> ImageFont.FreeTypeFont:
        if sz not in fonts:
            fonts[sz] = ImageFont.truetype(str(FONT_PATH), sz)
        return fonts[sz]

    logo_sq = Image.open(LOGO_SQUARE).convert("RGBA")
    logo_sq = logo_sq.resize((340, 340), Image.Resampling.NEAREST)
    logo_wd = Image.open(LOGO_WIDE).convert("RGBA")
    wd_w = 820
    wd_h = int(round(logo_wd.height * (wd_w / logo_wd.width)))
    logo_wd = logo_wd.resize((wd_w, wd_h), Image.Resampling.NEAREST)

    # Pre-compute outro blurred background
    outro_bg_raw = crop_and_scale_nearest(shot_frames[len(SHOTS) - 1][0], (0.15, 0.0, 0.85, 1.0), W, H)
    outro_bg = outro_bg_raw.filter(ImageFilter.GaussianBlur(radius=14))
    outro_bg = Image.fromarray((np.array(outro_bg, dtype=np.float32) * 0.22).astype(np.uint8))

    # Build soundtrack WAV & normalize to -14 LUFS
    with tempfile.TemporaryDirectory() as tmp_s:
        tmp = Path(tmp_s)
        raw_wav = tmp / "mix_raw.wav"
        norm_wav = tmp / "mix_norm.wav"
        print("[BSOD Short] Mixing OST + SFX + retro Windows chimes...")
        build_soundtrack(raw_wav)
        subprocess.run([
            "ffmpeg", "-y", "-v", "error", "-i", str(raw_wav),
            "-af", "loudnorm=I=-14:TP=-1.0:LRA=9",
            "-ar", str(SR), "-ac", "2", str(norm_wav),
        ], check=True)

        print(f"[BSOD Short] Rendering {TOTAL_FRAMES} frames ({TOTAL_DUR:.2f}s @ {FPS}fps) -> {OUT_VIDEO}...")
        OUT_VIDEO.parent.mkdir(parents=True, exist_ok=True)
        enc = subprocess.Popen([
            "ffmpeg", "-y", "-v", "error",
            "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "pipe:0",
            "-i", str(norm_wav),
            "-map", "0:v:0", "-map", "1:a:0",
            "-c:v", "libx264", "-preset", "medium", "-crf", "18",
            "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
            "-c:a", "aac", "-b:a", "192k", "-ar", str(SR),
            "-movflags", "+faststart", "-shortest",
            str(OUT_VIDEO),
        ], stdin=subprocess.PIPE)
        assert enc.stdin is not None

        # Gameplay viewport bounds (strictly inside 9:16 safe area; top caption bar 150..420, gameplay 440..1580)
        GAME_Y0 = 440
        GAME_H = 1140

        for f in range(TOTAL_FRAMES):
            t = f / FPS
            shot_idx = len(SHOTS) - 1
            for i, sh in enumerate(SHOTS):
                if sh.t0 <= t < sh.t1:
                    shot_idx = i
                    break
            sh = SHOTS[shot_idx]
            lt = max(0.0, t - sh.t0)

            # Impact screen shake offset
            sx, sy = 0, 0
            for st in sh.shake_at:
                dt = lt - st
                if 0.0 <= dt < 0.22:
                    amp = 18.0 * (1.0 - dt / 0.22)
                    sx += int(round(math.sin(dt * 130.0) * amp))
                    sy += int(round(math.cos(dt * 110.0) * amp))

            if sh.kind == "outro":
                canvas = outro_bg.copy()
                draw = ImageDraw.Draw(canvas)
                # Pop-in square PD logo
                sc = min(1.0, lt / 0.28)
                sc_ease = 1.0 - (1.0 - sc) ** 3
                if sc_ease > 0.05:
                    lw = max(8, int(round(logo_sq.width * sc_ease)))
                    lh = max(8, int(round(logo_sq.height * sc_ease)))
                    ls = logo_sq.resize((lw, lh), Image.Resampling.NEAREST)
                    canvas.paste(ls, ((W - lw) // 2, 470 + (logo_sq.height - lh) // 2), ls)
                # Wide ParabolanDust logo
                if lt >= 0.22:
                    canvas.paste(logo_wd, ((W - logo_wd.width) // 2, 870), logo_wd)
                # Typing tagline (matches ref!)
                tagline = "a roguelike you play by typing"
                chars = min(len(tagline), int(max(0.0, lt - 0.35) * 24.0))
                cursor = "_" if int(lt * 6.0) % 2 == 0 else " "
                draw_centered_text(draw, tagline[:chars] + cursor, 1085, get_font(44), COL_GREEN, shadow=3)
                if lt >= 1.15:
                    draw_centered_text(draw, "Parabolan Dust", 1220, get_font(56), COL_WHITE, shadow=4)
                    draw_centered_text(draw, "in development by GlossaSquad", 1295, get_font(34), COL_DIM, shadow=2)
                    draw_centered_text(draw, "WISHLIST / FOLLOW FOR MORE", 1410, get_font(36), COL_YELLOW, shadow=3)
                enc.stdin.write(canvas.tobytes())
                continue

            canvas = Image.new("RGB", (W, H), (0, 0, 0))
            draw = ImageDraw.Draw(canvas)

            if sh.kind == "clip":
                frames = shot_frames[shot_idx]
                src_i = min(len(frames) - 1, int(lt * sh.speed * FPS))
                zoom = spring_scale(lt, sh.punch)
                panel = crop_and_scale_nearest(frames[src_i], sh.crop, W, GAME_H, zoom=zoom, offset=(sx, sy))

                # Glitch / Flash / Red low-HP vignette
                for gt in sh.glitch_at:
                    if 0.0 <= lt - gt < 0.14:
                        panel = apply_rgb_glitch(panel, shift=16)
                        break
                for ft, fcol in sh.flash_at:
                    dt = lt - ft
                    if 0.0 <= dt < 0.20:
                        panel = apply_flash(panel, fcol, 0.55 * (1.0 - dt / 0.20))
                if sh.red_vignette > 0.0:
                    panel = apply_red_vignette(panel, sh.red_vignette, t)

                canvas.paste(panel, (0, GAME_Y0))
                # Subtle retro horizontal frame border lines (matching ref)
                draw.rectangle([0, GAME_Y0 - 4, W, GAME_Y0], fill=(38, 44, 42))
                draw.rectangle([0, GAME_Y0 + GAME_H, W, GAME_Y0 + GAME_H + 4], fill=(38, 44, 42))

            elif sh.kind == "stack3":
                row_h = GAME_H // 3 - 8
                for r_i, (st_src, rc, rlabel, rcol, appear_t) in enumerate(sh.stack_rows):
                    if lt < appear_t:
                        continue
                    r_lt = lt - appear_t
                    r_frames = stack_stills[(shot_idx, r_i)]
                    r_fi = min(len(r_frames) - 1, int(r_lt * FPS))
                    r_zoom = spring_scale(r_lt, 0.12)
                    strip = crop_and_scale_nearest(r_frames[r_fi], rc, W, row_h, zoom=r_zoom, offset=(sx, sy))
                    if r_lt < 0.12:
                        strip = apply_flash(strip, rcol, 0.45 * (1.0 - r_lt / 0.12))
                    ry = GAME_Y0 + r_i * (row_h + 12)
                    canvas.paste(strip, (0, ry))
                    draw.rectangle([0, ry - 4, W, ry], fill=rcol)
                    # Crisp row tag inside safe zone (left side, clear of right UI rail)
                    f_tag = get_font(44)
                    draw.rectangle([28, ry + 18, 430, ry + 78], fill=(0, 0, 0))
                    draw.text((42, ry + 26), rlabel, font=f_tag, fill=rcol)

            # Top captions strictly inside 9:16 safe area (y = 185..390)
            if sh.captions:
                cap_scale_bump = 1.0 + 0.05 * math.exp(-16.0 * lt)
                cy = 185 if len(sh.captions) == 2 else 235
                for cl in sh.captions:
                    fsz = int(round(cl.size * cap_scale_bump))
                    draw_centered_text(draw, cl.text, cy, get_font(fsz), cl.color, shadow=6)
                    cy += fsz + 18

            enc.stdin.write(canvas.tobytes())

        enc.stdin.close()
        rc = enc.wait()
        if rc != 0:
            raise RuntimeError(f"ffmpeg encode failed with exit code {rc}")

    elapsed = time.time() - t_start
    print(f"[BSOD Short] Done! {OUT_VIDEO} rendered in {elapsed:.1f}s")


if __name__ == "__main__":
    main()
