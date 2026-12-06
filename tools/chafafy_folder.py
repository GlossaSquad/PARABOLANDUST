import argparse
import re
import shutil
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ANSI_RE = re.compile(r"\x1b\[([0-9;]*)m")
IMAGE_EXTS = {".png", ".jpg", ".jpeg", ".webp", ".bmp"}


def find_chafa() -> str:
    found = shutil.which("chafa")
    if found:
        return found
    tools_root = Path(__file__).resolve().parent / "chafa"
    if tools_root.exists():
        for name in ("chafa", "chafa.exe"):
            matches = list(tools_root.rglob(name))
            if matches:
                return str(matches[0])
    raise FileNotFoundError(f"chafa not found in PATH or {tools_root}")


def find_font(font_size: int) -> ImageFont.FreeTypeFont:
    repo_root = Path(__file__).resolve().parent.parent
    candidates = [
        repo_root / "parabolan-dust" / "assets" / "fonts" / "consolab.ttf",
        Path("/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"),
        Path("/usr/share/fonts/truetype/liberation/LiberationMono-Regular.ttf"),
        Path(r"C:\Windows\Fonts\consola.ttf"),
        Path(r"C:\Windows\Fonts\lucon.ttf"),
        Path(r"C:\Windows\Fonts\cour.ttf"),
    ]
    for p in candidates:
        if p.exists():
            return ImageFont.truetype(str(p), font_size)
    return ImageFont.load_default()


def parse_ansi_grid(ansi_text: str):
    grid = []
    for raw_line in ansi_text.splitlines():
        row = []
        fg = (220, 220, 220)
        bg = None
        inv = False
        pos = 0
        line = re.sub(r"\x1b\[\?[0-9;]*[a-zA-Z]", "", raw_line)
        for m in ANSI_RE.finditer(line):
            chunk = line[pos:m.start()]
            for ch in chunk:
                eff_fg, eff_bg = (bg, fg) if inv else (fg, bg)
                row.append((ch, eff_fg, eff_bg))
            pos = m.end()
            codes = [int(c) if c.isdigit() else 0 for c in m.group(1).split(";")] if m.group(1) else [0]
            i = 0
            while i < len(codes):
                c = codes[i]
                if c == 0:
                    fg, bg, inv = (220, 220, 220), None, False
                elif c == 7:
                    inv = True
                elif c == 27:
                    inv = False
                elif c == 39:
                    fg = (220, 220, 220)
                elif c == 49:
                    bg = None
                elif c == 38 and i + 4 < len(codes) and codes[i + 1] == 2:
                    fg = (codes[i + 2], codes[i + 3], codes[i + 4])
                    i += 4
                elif c == 48 and i + 4 < len(codes) and codes[i + 1] == 2:
                    bg = (codes[i + 2], codes[i + 3], codes[i + 4])
                    i += 4
                i += 1
        tail = line[pos:]
        for ch in tail:
            eff_fg, eff_bg = (bg, fg) if inv else (fg, bg)
            row.append((ch, eff_fg, eff_bg))
        if row:
            grid.append(row)
    return grid


def render_grid_to_png(grid, out_path: Path, font_size: int = 16) -> None:
    if not grid:
        return
    font = find_font(font_size)
    bbox = font.getbbox("M")
    cell_w = max(bbox[2] - bbox[0], font_size // 2)
    cell_h = max(int(font_size * 1.15), bbox[3] - bbox[1])
    cols = max(len(r) for r in grid)
    rows = len(grid)

    img = Image.new("RGBA", (cols * cell_w, rows * cell_h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    for r_idx, row in enumerate(grid):
        y = r_idx * cell_h
        for c_idx, (ch, fg, bg) in enumerate(row):
            x = c_idx * cell_w
            if bg is not None:
                draw.rectangle([x, y, x + cell_w - 1, y + cell_h - 1], fill=(*bg, 255))
            if ch != " " and fg is not None:
                if ch == "█":
                    draw.rectangle([x, y, x + cell_w - 1, y + cell_h - 1], fill=(*fg, 255))
                elif ch == "▀":
                    draw.rectangle([x, y, x + cell_w - 1, y + cell_h // 2 - 1], fill=(*fg, 255))
                elif ch == "▄":
                    draw.rectangle([x, y + cell_h // 2, x + cell_w - 1, y + cell_h - 1], fill=(*fg, 255))
                elif ch == "▌":
                    draw.rectangle([x, y, x + cell_w // 2 - 1, y + cell_h - 1], fill=(*fg, 255))
                elif ch == "▐":
                    draw.rectangle([x + cell_w // 2, y, x + cell_w - 1, y + cell_h - 1], fill=(*fg, 255))
                else:
                    draw.text((x, y), ch, font=font, fill=(*fg, 255))

    img.save(out_path)


def chafafy_file(chafa_exe: str, src: Path, dst: Path, size: str, symbols: str, font_size: int, save_ansi: bool) -> bool:
    cmd = [
        chafa_exe,
        "--format", "symbols",
        "--symbols", symbols,
        "--colors", "full",
        "--size", size,
        "--threshold", "0.5",
        str(src),
    ]
    res = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if res.returncode != 0:
        print(f"[FAIL] {src.name}: {res.stderr.strip()}")
        return False
    if save_ansi:
        dst.with_suffix(".ans").write_text(res.stdout, encoding="utf-8")
    grid = parse_ansi_grid(res.stdout)
    render_grid_to_png(grid, dst, font_size=font_size)
    print(f"[OK] {src.name} -> {dst.name}")
    return True


def main() -> None:
    parser = argparse.ArgumentParser(description="Batch chafafy any folder of images into transparent PNGs.")
    parser.add_argument("input_dir", help="Folder containing input PNG/JPG images")
    parser.add_argument("-o", "--output", default="", help="Output folder (default: <input_dir>_chafa)")
    parser.add_argument("-s", "--size", default="64x36", help="Chafa grid size WxH (default: 64x36)")
    parser.add_argument("--symbols", default="ascii+half+solid+space", help="Chafa symbol set (default: ascii+half+solid+space)")
    parser.add_argument("--font-size", type=int, default=16, help="Font pixel size per cell (default: 16)")
    parser.add_argument("--save-ansi", action="store_true", help="Also save raw .ans text files")
    args = parser.parse_args()

    in_dir = Path(args.input_dir).resolve()
    if not in_dir.is_dir():
        print(f"Input directory not found: {in_dir}", file=sys.stderr)
        sys.exit(1)

    out_dir = Path(args.output).resolve() if args.output else in_dir.parent / f"{in_dir.name}_chafa"
    out_dir.mkdir(parents=True, exist_ok=True)

    chafa_exe = find_chafa()
    images = sorted(p for p in in_dir.iterdir() if p.is_file() and p.suffix.lower() in IMAGE_EXTS)
    print(f"Using {chafa_exe} on {len(images)} images -> {out_dir}")

    ok = 0
    for img_path in images:
        dst = out_dir / f"{img_path.stem}_chafa.png"
        if chafafy_file(chafa_exe, img_path, dst, args.size, args.symbols, args.font_size, args.save_ansi):
            ok += 1
    print(f"Done: {ok}/{len(images)} images chafafied into {out_dir}")


if __name__ == "__main__":
    main()
