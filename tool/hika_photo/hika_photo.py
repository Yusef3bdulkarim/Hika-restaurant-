"""Hika product photo identity.

One script, same result for every photo:
  plates   render the background plates (plain Pillow + numpy, from the app color tokens)
  process  photo -> cutout (rembg) -> placed on the plate with a soft contact shadow -> master + WebP sizes
  sheet    contact sheet: every sample photo on every plate, to compare side by side

The Hika plate is `stone` (user pick 2026-12-11, docs/plan/menu/00-photo-identity.md).
`cream` and `clay` are the options it was picked from, kept to reproduce the comparison.

Setup (once): py -m pip install -r tool/hika_photo/requirements.txt
The matting model downloads on the first run into ~/.rembg/models.

Usage
  py tool/hika_photo/hika_photo.py process PHOTO [PHOTO ...] --kind round|angled --out OUT_DIR
  py tool/hika_photo/hika_photo.py plates --out OUT_DIR
  py tool/hika_photo/hika_photo.py sheet PHOTO:KIND [PHOTO:KIND ...] --out sheet.jpg
"""

from __future__ import annotations

import argparse
import gc
import os
import sys
from dataclasses import dataclass
from pathlib import Path

os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")  # low-RAM machine: avoid OpenBLAS thread buffers

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageOps

MASTER = 1440  # square master, enough for the item hero at @3x (1125 wide)
MAX_INPUT = 2048  # downscale phone photos before matting
# isnet fits this machine's free RAM; birefnet-general-lite gives cleaner edges but needs ~2 GB free
DEFAULT_MODEL = "isnet-general-use"
MIN_COVERAGE = 0.10  # the product fills most of the frame (photo guide), so < 10 % = matting failed
MIN_SURFACE = 0.05  # share of plain surface needed to use it as a grey card
MIN_CONTRAST = 15.0  # RGB distance product vs surface; on a blank photo the model invents a blob of surface color

# Exports: name -> (width, height) in logical px; written @2x and @3x.
EXPORTS = {
    "hero": (375, 360),  # M4-12 item hero
    "thumb": (96, 96),  # M4-11 menu row
}


# ---------- background plates ----------


@dataclass(frozen=True)
class Plate:
    label: str
    center: tuple[int, int, int]  # color under the light
    edge: tuple[int, int, int]  # color at the far corners
    texture: float  # mottling strength (0-255 scale)
    grain: float  # fine grain strength


# Light comes from the top left for every plate, same as the shadow offset below.
PLATES = {
    # Close to app background FAF6F0: product sits on the same paper as the screens.
    "cream": Plate("A cream paper", (252, 249, 244), (236, 226, 212), texture=2.5, grain=2.0),
    # surfaceMuted F3EDE5 family with a light stone mottling: a real counter top feel.
    "stone": Plate("B warm stone", (244, 238, 230), (221, 209, 194), texture=9.0, grain=3.0),
    # Clay / terracotta tint from the brand family: more color identity, food still pops.
    "clay": Plate("C terracotta clay", (236, 214, 200), (208, 172, 152), texture=6.0, grain=3.0),
}
HIKA_PLATE = "stone"

LIGHT_CENTER = (0.38, 0.30)  # relative x, y of the brightest point
SHADOW_RGB = np.array([70, 45, 32], dtype=np.float32)  # warm brown, never neutral grey


