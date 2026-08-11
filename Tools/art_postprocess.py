#!/usr/bin/env python3
"""Make independently-generated art look like one game.

Three jobs, in the order they are applied:

  1. --key-out    cut the flat magenta background the models are asked to draw
                  on, and de-fringe the halo that keying leaves behind
  2. --grade / --quantise
                  pull every pixel onto the locked Compass palette
  3. --size       resample once, to the exact shipping size

Plus --pack, which packs a directory of same-purpose sprites into one atlas PNG
and a JSON manifest of frame rects, so the app ships a handful of images rather
than hundreds of asset-catalog entries.

Two palette modes, because one size does not fit both styles:

  --quantise      snap each pixel to its nearest palette colour. Correct for
                  pixel art, where flat colour is the point.
  --grade S       move each pixel a fraction S toward its nearest palette
                  colour. Correct for painterly art, where hard quantisation
                  posterises the brushwork into garbage. S=0.3-0.4 is enough to
                  unify a set without flattening it.

Distance is measured in a luma-weighted space rather than raw RGB, so a colour
matches the palette entry a human would call closest rather than the one that
happens to be nearest in a cube where green counts as much as blue.

Pillow only — numpy is not installed on this machine.

    python3 Tools/art_postprocess.py in.png --out out.png --size 512x512 --key-out --grade 0.35
    python3 Tools/art_postprocess.py in.png --out tile.png --size 32x32 --key-out --quantise
    python3 Tools/art_postprocess.py --pack art/creatures --out art/creatures.png
"""

import argparse
import json
import math
import re
from pathlib import Path

from PIL import Image

# ---------------------------------------------------------------------------
# The locked palette. Mirrors docs/art-bible.md, which mirrors
# SwiftUI2048/CompassDesignTokens.swift. Change all three together.
# ---------------------------------------------------------------------------

PALETTE_HEX = [
    # Sea
    "#0D2D42", "#1B4965", "#2D6A8F", "#0077B6", "#48CAE4", "#6AD8F0", "#CAF0F8", "#E8F8FD",
    # Earth
    "#A04820", "#C45B28", "#E07848", "#D95B43",
    # Sun
    "#F4B942", "#FAD87A",
    # Grove
    "#4A6B28", "#6B8F3C", "#92B85A",
    # Stone
    "#1A1A1A", "#546978", "#8B95A2", "#C8CDD3", "#E2E6EA", "#F4F5F6",
    # Warm neutrals
    "#FAFBFC", "#F5F5F0", "#FFF8F0", "#FFFFFF",
    # Ink
    "#0F1923", "#121D27", "#182430", "#1E2D3A", "#243340", "#2D3F4E",
    # Accent
    "#7B4FA2",
]

# The tileset palette. The Compass palette above is a *user interface*
# palette: its only earth tones are four saturated terracottas, with no
# neutral brown, tan or ochre anywhere. Grade a gouache painting toward it and
# the result is lovely; snap a 32px ground tile to it and "warm grey-brown
# dust" can only land on grey or orange, which is exactly what happened the
# first time. A pixel tileset needs its own ramps, so it gets them — hues
# chosen to sit beside Compass rather than argue with it.
TILESET_PALETTE_HEX = [
    # Earth: the ramp Compass has no room for.
    "#2E2118", "#4A382A", "#6B523C", "#8A6B4E", "#A98A66", "#C6A883", "#DEC5A0", "#EFDCBE",
    # Dust and sand.
    "#B8A489", "#D2C0A2", "#E8DCC2", "#F6EEDC",
    # Terracotta and roof.
    "#7A3418", "#A04820", "#C45B28", "#E07848", "#D95B43", "#F09060",
    # Foliage: olive through sage, warm rather than emerald.
    "#22301A", "#334522", "#3A5226", "#4A6B28", "#6B8F3C", "#92B85A", "#B6D084", "#D6E5AC",
    # Stone: cool greys with a touch of warmth.
    "#2A2E33", "#43494F", "#5E666E", "#7C858E", "#9AA3AB", "#B8C0C6", "#D6DCE0", "#EFF2F4",
    # Water.
    "#0D2D42", "#1B4965", "#2D6A8F", "#0077B6", "#48CAE4", "#6AD8F0", "#CAF0F8",
    # Sun and lamplight.
    "#8A5A12", "#C08A1E", "#F4B942", "#FAD87A", "#FFF0BE",
    # Ink and white.
    "#12100E", "#1A1A1A", "#FFF8F0", "#FFFFFF",
]

