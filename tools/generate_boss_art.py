"""Procedural retro/eerie base art generator for Parabolan Dust special bosses.

Outputs crisp transparent-background 256x288 RGBA base PNGs directly into:
    D:/PARABOLANDUST/parabolan-dust/assets/pngs/<boss_id>.png
for: door_boss, win95_bsod, pencil_boss, rhythm_phantom.
"""

from __future__ import annotations

from pathlib import Path
from typing import Tuple

import numpy as np
from PIL import Image, ImageDraw

OUT_DIR = Path(__file__).resolve().parent.parent / "parabolan-dust" / "assets" / "pngs"
W, H = 256, 288


def _new_canvas() -> Tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def _draw_arrow(draw: ImageDraw.ImageDraw, cx: int, cy: int, size: int, direction: str, color: Tuple[int, int, int, int]) -> None:
    s = size
    if direction == "left":
        pts = [(cx - s, cy), (cx + s // 3, cy - s), (cx + s // 3, cy - s // 2), (cx + s, cy - s // 2),
               (cx + s, cy + s // 2), (cx + s // 3, cy + s // 2), (cx + s // 3, cy + s)]
    elif direction == "right":
        pts = [(cx + s, cy), (cx - s // 3, cy - s), (cx - s // 3, cy - s // 2), (cx - s, cy - s // 2),
               (cx - s, cy + s // 2), (cx - s // 3, cy + s // 2), (cx - s // 3, cy + s)]
    elif direction == "up":
        pts = [(cx, cy - s), (cx - s, cy + s // 3), (cx - s // 2, cy + s // 3), (cx - s // 2, cy + s),
               (cx + s // 2, cy + s), (cx + s // 2, cy + s // 3), (cx + s, cy + s // 3)]
    else:  # down
        pts = [(cx, cy + s), (cx - s, cy - s // 3), (cx - s // 2, cy - s // 3), (cx - s // 2, cy - s),
               (cx + s // 2, cy - s), (cx + s // 2, cy - s // 3), (cx + s, cy - s // 3)]
    draw.polygon(pts, fill=color, outline=(16, 14, 22, 255))


def make_door_boss() -> Image.Image:
    img, d = _new_canvas()

    # Creepy splintered wooden fingers reaching out from left and right edges
    finger_specs = [
        # (side, y_base, len_x, dy, thickness)
        (-1, 78, 44, -18, 9),
        (-1, 108, 52, -6, 10),
        (-1, 142, 48, 8, 9),
        (-1, 182, 38, 20, 8),
        (1, 82, 46, -14, 9),
        (1, 118, 54, -2, 10),
        (1, 152, 46, 12, 9),
        (1, 188, 36, 22, 8),
    ]
    for side, yb, lx, dy, th in finger_specs:
        x0 = 60 if side < 0 else 196
        xm = x0 + side * (lx // 2)
        x1 = x0 + side * lx
        pts = [
            (x0, yb - th // 2),
            (xm, yb + dy // 2 - th // 2),
            (x1, yb + dy),
            (xm, yb + dy // 2 + th // 2),
            (x0, yb + th // 2),
        ]
        d.polygon(pts, fill=(142, 86, 50, 255), outline=(28, 14, 8, 255))
        # Joint crease & claw tip
        d.line([(xm, yb + dy // 2 - th // 3), (xm, yb + dy // 2 + th // 3)], fill=(54, 28, 14, 255), width=2)
        d.line([(xm, yb + dy // 2), (x1, yb + dy)], fill=(72, 38, 20, 255), width=2)

    # Stark black doorframe
    d.rectangle([56, 14, 200, 274], fill=(24, 20, 24, 255), outline=(6, 6, 8, 255), width=3)
    d.rectangle([60, 18, 196, 272], outline=(78, 66, 68, 255), width=2)

    # Weathered wooden door body (brighter midtone so eerie contrast preserves wood panels)
    d.rectangle([68, 24, 188, 270], fill=(128, 78, 46, 255), outline=(28, 14, 8, 255), width=2)
    # Vertical plank lines
    for px in (92, 116, 140, 164):
        d.line([(px, 26), (px, 268)], fill=(68, 38, 22, 255), width=2)

    # 4 recessed door panels
    for rx0, ry0, rx1, ry1 in [
        (78, 38, 118, 118),
        (138, 38, 178, 118),
        (78, 148, 118, 248),
        (138, 148, 178, 248),
    ]:
        d.rectangle([rx0, ry0, rx1, ry1], fill=(92, 52, 30, 255), outline=(42, 22, 12, 255), width=2)
        d.line([(rx0 + 2, ry0 + 2), (rx1 - 2, ry0 + 2)], fill=(158, 102, 64, 255), width=2)

    # Jagged dark center crack with crimson inner glow
    crack = [
        (128, 26), (122, 56), (133, 88), (121, 122), (136, 152),
        (120, 188), (134, 224), (124, 268)
    ]
    d.line(crack, fill=(14, 6, 8, 255), width=9)
    d.line(crack, fill=(165, 24, 24, 255), width=3)

    # Glowing red peephole eye near top
    d.ellipse([116, 54, 140, 78], fill=(32, 12, 14, 255), outline=(140, 110, 72, 255), width=2)
    d.ellipse([120, 58, 136, 74], fill=(235, 32, 28, 255))
    d.rectangle([127, 60, 129, 72], fill=(255, 220, 200, 255))

    # Brass doorknob on the right
    d.rectangle([170, 132, 184, 156], fill=(156, 120, 44, 255), outline=(36, 24, 10, 255), width=2)
    d.ellipse([166, 138, 180, 152], fill=(224, 184, 72, 255), outline=(44, 28, 10, 255), width=2)
    d.ellipse([170, 141, 174, 145], fill=(255, 240, 165, 255))

    return img


def make_win95_bsod() -> Image.Image:
    img, d = _new_canvas()

    # Tangled cable arms
    for side in (-1, 1):
        cx = 128 + side * 48
        pts = [
            (cx, 156),
            (cx + side * 34, 170),
            (cx + side * 52, 204),
            (cx + side * 38, 234),
        ]
        d.line(pts, fill=(28, 32, 40, 255), width=11)
        d.line(pts, fill=(84, 90, 104, 255), width=4)
        # Plug claw at end
        px, py = pts[-1]
        d.rectangle([px - 8, py - 4, px + 8, py + 12], fill=(176, 172, 156, 255), outline=(22, 22, 28, 255), width=2)
        d.line([(px - 4, py + 12), (px - 4, py + 20)], fill=(210, 210, 220, 255), width=3)
        d.line([(px + 4, py + 12), (px + 4, py + 20)], fill=(210, 210, 220, 255), width=3)

    # Tangled ribbon-cable torso & dangling legs
    for lx in (96, 112, 128, 144, 160):
        wave = [(lx, 148), (lx - 6, 188), (lx + 5, 230), (lx - 3, 272)]
        d.line(wave, fill=(32, 36, 46, 255), width=10)
        d.line(wave, fill=(96, 104, 120, 255), width=3)
    d.line([(92, 178), (164, 178)], fill=(196, 46, 46, 255), width=3)

    # Floppy-drive chest box
    d.rectangle([82, 142, 174, 214], fill=(196, 192, 176, 255), outline=(36, 36, 40, 255), width=3)
    d.rectangle([86, 146, 170, 210], outline=(232, 228, 216, 255), width=2)
    d.rectangle([94, 160, 162, 172], fill=(24, 24, 30, 255))
    d.rectangle([146, 184, 160, 194], fill=(235, 42, 42, 255))
    d.rectangle([96, 182, 134, 198], fill=(138, 134, 120, 255), outline=(48, 48, 52, 255), width=1)

    # Monitor neck stand
    d.rectangle([104, 122, 152, 144], fill=(162, 158, 144, 255), outline=(32, 32, 38, 255), width=2)

    # Chunky 1995 beige CRT monitor head
    d.rectangle([42, 18, 214, 128], fill=(216, 212, 196, 255), outline=(32, 32, 36, 255), width=3)
    d.line([(45, 21), (211, 21)], fill=(244, 242, 232, 255), width=2)
    d.line([(45, 21), (45, 125)], fill=(244, 242, 232, 255), width=2)
    d.line([(45, 125), (211, 125)], fill=(144, 140, 126, 255), width=2)
    # Power LED on bezel
    d.rectangle([188, 116, 200, 122], fill=(56, 230, 96, 255))

    # Deep #0000AA Blue Screen of Death face
    d.rectangle([56, 30, 200, 112], fill=(0, 0, 170, 255), outline=(14, 14, 28, 255), width=2)
    # White pixel header bar "WINDOWS"
    d.rectangle([92, 37, 164, 46], fill=(224, 224, 235, 255))
    # Crisp white ":(" and "0E"
    # Left eye dots
    d.rectangle([72, 54, 78, 60], fill=(255, 255, 255, 255))
    d.rectangle([72, 66, 78, 72], fill=(255, 255, 255, 255))
    # Sad paren "("
    d.arc([84, 52, 102, 76], start=105, end=255, fill=(255, 255, 255, 255), width=4)
    # "0E" fatal exception
    d.rectangle([130, 52, 148, 74], outline=(255, 255, 255, 255), width=3)
    d.rectangle([156, 52, 174, 74], outline=(255, 255, 255, 255), width=3)
    d.rectangle([159, 55, 176, 71], fill=(0, 0, 170, 255))
    d.line([(156, 53), (174, 53)], fill=(255, 255, 255, 255), width=3)
    d.line([(156, 63), (170, 63)], fill=(255, 255, 255, 255), width=3)
    d.line([(156, 73), (174, 73)], fill=(255, 255, 255, 255), width=3)

    # White error scanlines
    for sy, sx0, sx1 in [(84, 64, 186), (92, 64, 152), (100, 64, 174)]:
        d.line([(sx0, sy), (sx1, sy)], fill=(230, 235, 255, 255), width=2)

    # Bright cyan glitch sparks
    for gx, gy, gw in [(32, 46, 16), (206, 62, 18), (62, 156, 14), (178, 192, 16)]:
        d.rectangle([gx, gy, gx + gw, gy + 5], fill=(56, 240, 255, 255))

    return img


def make_pencil_boss() -> Image.Image:
    img, d = _new_canvas()

    # Tall hooded cloak made of cream ruled notebook paper
    cloak_pts = [(128, 18), (80, 66), (52, 266), (94, 256), (118, 270), (144, 256), (176, 268), (200, 258), (174, 66)]
    d.polygon(cloak_pts, fill=(244, 238, 214, 255), outline=(44, 38, 32, 255))

    # Clip ruled notebook lines onto the paper cloak mask
    mask = Image.new("L", (W, H), 0)
    md = ImageDraw.Draw(mask)
    md.polygon(cloak_pts, fill=255)
    lines_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lines_layer)
    for y in range(28, 268, 14):
        ld.line([(48, y), (204, y)], fill=(100, 150, 216, 200), width=2)
    ld.line([(92, 18), (92, 268)], fill=(216, 88, 88, 220), width=2)
    # Subtle fold shadow
    ld.polygon([(128, 92), (168, 264), (196, 258), (172, 82)], fill=(180, 168, 142, 70))
    img = Image.alpha_composite(img, Image.composite(lines_layer, Image.new("RGBA", (W, H), (0, 0, 0, 0)), mask))
    d = ImageDraw.Draw(img)
    d.line(cloak_pts + [cloak_pts[0]], fill=(38, 32, 28, 255), width=3)

    # Shadowed hood interior
    hood_pts = [(128, 34), (96, 68), (100, 114), (128, 126), (156, 114), (160, 68)]
    d.polygon(hood_pts, fill=(22, 20, 26, 255), outline=(56, 48, 42, 255))

    # Hollow glowing white/ink eyes & jagged stitched grin
    d.ellipse([108, 68, 121, 82], fill=(245, 245, 240, 255))
    d.ellipse([113, 73, 116, 77], fill=(16, 14, 20, 255))
    d.ellipse([135, 68, 148, 82], fill=(245, 245, 240, 255))
    d.ellipse([140, 73, 143, 77], fill=(16, 14, 20, 255))
    grin = [(108, 98), (118, 106), (128, 97), (138, 106), (148, 98)]
    d.line(grin, fill=(235, 232, 220, 255), width=2)
    for sx in (114, 123, 133, 142):
        d.line([(sx, 95), (sx, 108)], fill=(235, 232, 220, 255), width=2)

    # Paper sleeve hand holding giant sharpened yellow #2 pencil staff
    d.polygon([(156, 134), (192, 142), (188, 162), (154, 158)], fill=(236, 228, 202, 255), outline=(42, 36, 30, 255))

    # Giant yellow #2 pencil staff (top-right to bottom-right)
    # Pink eraser cap at top
    d.rectangle([188, 22, 212, 46], fill=(232, 140, 160, 255), outline=(36, 24, 28, 255), width=2)
    # Metal ferrule
    d.rectangle([188, 46, 212, 64], fill=(176, 180, 190, 255), outline=(36, 36, 42, 255), width=2)
    d.line([(189, 52), (211, 52)], fill=(112, 116, 126, 255), width=2)
    d.line([(189, 58), (211, 58)], fill=(112, 116, 126, 255), width=2)
    # Yellow hexagonal shaft
    d.rectangle([188, 64, 212, 224], fill=(240, 192, 48, 255), outline=(40, 32, 14, 255), width=2)
    d.line([(196, 65), (196, 223)], fill=(255, 222, 92, 255), width=2)
    d.line([(204, 65), (204, 223)], fill=(202, 152, 26, 255), width=2)
    # Wood cone
    d.polygon([(188, 224), (212, 224), (200, 266)], fill=(228, 190, 138, 255), outline=(40, 30, 18, 255))
    # Dark graphite tip
    d.polygon([(195, 248), (205, 248), (200, 268)], fill=(34, 34, 40, 255))

    return img


def make_rhythm_phantom() -> Image.Image:
    img, d = _new_canvas()

    # Tattered dark-purple wraith cloak
    cloak_pts = [
        (128, 56), (70, 96), (48, 248), (74, 232), (96, 268), (120, 240),
        (140, 272), (166, 238), (190, 264), (208, 238), (186, 96)
    ]
    d.polygon(cloak_pts, fill=(27, 24, 38, 255), outline=(10, 8, 16, 255))
    d.line([(72, 102), (56, 236)], fill=(56, 46, 77, 255), width=4)
    d.line([(184, 102), (198, 236)], fill=(56, 46, 77, 255), width=4)

    # Spectral claws
    for side in (-1, 1):
        cx = 128 + side * 66
        d.polygon(
            [(cx, 132), (cx + side * 30, 146), (cx + side * 24, 168), (cx - side * 4, 152)],
            fill=(44, 38, 62, 255),
            outline=(14, 10, 20, 255),
        )
        for dy in (-6, 4, 14):
            d.line([(cx + side * 24, 152 + dy), (cx + side * 40, 158 + dy)], fill=(242, 72, 216, 255), width=3)

    # Speaker-cone ribcage on chest
    for rx, ry, rr in [(104, 152, 18), (152, 152, 18), (128, 194, 22)]:
        d.ellipse([rx - rr, ry - rr, rx + rr, ry + rr], fill=(45, 42, 58, 255), outline=(120, 112, 152, 255), width=3)
        d.ellipse([rx - rr // 2, ry - rr // 2, rx + rr // 2, ry + rr // 2], fill=(22, 20, 30, 255), outline=(170, 162, 208, 255), width=2)

    # Boombox / audio-cassette head
    d.rectangle([58, 24, 198, 116], fill=(38, 34, 52, 255), outline=(14, 12, 20, 255), width=3)
    d.rectangle([62, 28, 194, 112], outline=(92, 84, 122, 255), width=2)
    # Boombox handle
    d.rectangle([92, 12, 164, 26], outline=(84, 78, 112, 255), width=4)

    # Tape-reel eyes
    for ex in (92, 164):
        d.ellipse([ex - 18, 36, ex + 18, 72], fill=(232, 232, 240, 255), outline=(18, 16, 24, 255), width=3)
        d.ellipse([ex - 6, 48, ex + 6, 60], fill=(28, 24, 38, 255))
        for ang_pt in [(ex, 40), (ex, 68), (ex - 14, 54), (ex + 14, 54)]:
            d.line([(ex, 54), ang_pt], fill=(42, 38, 56, 255), width=3)

    # Glowing neon 4-lane arrow visor (< v ^ >)
    d.rectangle([68, 78, 188, 108], fill=(16, 14, 22, 255), outline=(112, 104, 148, 255), width=2)
    _draw_arrow(d, 85, 93, 10, "left", (242, 72, 216, 255))
    _draw_arrow(d, 113, 93, 10, "down", (56, 224, 250, 255))
    _draw_arrow(d, 143, 93, 10, "up", (82, 245, 107, 255))
    _draw_arrow(d, 171, 93, 10, "right", (250, 86, 86, 255))

    return img


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    builders = {
        "door_boss": make_door_boss,
        "win95_bsod": make_win95_bsod,
        "pencil_boss": make_pencil_boss,
        "rhythm_phantom": make_rhythm_phantom,
    }
    for name, fn in builders.items():
        out_path = OUT_DIR / f"{name}.png"
        img = fn()
        # Sanity check transparent background
        arr = np.array(img)
        assert arr.shape == (H, W, 4), f"Unexpected shape for {name}: {arr.shape}"
        img.save(out_path)
        print(f"[OK] Saved base art: {out_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