def _smooth_noise(size: int, cell: int, rng: np.random.Generator) -> np.ndarray:
    """Value noise in 0..1, features about `cell` px wide."""
    n = max(2, size // cell + 2)
    small = Image.fromarray((rng.random((n, n)) * 255).astype(np.uint8), "L")
    return np.asarray(small.resize((size, size), Image.BICUBIC), dtype=np.float32) / 255.0


def render_plate(name: str, size: int = MASTER, seed: int = 7) -> Image.Image:
    p = PLATES[name]
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / size
    dist = np.hypot(xx - LIGHT_CENTER[0], yy - LIGHT_CENTER[1]) / 0.95
    light = np.clip(1.0 - dist, 0.0, 1.0) ** 1.4  # 1 under the light, 0 in the far corner

    c = np.array(p.center, dtype=np.float32)
    e = np.array(p.edge, dtype=np.float32)
    rgb = e + (c - e) * light[..., None]

    mottling = (
        0.55 * _smooth_noise(size, 180, rng)
        + 0.30 * _smooth_noise(size, 60, rng)
        + 0.15 * _smooth_noise(size, 18, rng)
    )
    rgb += ((mottling - 0.5) * 2.0 * p.texture)[..., None]
    rgb += ((rng.random((size, size)) - 0.5) * 2.0 * p.grain)[..., None]
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")


# ---------- cutout ----------


def load_photo(path: Path) -> Image.Image:
    img = ImageOps.exif_transpose(Image.open(path)).convert("RGB")
    img.thumbnail((MAX_INPUT, MAX_INPUT), Image.LANCZOS)
    return img


def make_session(model: str):
    from rembg import new_session  # heavy import, only when matting

    return new_session(model)


@dataclass(frozen=True)
class Cutout:
    image: Image.Image  # RGBA, cropped to the product
    surface: np.ndarray | None  # median RGB of the removed plain surface, None if too little of it


def check_mask(rgb: np.ndarray, m: np.ndarray) -> np.ndarray | None:
    """Validate a matting mask (0..255) over its photo (H x W x 3).

    Returns the median surface color (the plain shoot surface, used as a grey card for white
    balance), or None when too little surface is visible. Raises ValueError when no real product is found.
    """
    coverage = m.mean() / 255.0
    if coverage < MIN_COVERAGE:
        raise ValueError(f"no product found (mask covers {coverage:.1%} of the photo)")
    surface_px = rgb[m < 10]
    if len(surface_px) <= MIN_SURFACE * m.size:
        return None
    product_px = rgb[m > 127]
    if len(product_px) == 0:
        raise ValueError("no product found (mask has no solid area)")
    surface = np.median(surface_px, axis=0).astype(np.float32)
    product = np.median(product_px, axis=0).astype(np.float32)
    if np.linalg.norm(product - surface) < MIN_CONTRAST:
        raise ValueError("no product found (the cut area has the surface color)")
    return surface


def cutout(img: Image.Image, session) -> Cutout:
    """Product cut from its photo. Raises ValueError when no product is found."""
    from rembg import remove

    mask = remove(img, session=session, only_mask=True, post_process_mask=True)
    if not isinstance(mask, Image.Image):
        raise ValueError("rembg did not return a mask image")
    mask = mask.convert("L")
    surface = check_mask(np.asarray(img), np.asarray(mask))

    # Pull the edge in 1 px and soften it: removes the old-background fringe.
    mask = mask.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.7))
    box = mask.getbbox()
    if box is None:
        raise ValueError("mask is empty after edge cleanup")
    out = img.crop(box)
    out.putalpha(mask.crop(box))
    return Cutout(out, surface)


WB_STRENGTH = 0.7  # how far the product light is pulled to the plate light
WB_LIMIT = (0.85, 1.20)  # never push a channel further than this


def match_light(cut: Cutout, plate_name: str) -> Image.Image:
    """Shift the product color temperature to the plate's, keeping its brightness."""
    if cut.surface is None:
        return cut.image
    target = np.array(PLATES[plate_name].center, dtype=np.float32)
    target = target / target.mean() * cut.surface.mean()  # same brightness, plate hue
    gains = 1.0 + WB_STRENGTH * (target / np.maximum(cut.surface, 1.0) - 1.0)
    gains = np.clip(gains, *WB_LIMIT)
    rgba = np.asarray(cut.image, dtype=np.float32)
    rgba[..., :3] = np.clip(rgba[..., :3] * gains, 0, 255)
    return Image.fromarray(rgba.astype(np.uint8), "RGBA")


# ---------- compose ----------


def _place(cut: Image.Image, kind: str) -> tuple[Image.Image, tuple[int, int]]:
    w, h = cut.size
    if kind == "round":  # top-down: centered, 80 % of the frame
        tw = th = 0.80 * MASTER
    else:  # angled 45 deg: wide, sits on the lower part of the frame
        tw, th = 0.86 * MASTER, 0.66 * MASTER
    scale = min(tw / w, th / h)
    cut = cut.resize((round(w * scale), round(h * scale)), Image.LANCZOS)
    w, h = cut.size
    x = (MASTER - w) // 2
    y = (MASTER - h) // 2 if kind == "round" else round(0.84 * MASTER) - h
    return cut, (x, y)


def _shadow_alpha(cut: Image.Image, pos: tuple[int, int], kind: str) -> np.ndarray:
    """Shadow opacity 0..1 over the master canvas. Light from the top left -> shadow to the bottom right."""
    m = MASTER
    alpha = Image.new("L", (m, m), 0)
    alpha.paste(cut.getchannel("A"), pos)

    def shifted_blur(dx: float, dy: float, blur: float) -> np.ndarray:
        layer = Image.new("L", (m, m), 0)
        layer.paste(alpha, (round(dx * m), round(dy * m)))
        return np.asarray(layer.filter(ImageFilter.GaussianBlur(blur * m)), dtype=np.float32) / 255.0

    contact = shifted_blur(0.002, 0.004, 0.004)  # tight dark line where the product touches
    if kind == "round":
        ambient = shifted_blur(0.010, 0.018, 0.022)
        return np.clip(0.40 * ambient + 0.30 * contact, 0, 1)

    # Angled: a flat ellipse on the surface, mostly hidden under the product base,
    # reaching only a little past it so the product sits instead of floating.
    w, h = cut.size
    x, y = pos
    base = Image.new("L", (m, m), 0)
    ImageDraw.Draw(base).ellipse(
        (x + 0.04 * w, y + h - 0.10 * m, x + 1.00 * w, y + h + 0.008 * m), fill=255
    )
    ground = np.asarray(base.filter(ImageFilter.GaussianBlur(0.016 * m)), dtype=np.float32) / 255.0
    return np.clip(0.50 * ground + 0.35 * contact, 0, 1)