KEY_COLOUR = (255, 0, 255)      # the magenta every sprite is generated on


def hex_to_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


PALETTE = [hex_to_rgb(h) for h in PALETTE_HEX]
TILESET_PALETTE = [hex_to_rgb(h) for h in TILESET_PALETTE_HEX]

# Luma weights. Perceived distance is not Euclidean in RGB: the eye is far more
# sensitive to green than to blue, so an unweighted nearest-neighbour picks
# visibly wrong palette entries in the blues this palette is full of.
W_R, W_G, W_B = 0.299, 0.587, 0.114


def distance2(c1, c2):
    dr = c1[0] - c2[0]
    dg = c1[1] - c2[1]
    db = c1[2] - c2[2]
    return W_R * dr * dr + W_G * dg * dg + W_B * db * db


_NEAREST_CACHE = {}


# Which ramp `nearest` snaps to. Swapped once, up front, by --palette.
ACTIVE_PALETTE = PALETTE


def use_palette(name):
    """Choose the ramp. 'tileset' for pixel ground art, 'compass' otherwise."""
    global ACTIVE_PALETTE
    ACTIVE_PALETTE = TILESET_PALETTE if name == "tileset" else PALETTE
    _NEAREST_CACHE.clear()


def nearest(colour):
    hit = _NEAREST_CACHE.get(colour)
    if hit is None:
        hit = min(ACTIVE_PALETTE, key=lambda p: distance2(colour, p))
        _NEAREST_CACHE[colour] = hit
    return hit


# ---------------------------------------------------------------------------
# 1. Magenta key-out
# ---------------------------------------------------------------------------