def compose(cut: Cutout, kind: str, plate_name: str, plate: Image.Image) -> Image.Image:
    cut, pos = _place(match_light(cut, plate_name), kind)
    a = _shadow_alpha(cut, pos, kind)[..., None]
    bg = np.asarray(plate, dtype=np.float32)
    bg = bg * (1.0 - a + a * SHADOW_RGB / 255.0)  # multiply blend, keeps the plate texture
    out = Image.fromarray(np.clip(bg, 0, 255).astype(np.uint8), "RGB")
    out.paste(cut, pos, cut)
    return out


def export(master: Image.Image, out_dir: Path, stem: str) -> list[Path]:
    out_dir.mkdir(parents=True, exist_ok=True)
    written = [out_dir / f"{stem}_master.png"]
    master.save(written[0], optimize=True)
    for name, (w, h) in EXPORTS.items():
        for density in (2, 3):
            size = (w * density, h * density)
            img = ImageOps.fit(master, size, Image.LANCZOS, centering=(0.5, 0.5))
            path = out_dir / f"{stem}_{name}@{density}x.webp"
            img.save(path, "WEBP", quality=85, method=6)
            written.append(path)
    return written


# ---------- commands ----------


def cmd_plates(args) -> None:
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    for name in PLATES:
        path = out / f"plate_{name}.png"
        render_plate(name).save(path, optimize=True)
        print(path)


def cmd_process(args) -> int:
    plate = render_plate(args.plate)
    session = make_session(args.model)
    failed = 0
    for raw in args.photos:
        path = Path(raw)
        try:
            master = compose(cutout(load_photo(path), session), args.kind, args.plate, plate)
        except (OSError, ValueError) as e:
            print(f"FAILED {path.name}: {e}", file=sys.stderr)
            failed += 1
            continue
        for written in export(master, Path(args.out), path.stem):
            print(written)
    return 1 if failed else 0


def cmd_sheet(args) -> int:
    session = make_session(args.model)
    rows = []
    for spec in args.samples:
        raw, _, kind = spec.rpartition(":")
        if kind not in ("round", "angled") or not raw:
            print(f"bad sample '{spec}', expected PHOTO:round or PHOTO:angled", file=sys.stderr)
            return 2
        rows.append((cutout(load_photo(Path(raw)), session), kind))
    del session  # the model holds most of the RAM; free it before composing
    gc.collect()

    tile, gap, head = 480, 24, 56
    names = list(PLATES)
    sheet = Image.new("RGB", (gap + len(names) * (tile + gap), head + len(rows) * (tile + gap)), "white")
    draw = ImageDraw.Draw(sheet)
    for col, name in enumerate(names):
        x = gap + col * (tile + gap)
        draw.text((x, 18), PLATES[name].label, fill=(43, 37, 35), font_size=26)
        plate = render_plate(name)
        for row, (cut, kind) in enumerate(rows):
            master = compose(cut, kind, name, plate)
            sheet.paste(master.resize((tile, tile), Image.LANCZOS), (x, head + row * (tile + gap)))
    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out, quality=90)
    print(out)
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)

    p = sub.add_parser("plates")
    p.add_argument("--out", required=True)

    p = sub.add_parser("process")
    p.add_argument("photos", nargs="+")
    p.add_argument("--kind", choices=("round", "angled"), required=True)
    p.add_argument("--plate", choices=tuple(PLATES), default=HIKA_PLATE)
    p.add_argument("--out", required=True)
    p.add_argument("--model", default=DEFAULT_MODEL)

    p = sub.add_parser("sheet")
    p.add_argument("samples", nargs="+", help="PHOTO:round or PHOTO:angled")
    p.add_argument("--out", required=True)
    p.add_argument("--model", default=DEFAULT_MODEL)

    args = ap.parse_args()
    if args.cmd == "plates":
        cmd_plates(args)
        return 0
    if args.cmd == "process":
        return cmd_process(args)
    return cmd_sheet(args)


if __name__ == "__main__":
    sys.exit(main())