def detect_key_colour(img, fallback=KEY_COLOUR):
    """Find the actual background colour by sampling the border.

    Asking for #FF00FF does not get you #FF00FF. A model told to paint on flat
    magenta returns something in the neighbourhood — (219, 61, 132) in practice —
    and keying against the literal hex misses it by a hair and cuts nothing. So
    take the most common border colour instead, and only trust it if it really is
    magenta-ish: red and blue both clearly above green.
    """
    rgb = img.convert("RGB")
    w, h = rgb.size
    px = rgb.load()

    border = []
    for x in range(0, w, max(1, w // 128)):
        border.append(px[x, 0])
        border.append(px[x, h - 1])
    for y in range(0, h, max(1, h // 128)):
        border.append(px[0, y])
        border.append(px[w - 1, y])

    from collections import Counter
    candidate, count = Counter(border).most_common(1)[0]
    r, g, b = candidate

    is_magenta = r > g + 40 and b > g + 40
    dominates = count > len(border) * 0.5
    return candidate if (is_magenta and dominates) else fallback


def key_out(img, tolerance=72, key=None):
    """Drop the background, then unspill the fringe it leaves behind.

    Keying alone leaves a magenta-tinted halo one or two pixels wide where the
    subject was anti-aliased against the background. That halo is what makes
    keyed sprites read as cheap, so any pixel that survives with a magenta cast
    has its red and blue pulled down toward its green.
    """
    img = img.convert("RGBA")
    key = key or detect_key_colour(img)
    px = img.load()
    w, h = img.size

    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if distance2((r, g, b), key) < tolerance * tolerance:
                px[x, y] = (0, 0, 0, 0)
                continue
            if r > g and b > g:
                spill = min(r, b) - g
                if spill > 12:
                    px[x, y] = (max(0, r - spill), g, max(0, b - spill), a)
    return img


# ---------------------------------------------------------------------------
# 2. Palette enforcement
# ---------------------------------------------------------------------------

def apply_palette(img, strength):
    """strength 1.0 snaps to the palette; 0 < strength < 1 nudges toward it."""
    img = img.convert("RGBA")
    px = img.load()
    w, h = img.size

    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            tr, tg, tb = nearest((r, g, b))
            if strength >= 1.0:
                px[x, y] = (tr, tg, tb, a)
            else:
                px[x, y] = (
                    round(r + (tr - r) * strength),
                    round(g + (tg - g) * strength),
                    round(b + (tb - b) * strength),
                    a,
                )
    return img


# ---------------------------------------------------------------------------
# Border trimming
# ---------------------------------------------------------------------------

def trim_border(img, flatness=10, max_fraction=0.15):
    """Cut a painted frame or matte off the edges of an illustration.

    Image models add mounts and frames to anything that looks like a painting,
    however firmly the prompt says not to. A framed asset cannot be used as a
    full-bleed header, so any edge band that is close to a single flat colour
    gets trimmed. Bounded to `max_fraction` per side so a legitimately calm
    edge — an empty sky, a still sea — is never eaten.
    """
    rgb = img.convert("RGB")
    w, h = rgb.size
    px = rgb.load()

    def row_is_flat(y):
        first = px[0, y]
        return all(distance2(px[x, y], first) < flatness * flatness for x in range(0, w, 3))

    def col_is_flat(x):
        first = px[x, 0]
        return all(distance2(px[x, y], first) < flatness * flatness for y in range(0, h, 3))

    top, bottom, left, right = 0, h - 1, 0, w - 1
    limit_v, limit_h = int(h * max_fraction), int(w * max_fraction)

    while top < limit_v and row_is_flat(top):
        top += 1
    while bottom > h - 1 - limit_v and row_is_flat(bottom):
        bottom -= 1
    while left < limit_h and col_is_flat(left):
        left += 1
    while right > w - 1 - limit_h and col_is_flat(right):
        right -= 1

    if (top, left, right, bottom) == (0, 0, w - 1, h - 1):
        return img
    return img.crop((left, top, right + 1, bottom + 1))


def crop_fraction(img, top=0.0, bottom=0.0, left=0.0, right=0.0):
    """Shave a proportion off each edge — for cropping out a stray signature."""
    w, h = img.size
    box = (round(w * left), round(h * top), w - round(w * right), h - round(h * bottom))
    return img.crop(box)


# ---------------------------------------------------------------------------
# 3. Resize
# ---------------------------------------------------------------------------

def resize(img, size, pixel_art):
    """Resample, choosing the filter by direction rather than by style.

    Nearest-neighbour is right for *enlarging* pixel art and catastrophic for
    shrinking it: point-sampling a 1024px painting down to 32px picks one pixel
    in a thousand and returns confetti. Shrinking always averages, whatever the
    style; only enlargement keeps edges hard.

    Lanczos on straight alpha also pulls the colour of fully-transparent pixels —
    black, once keying has zeroed them — into the edge of the subject, which
    composites as a dark halo. Resampling in premultiplied space and undoing it
    afterwards keeps keyed edges clean.
    """
    if img.size == size:
        return img

    enlarging = size[0] >= img.width and size[1] >= img.height
    if pixel_art and enlarging:
        return img.resize(size, Image.NEAREST)

    premultiplied = Image.new("RGBA", img.size)
    src, dst = img.load(), premultiplied.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = src[x, y]
            dst[x, y] = (r * a // 255, g * a // 255, b * a // 255, a)

    scaled = premultiplied.resize(size, Image.LANCZOS)

    out = Image.new("RGBA", size)
    src, dst = scaled.load(), out.load()
    for y in range(size[1]):
        for x in range(size[0]):
            r, g, b, a = src[x, y]
            if a == 0:
                dst[x, y] = (0, 0, 0, 0)
            else:
                dst[x, y] = (min(255, r * 255 // a), min(255, g * 255 // a),
                             min(255, b * 255 // a), a)
    return out


# ---------------------------------------------------------------------------
# Atlas packing
# ---------------------------------------------------------------------------

def pack(directory, out_path, padding=1):
    """Pack every PNG in a directory into a grid atlas plus a frame manifest.

    A grid rather than a tight bin-pack: these are fixed-size sprites, so a grid
    wastes nothing and keeps the manifest trivial to read and to eyeball.
    """
    files = sorted(p for p in Path(directory).glob("*.png"))
    if not files:
        raise SystemExit(f"No PNGs in {directory}")

    images = [(p.stem, Image.open(p).convert("RGBA")) for p in files]
    cell_w = max(im.width for _, im in images)
    cell_h = max(im.height for _, im in images)

    columns = math.ceil(math.sqrt(len(images)))
    rows = math.ceil(len(images) / columns)

    atlas_w = columns * (cell_w + padding) + padding
    atlas_h = rows * (cell_h + padding) + padding
    atlas = Image.new("RGBA", (atlas_w, atlas_h), (0, 0, 0, 0))

    frames = {}
    for index, (name, im) in enumerate(images):
        col, row = index % columns, index // columns
        x = padding + col * (cell_w + padding)
        y = padding + row * (cell_h + padding)
        # Centre within the cell so mixed-size sprites stay aligned.
        ox = x + (cell_w - im.width) // 2
        oy = y + (cell_h - im.height) // 2
        atlas.paste(im, (ox, oy))
        frames[name] = {"x": ox, "y": oy, "w": im.width, "h": im.height}

    out_path = Path(out_path)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    atlas.save(out_path)

    manifest = out_path.with_suffix(".json")
    manifest.write_text(json.dumps(
        {"image": out_path.name, "cell": {"w": cell_w, "h": cell_h}, "frames": frames},
        indent=2, sort_keys=True,
    ) + "\n")

    print(f"packed {len(images)} sprites -> {out_path} ({atlas_w}x{atlas_h}) + {manifest.name}")


# ---------------------------------------------------------------------------

def pack_tileset(directory, out_path, order, tile_size=32, columns=4):
    """Pack named tiles into a strict grid, in a given order.

    A tileset is index-addressed rather than name-addressed, so the order is the
    contract: index 1 is the first name in the list. There is no padding, because
    the engine computes a tile's rect arithmetically.
    """
    directory = Path(directory)
    tiles = []
    for name in order:
        candidates = [directory / f"{name}.png", directory / f"{name}.jpg"]
        found = next((p for p in candidates if p.is_file()), None)
        if found is None:
            raise SystemExit(f"tileset is missing '{name}' in {directory}")
        image = Image.open(found).convert("RGBA")
        if image.size != (tile_size, tile_size):
            image = image.resize((tile_size, tile_size), Image.NEAREST)
        tiles.append(image)

    rows = math.ceil(len(tiles) / columns)
    sheet = Image.new("RGBA", (columns * tile_size, rows * tile_size), (0, 0, 0, 0))
    for index, image in enumerate(tiles):
        sheet.paste(image,
                    ((index % columns) * tile_size, (index // columns) * tile_size))

    out_path = Path(out_path)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path)
    print(f"packed {len(tiles)} tiles -> {out_path} ({sheet.width}x{sheet.height}), "
          f"index 1 = {order[0]}")


def cap_colours(img, limit):
    """Reduce a tile to its `limit` most-used colours.

    Measured on this pipeline: the resampler is not what makes pixel art look
    hard — the colour cap is. Going from 32 distinct colours to 15 doubles the
    apparent hard-edge fraction, and 15 to 8 doubles it again. A real Golden
    Sun 16x16 tile uses a median of eleven colours, which is why its tiles read
    as drawn rather than photographed.

    The palette snap has already happened, so this only decides which of those
    entries survive: keep the most-used, remap the rest to the nearest keeper.
    """
    img = img.convert("RGBA")
    px = img.load()
    w, h = img.size

    from collections import Counter
    counts = Counter()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 0:
                counts[(r, g, b)] += 1
    if len(counts) <= limit:
        return img

    keep = [colour for colour, _ in counts.most_common(limit)]
    remap = {}
    for colour in counts:
        remap[colour] = colour if colour in keep else min(
            keep, key=lambda k: distance2(colour, k))

    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            nr, ng, nb = remap[(r, g, b)]
            px[x, y] = (nr, ng, nb, a)
    return img


def make_seamless(img, band=0.18):
    """Blend opposite edges so the tile repeats without a visible grid.

    A terrain tile is generated as a standalone picture, so its left edge knows
    nothing about its right. Laid out twenty across that mismatch reads as a
    lattice over the whole map, which is the single thing that makes a
    hand-generated tileset look like a spreadsheet.

    The fix is the standard wrap blend: overlay the image on a copy of itself
    shifted by half, and cross-fade across a band at each seam. It runs at full
    generation resolution, before the downsample, so the blend has hundreds of
    pixels to work with rather than three.
    """
    img = img.convert("RGBA")
    w, h = img.size
    bw, bh = max(1, int(w * band)), max(1, int(h * band))
    src = img.load()

    out = img.copy()
    dst = out.load()

    # Horizontal seam: fade the left band into what currently sits past the
    # right edge, which after wrapping is what it will actually touch.
    for x in range(bw):
        t = 0.5 * (1 - math.cos(math.pi * (x / bw)))   # smootherstep-ish ramp
        partner = w - bw + x
        for y in range(h):
            a, b = src[x, y], src[partner, y]
            dst[x, y] = tuple(round(bv + (av - bv) * t) for av, bv in zip(a, b))

    mid = out.load()
    for y in range(bh):
        t = 0.5 * (1 - math.cos(math.pi * (y / bh)))
        partner = h - bh + y
        for x in range(w):
            a, b = mid[x, y], mid[x, partner]
            mid[x, y] = tuple(round(bv + (av - bv) * t) for av, bv in zip(a, b))

    return out


def recolour(img, target):
    """Keep a texture's grain, change its colour.

    Every pixel's brightness relative to the image mean is preserved and applied
    to the target colour, so shadow stays shadow and highlight stays highlight.

    This exists because the image API refused one prompt — a plain beach-sand
    texture — with IMAGE_RECITATION, deterministically, however it was reworded.
    Deriving that tile from the dirt tile's grain is what an artist would do
    anyway, and it makes terrain variants cheap: dry grass from grass, wet stone
    from stone, without a generation each.
    """
    img = img.convert("RGBA")
    px = img.load()
    w, h = img.size

    def luma(p):
        return W_R * p[0] + W_G * p[1] + W_B * p[2]

    total = count = 0
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                continue
            total += luma(px[x, y])
            count += 1
    if count == 0:
        return img
    mean = max(1.0, total / count)

    for y in range(h):
        for x in range(w):
            pixel = px[x, y]
            if pixel[3] == 0:
                continue
            ratio = luma(pixel) / mean
            px[x, y] = (min(255, max(0, round(target[0] * ratio))),
                        min(255, max(0, round(target[1] * ratio))),
                        min(255, max(0, round(target[2] * ratio))),
                        pixel[3])
    return img


def edge_mismatch(img):
    """Mean per-channel difference between opposite edges, 0-255.

    Low is seamless. Used by the tests and worth printing when a tile looks
    wrong on a map but fine on its own.
    """
    rgb = img.convert("RGB")
    w, h = rgb.size
    px = rgb.load()
    horizontal = sum(sum(abs(a - b) for a, b in zip(px[0, y], px[w - 1, y])) for y in range(h))
    vertical = sum(sum(abs(a - b) for a, b in zip(px[x, 0], px[x, h - 1])) for x in range(w))
    return (horizontal / (h * 3) + vertical / (w * 3)) / 2


def harden_alpha(img, threshold=128):
    """Snap alpha to fully on or fully off.

    Averaging a sprite down leaves soft edges, which is right for a painting and
    wrong for pixel art — a 32px sprite with a two-pixel translucent fringe reads
    as blurry no matter how crisp its colours are.
    """
    img = img.convert("RGBA")
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255) if a >= threshold else (0, 0, 0, 0)
    return img


def parse_size(text):
    m = re.fullmatch(r"(\d+)x(\d+)", text)
    if not m:
        raise SystemExit(f"--size must look like 512x512, got {text!r}")
    return int(m.group(1)), int(m.group(2))


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("source", nargs="?", help="Input PNG")
    ap.add_argument("--out", required=True)
    ap.add_argument("--size", help="Exact output size, e.g. 512x512")
    ap.add_argument("--key-out", action="store_true", help="Cut the magenta background")
    ap.add_argument("--palette", choices=("compass", "tileset"), default="compass",
                    help="Which ramp to snap or grade toward. 'tileset' adds the "
                         "earth and stone ramps a 32px ground tile needs.")
    ap.add_argument("--max-colours", type=int, default=None, metavar="N",
                    help="Cap a tile at its N most-used colours after the palette "
                         "snap. The measured lever for apparent pixel crispness; "
                         "Golden Sun tiles sit around 11.")
    ap.add_argument("--quantise", action="store_true",
                    help="Snap to the palette. Pixel art only — it posterises painterly work.")
    ap.add_argument("--grade", type=float, metavar="STRENGTH",
                    help="Nudge toward the palette by 0..1. Use ~0.35 for painterly art.")
    ap.add_argument("--recolour", metavar="HEX",
                    help="Keep the texture's grain but shift it to this colour")
    ap.add_argument("--seamless", action="store_true",
                    help="Wrap-blend the edges so a terrain tile repeats without a grid")
    ap.add_argument("--trim-border", action="store_true",
                    help="Cut a painted frame or matte off the edges")
    ap.add_argument("--crop", metavar="T,B,L,R", default=None,
                    help="Shave fractions off each edge, e.g. 0,0.04,0,0 to lose a signature")
    ap.add_argument("--pack", metavar="DIR", help="Pack a directory of PNGs into an atlas")
    ap.add_argument("--pack-tileset", metavar="DIR",
                    help="Pack named tiles into an index-addressed grid")
    ap.add_argument("--order", help="Comma-separated tile names; index 1 is the first")
    ap.add_argument("--tile-size", type=int, default=32)
    ap.add_argument("--columns", type=int, default=4)
    args = ap.parse_args()

    use_palette(args.palette)

    if args.pack:
        pack(args.pack, args.out)
        return

    if args.pack_tileset:
        if not args.order:
            raise SystemExit("--pack-tileset needs --order, since a tileset is addressed by index")
        pack_tileset(args.pack_tileset, args.out, args.order.split(","),
                     tile_size=args.tile_size, columns=args.columns)
        return

    if not args.source:
        raise SystemExit("Provide an input PNG, or use --pack")
    if args.quantise and args.grade is not None:
        raise SystemExit("--quantise and --grade are alternatives; pick one")

    img = Image.open(args.source).convert("RGBA")

    # Framing first: everything downstream should see only the real picture.
    if args.trim_border:
        img = trim_border(img)
    if args.crop:
        try:
            top, bottom, left, right = (float(v) for v in args.crop.split(","))
        except ValueError:
            raise SystemExit("--crop takes four fractions: TOP,BOTTOM,LEFT,RIGHT")
        img = crop_fraction(img, top, bottom, left, right)

    if args.key_out:
        img = key_out(img)

    if args.recolour:
        img = recolour(img, hex_to_rgb(args.recolour))

    # Before the downsample, while there are still pixels to blend with.
    if args.seamless:
        img = make_seamless(img)

    # Order matters for pixel art. Quantising at full size and then shrinking
    # re-averages the palette colours back off the palette; shrinking first and
    # then snapping gives flat, exact, readable pixels. Painterly art grades
    # first so the grade sees the full-resolution brushwork.
    if args.quantise:
        if args.size:
            img = resize(img, parse_size(args.size), pixel_art=True)
            img = harden_alpha(img)
        img = apply_palette(img, 1.0)
        if args.max_colours:
            img = cap_colours(img, args.max_colours)
    else:
        if args.grade is not None:
            if not 0.0 <= args.grade <= 1.0:
                raise SystemExit("--grade takes a strength between 0 and 1")
            img = apply_palette(img, args.grade)
        if args.size:
            img = resize(img, parse_size(args.size), pixel_art=False)

    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)

    if out.suffix.lower() in (".jpg", ".jpeg"):
        # Painterly full-bleed art carries no alpha, and a 1536x864 gouache PNG is
        # around 3 MB — twenty-one of those would put 60 MB of locations into the
        # app bundle. JPEG at this quality is visually indistinguishable here and
        # roughly a tenth the size. Anything that needs transparency stays PNG.
        img.convert("RGB").save(out, quality=88, optimize=True, progressive=True)
    else:
        img.save(out, optimize=True)

    print(f"wrote {out} ({img.width}x{img.height}, {out.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
