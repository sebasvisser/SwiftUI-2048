#!/usr/bin/env python3
"""A pixel-art tile forge.

Generated tiles are independent images, and independent images never become a
tileset. They disagree about light, they disagree about texture density, they
cannot blend into one another, and no amount of prompting fixes it because
each one is drawn without knowledge of its neighbours. What a tileset needs is
the opposite of generation: one set of rules applied everywhere.

So this draws them. Every tile in Sunstone's terrain comes out of here, from a
hand-authored five-step ramp per material, textured with ordered dithering and
a handful of deliberate motifs, and — the part that matters most — every
boundary between two materials is drawn as a real edge, chosen at draw time
from the eight neighbours around it.

    python3 Tools/art/tileforge.py            # forge everything
    python3 Tools/art/tileforge.py --sheet    # plus a review contact sheet

What it produces:

  tiles/            the indexed terrain tiles, several variants of each
  edges/            256 edge masks per material pair, indexed by neighbourhood
  forge.json        what the engine needs to address the above

Nothing here is random at runtime. Every pixel is a pure function of (material,
variant, x, y), so a tile looks the same today as it did yesterday and a test
can assert on it.
"""

import argparse
import json
import math
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "Tools/art/src/sunstone_forge"

TILE = 32

# --------------------------------------------------------------------------
# Colour
# --------------------------------------------------------------------------
#
# Five steps per material, darkest first. Five is what a 16-bit era artist
# actually had per surface: two shadow, a body, two light. Fewer reads as
# flat, more reads as a photograph, and the GBA's own tiles measure at a
# median of eleven colours across a whole tile including its motifs.

RAMPS = {
    "earth":      ["#6B523C", "#8A6B4E", "#A98A66", "#C6A883", "#DEC5A0"],
    "earth_worn": ["#5E4634", "#7A5E45", "#98795A", "#B39775", "#CBB18E"],
    "grass":      ["#22301A", "#3A5226", "#4A6B28", "#6B8F3C", "#92B85A"],
    "grass_dry":  ["#5E5A24", "#7E7A2E", "#A39A44", "#C0B45E", "#D8CC84"],
    "grass_long": ["#1B2714", "#2E4420", "#3E5C23", "#587C33", "#79A24C"],
    "sand":       ["#B8A489", "#D2C0A2", "#E8DCC2", "#F2E9D4", "#F9F3E4"],
    "paving":     ["#5E666E", "#7C858E", "#9AA3AB", "#B8C0C6", "#D6DCE0"],
    "paving_old": ["#4F5A54", "#6C7770", "#89948C", "#A6B0A8", "#C3CBC4"],
    "flagstone":  ["#6B7178", "#89909A", "#A7AEB8", "#C5CBD3", "#E2E6EA"],
    "wood":       ["#4A382A", "#6B523C", "#8A6B4E", "#A98A66", "#C6A883"],
    "wood_warm":  ["#5A3A20", "#7C5430", "#9C6F45", "#B98C5E", "#D2A87C"],
    "water":      ["#0D2D42", "#1B4965", "#2D6A8F", "#3E86AD", "#5AA6C9"],
    "shallow":    ["#2D6A8F", "#48CAE4", "#6AD8F0", "#9BE6F5", "#CAF0F8"],
    "rock":       ["#43494F", "#5E666E", "#7C858E", "#9AA3AB", "#B8C0C6"],
    "rock_warm":  ["#5A4A3C", "#77655220", "#948171", "#B09D8C", "#CBBAA9"],
    "roof":       ["#7A3418", "#A04820", "#C45B28", "#D95B43", "#E07848"],
    "plaster":    ["#8B8378", "#ADA79C", "#CBC6BC", "#E2DED6", "#F2EFE9"],
}


def rgb(h):
    h = h.lstrip("#")[:6]
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


RAMP = {name: [rgb(c) for c in cols] for name, cols in RAMPS.items()}

# --------------------------------------------------------------------------
# Deterministic noise and ordered dithering
# --------------------------------------------------------------------------

BAYER8 = [
    [0, 32, 8, 40, 2, 34, 10, 42], [48, 16, 56, 24, 50, 18, 58, 26],
    [12, 44, 4, 36, 14, 46, 6, 38], [60, 28, 52, 20, 62, 30, 54, 22],
    [3, 35, 11, 43, 1, 33, 9, 41], [51, 19, 59, 27, 49, 17, 57, 25],
    [15, 47, 7, 39, 13, 45, 5, 37], [63, 31, 55, 23, 61, 29, 53, 21],
]


def hash2(x, y, seed=0):
    """A stable 0..1 hash of a point. The whole forge's only source of
    variation, so that everything it draws is reproducible."""
    h = (x * 374761393 + y * 668265263 + seed * 1442695040888963407) & 0xFFFFFFFF
    h = (h ^ (h >> 13)) * 1274126177 & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0


def value_noise(x, y, scale, seed=0):
    """Smooth noise by bilinear interpolation of the point hash. Coarse and
    cheap, which is exactly right at this size — a 32px tile has no room for
    anything subtler."""
    fx, fy = x / scale, y / scale
    x0, y0 = math.floor(fx), math.floor(fy)
    tx, ty = fx - x0, fy - y0
    tx = tx * tx * (3 - 2 * tx)
    ty = ty * ty * (3 - 2 * ty)
    a = hash2(x0, y0, seed); b = hash2(x0 + 1, y0, seed)
    c = hash2(x0, y0 + 1, seed); d = hash2(x0 + 1, y0 + 1, seed)
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def dither_pick(ramp, level, x, y):
    """Choose a ramp step for a continuous level, dithering between the two
    nearest steps with an ordered matrix. This is what gives a GBA gradient
    its characteristic weave instead of a smooth blur."""
    level = min(0.9999, max(0.0, level))
    span = level * (len(ramp) - 1)
    low = int(span)
    frac = span - low
    threshold = BAYER8[y % 8][x % 8] / 64.0
    step = low + (1 if frac > threshold else 0)
    return ramp[min(len(ramp) - 1, step)]


# --------------------------------------------------------------------------
# Materials
# --------------------------------------------------------------------------
#
# Each painter fills one 32x32 tile. They take the tile's own coordinates so
# that a material tiles seamlessly with itself: every lookup is modulo the
# tile, and every motif that would cross an edge is drawn wrapped.

def paint_earth(px, ramp, seed, worn=False):
    for y in range(TILE):
        for x in range(TILE):
            n = value_noise(x, y, 9, seed) * 0.55 + value_noise(x, y, 3.5, seed + 7) * 0.45
            px[x, y] = dither_pick(ramp, 0.34 + n * 0.36, x, y)
    # Pebbles: a few two-by-two stones, placed on a coarse lattice so they
    # never clump and never sit on the seam.
    for cell in range(6):
        h = hash2(cell, seed, 91)
        if h > 0.55:
            cx = 3 + int(hash2(cell, seed, 12) * (TILE - 8))
            cy = 3 + int(hash2(cell, seed, 34) * (TILE - 8))
            shade = ramp[1] if h > 0.8 else ramp[0]
            for dy in range(2):
                for dx in range(2):
                    px[cx + dx, cy + dy] = shade
            px[cx, cy] = ramp[2]


def paint_grass(px, ramp, seed, blades=True,長=False):
    for y in range(TILE):
        for x in range(TILE):
            n = value_noise(x, y, 7, seed) * 0.6 + value_noise(x, y, 2.5, seed + 3) * 0.4
            px[x, y] = dither_pick(ramp, 0.30 + n * 0.42, x, y)
    if not blades:
        return
    # Blades: short vertical strokes of the darkest step, two or three pixels
    # tall. They are what stops grass reading as green paint.
    count = 14 if 長 else 9
    for i in range(count):
        bx = int(hash2(i, seed, 51) * TILE)
        by = int(hash2(i, seed, 77) * TILE)
        height = 3 if 長 else 2
        for k in range(height):
            px[bx % TILE, (by + k) % TILE] = ramp[0]
        px[bx % TILE, (by - 1) % TILE] = ramp[1]


def paint_sand(px, ramp, seed):
    for y in range(TILE):
        for x in range(TILE):
            # Ripples: a slow sine across the tile, wrapped so it tiles.
            ripple = math.sin((x + y * 0.35) * math.pi * 2 / TILE * 2) * 0.06
            n = value_noise(x, y, 11, seed) * 0.5
            px[x, y] = dither_pick(ramp, 0.45 + n * 0.3 + ripple, x, y)


def paint_slabs(px, ramp, seed, cols=2, rows=2, mortar=0):
    """Cut stone: slabs with mortar joins, each slab its own faint tone so the
    surface has variety without noise."""
    w, h = TILE // cols, TILE // rows
    for y in range(TILE):
        for x in range(TILE):
            sx, sy = x // w, y // h
            tone = 0.42 + hash2(sx, sy, seed) * 0.30
            grain = value_noise(x, y, 6, seed + sx * 13 + sy * 29) * 0.12
            px[x, y] = dither_pick(ramp, tone + grain, x, y)
    for y in range(TILE):
        for x in range(TILE):
            if x % w == 0 or y % h == 0:
                px[x, y] = ramp[mortar]
            # A lit lip below and right of each join sells the slab's depth.
            elif x % w == 1 or y % h == 1:
                if hash2(x, y, seed + 5) > 0.35:
                    px[x, y] = ramp[4]


def paint_planks(px, ramp, seed, plank=8, vertical=False):
    for y in range(TILE):
        for x in range(TILE):
            along, across = (y, x) if vertical else (x, y)
            board = across // plank
            tone = 0.38 + hash2(board, 0, seed) * 0.26
            grain = value_noise(along, across * 3, 10, seed + board * 17) * 0.16
            px[x, y] = dither_pick(ramp, tone + grain, x, y)
            if across % plank == 0:
                px[x, y] = ramp[0]
            elif across % plank == 1:
                px[x, y] = ramp[4] if hash2(along, board, seed) > 0.5 else ramp[3]


def paint_water(px, ramp, seed, phase=0.0, sparkle=True):
    for y in range(TILE):
        for x in range(TILE):
            wave = math.sin((y / TILE * 2 + x / TILE) * math.pi * 2 + phase) * 0.10
            n = value_noise(x, y, 8, seed) * 0.30
            px[x, y] = dither_pick(ramp, 0.34 + n + wave, x, y)
    if not sparkle:
        return
    for i in range(5):
        sx = int(hash2(i, seed, 5) * TILE)
        sy = int(hash2(i, seed, 9) * TILE)
        if math.sin(phase + i) > 0.1:
            px[sx, sy] = ramp[4]
            px[(sx + 1) % TILE, sy] = ramp[4]


def paint_face(px, ramp, seed, top_band=7, strata=True):
    """A standing surface drawn in front elevation: a lit cap along the top,
    then the face falling into shadow. This is how a 2D role-playing game
    fakes height, and the contrast between cap and face is the whole trick."""
    for y in range(TILE):
        for x in range(TILE):
            if y < top_band:
                # The cap catches the light and is the ground's own material.
                t = y / max(1, top_band)
                n = value_noise(x, y, 6, seed) * 0.18
                px[x, y] = dither_pick(ramp, 0.72 - t * 0.18 + n, x, y)
            else:
                depth = (y - top_band) / max(1, TILE - top_band)
                n = value_noise(x, y * 2, 7, seed + 3) * 0.20
                px[x, y] = dither_pick(ramp, 0.46 - depth * 0.26 + n, x, y)
        # The lip where cap meets face: one dark line, always.
        if y == top_band:
            for x in range(TILE):
                px[x, y] = ramp[0]
    if not strata:
        return
    # Vertical fissures down the face, so the rock has structure.
    for i in range(4):
        fx = int(hash2(i, seed, 41) * TILE)
        start = top_band + 2 + int(hash2(i, seed, 43) * 6)
        for y in range(start, TILE):
            if hash2(fx, y, seed) > 0.25:
                px[fx % TILE, y] = ramp[0]
                if fx + 1 < TILE:
                    px[(fx + 1) % TILE, y] = ramp[1]


def paint_roof(px, ramp, seed, row=7):
    """Barrel tiles: rows of clay half-pipes, each with a lit crown and a
    shadow beneath the course above it."""
    for y in range(TILE):
        for x in range(TILE):
            within = y % row
            t = within / row
            # A half-pipe is bright at its crown and dark in its channel.
            curve = math.sin((x % 8) / 8 * math.pi)
            level = 0.30 + curve * 0.34 + (1 - t) * 0.14
            n = value_noise(x, y, 9, seed) * 0.10
            px[x, y] = dither_pick(ramp, level + n, x, y)
            if within == 0:
                px[x, y] = ramp[0]
            elif within == 1:
                px[x, y] = ramp[4] if curve > 0.55 else ramp[2]


def paint_plaster(px, ramp, seed, top_band=6):
    paint_face(px, ramp, seed, top_band=top_band, strata=False)
    # Courses showing faintly through the render.
    for y in range(top_band + 6, TILE, 9):
        for x in range(TILE):
            if hash2(x, y, seed + 2) > 0.4:
                px[x, y] = ramp[1]


# --------------------------------------------------------------------------
# The tile table
# --------------------------------------------------------------------------
#
# index -> (name, painter, ramp, kwargs). Indices 1..17 are the ground and
# block materials in LEGEND order; the map compiler's contract is unchanged.

def tile_table():
    return [
        (1,  "dirt",         paint_earth,   "earth",      {}),
        (2,  "dirt_stony",   paint_earth,   "earth_worn", {"worn": True}),
        (3,  "paving",       paint_slabs,   "paving",     {"cols": 2, "rows": 2}),
        (4,  "paving_old",   paint_slabs,   "paving_old", {"cols": 2, "rows": 3}),
        (5,  "grass_short",  paint_grass,   "grass",      {}),
        (6,  "grass_dry",    paint_grass,   "grass_dry",  {}),
        (7,  "grass_long",   paint_grass,   "grass_long", {"長": True}),
        (8,  "sand",         paint_sand,    "sand",       {}),
        (9,  "boardwalk",    paint_planks,  "wood",       {"plank": 8}),
        (10, "floorboards",  paint_planks,  "wood_warm",  {"plank": 6, "vertical": True}),
        (11, "flagstones",   paint_slabs,   "flagstone",  {"cols": 1, "rows": 2}),
        (12, "water_deep",   paint_water,   "water",      {}),
        (13, "water_shallow", paint_water,  "shallow",    {}),
        (14, "cliff",        paint_face,    "rock",       {"top_band": 8}),
        (15, "crag",         paint_face,    "rock_warm",  {"top_band": 5}),
        (16, "wall_interior", paint_plaster, "plaster",   {}),
        (17, "roof",         paint_roof,    "roof",       {}),
    ]


def forge_tile(painter, ramp_name, seed, kwargs):
    image = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 255))
    px = image.load()
    painter(px, RAMP[ramp_name], seed, **kwargs)
    return image


# --------------------------------------------------------------------------
# Edges
# --------------------------------------------------------------------------
#
# The single biggest tell that a tileset was assembled rather than drawn is
# two materials meeting at a straight line. Real ones interlock.
#
# For every one of the 256 arrangements of eight neighbours, this draws the
# material's own coverage over the tile: full in the middle, eaten away toward
# any side or corner where the material is absent, along an irregular boundary.
# The engine picks the right one by reading its neighbours, so a map needs no
# edge data at all.

NEIGHBOURS = [(0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1)]


def coverage(mask, x, y, seed):
    """How deep into this tile the material reaches at (x, y).

    Positive means covered. The boundary wobbles by a noise field so the seam
    between two materials never reads as a ruled line.
    """
    fx = (x + 0.5) / TILE
    fy = (y + 0.5) / TILE
    depth = 1.0

    wobble = (value_noise(x, y, 6.5, seed) - 0.5) * 0.22

    for bit, (dx, dy) in enumerate(NEIGHBOURS):
        if mask & (1 << bit):
            continue                      # neighbour shares this material
        if dx and dy:
            # A diagonal only bites the corner, and only when both of its
            # cardinals are present — otherwise the sides already removed it.
            side_a = mask & (1 << NEIGHBOURS.index((dx, 0)))
            side_b = mask & (1 << NEIGHBOURS.index((0, dy)))
            if not (side_a and side_b):
                continue
            cx = 0.0 if dx < 0 else 1.0
            cy = 0.0 if dy < 0 else 1.0
            d = math.hypot(fx - cx, fy - cy)
            depth = min(depth, d / 0.34 - 0.15)
        else:
            if dx:
                d = fx if dx < 0 else 1.0 - fx
            else:
                d = fy if dy < 0 else 1.0 - fy
            depth = min(depth, d / 0.30 - 0.12)

    return depth + wobble


def forge_edge(mask, painter, ramp_name, seed, kwargs):
    """The material, cut to its coverage for this neighbourhood, with a rim of
    its darkest step so the edge reads as a lip rather than a fade."""
    body = forge_tile(painter, ramp_name, seed, kwargs)
    body_px = body.load()
    ramp = RAMP[ramp_name]

    out = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 0))
    out_px = out.load()

    for y in range(TILE):
        for x in range(TILE):
            d = coverage(mask, x, y, seed)
            if d <= 0:
                continue
            if d < 0.14:
                out_px[x, y] = (*ramp[0], 255)          # the rim
            elif d < 0.24:
                out_px[x, y] = (*ramp[1], 255)          # its shadow inward
            else:
                out_px[x, y] = body_px[x, y]
    return out


# Which materials are drawn as an edge layer, and what lies beneath them.
# Grass over earth is the classic; sand meets water; paving is laid onto dirt.
EDGE_LAYERS = [
    ("grass_short", 5, paint_grass, "grass", {}),
    ("grass_long", 7, paint_grass, "grass_long", {"長": True}),
    ("grass_dry", 6, paint_grass, "grass_dry", {}),
    ("sand", 8, paint_sand, "sand", {}),
    ("paving", 3, paint_slabs, "paving", {"cols": 2, "rows": 2}),
    ("water_shallow", 13, paint_water, "shallow", {}),
]



# --------------------------------------------------------------------------
# Structures
# --------------------------------------------------------------------------
#
# A building drawn as one flat roof tile is the other half of the assembled
# look. Real ones have a wall you can see, an eave that oversails it, and a
# shadow cast onto the ground below. These are drawn as edge-style overlays so
# a roof knows where its own outline is.

def paint_roof_edge(px, ramp, seed, mask, wall_ramp):
    """Roof cut to its neighbours, with an eave along every open side and a
    wall face hanging below the southern one."""
    body = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 255))
    bp = body.load()
    paint_roof(bp, ramp, seed)

    south_open = not (mask & (1 << 4))
    for y in range(TILE):
        for x in range(TILE):
            d = coverage(mask, x, y, seed)
            if d <= 0:
                px[x, y] = (0, 0, 0, 0)
                continue
            if d < 0.10:
                px[x, y] = (*ramp[0], 255)              # the eave's shadow line
            elif d < 0.19:
                px[x, y] = (*ramp[4], 255)              # the lit eave itself
            else:
                px[x, y] = bp[x, y]

    if not south_open:
        return
    # The wall: the bottom of the tile becomes plastered face in shadow, with
    # the eave's own shadow falling across the top of it.
    wall_top = TILE - 11
    for y in range(wall_top, TILE):
        for x in range(TILE):
            if coverage(mask | (1 << 4), x, y, seed) <= 0:
                continue
            depth = (y - wall_top) / (TILE - wall_top)
            n = value_noise(x, y, 7, seed + 11) * 0.12
            level = 0.62 - depth * 0.22 + n
            px[x, y] = (*dither_pick(wall_ramp, level, x, y), 255)
        if y == wall_top:
            for x in range(TILE):
                if coverage(mask | (1 << 4), x, y, seed) > 0:
                    px[x, y] = (*wall_ramp[0], 255)


def forge_roof_edges(seed):
    sheet = Image.new("RGBA", (16 * TILE, 16 * TILE), (0, 0, 0, 0))
    for mask in range(256):
        tile = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 0))
        paint_roof_edge(tile.load(), RAMP["roof"], seed, mask, RAMP["plaster"])
        sheet.paste(tile, ((mask % 16) * TILE, (mask // 16) * TILE))
    return sheet


def forge_water_frames(index, ramp_name, seed, frames=4):
    """Water that moves. One tile per phase of the wave; the engine cycles
    them on the clock it already runs."""
    out = []
    for f in range(frames):
        image = Image.new("RGBA", (TILE, TILE), (0, 0, 0, 255))
        paint_water(image.load(), RAMP[ramp_name], seed,
                    phase=f / frames * math.pi * 2)
        out.append(image)
    return out


# --------------------------------------------------------------------------
# Output
# --------------------------------------------------------------------------

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--sheet", action="store_true", help="write a review contact sheet")
    parser.add_argument("--variants", type=int, default=3)
    args = parser.parse_args()

    (OUT / "tiles").mkdir(parents=True, exist_ok=True)
    (OUT / "edges").mkdir(parents=True, exist_ok=True)

    manifest = {"tile": TILE, "base": {}, "variants": {}, "edges": {}}

    for index, name, painter, ramp_name, kwargs in tile_table():
        for v in range(args.variants):
            image = forge_tile(painter, ramp_name, 1000 + index * 37 + v, kwargs)
            suffix = "" if v == 0 else f"_v{v}"
            image.save(OUT / "tiles" / f"{index:02d}_{name}{suffix}.png")
        manifest["base"][str(index)] = name

    # Edge sets: 256 arrangements each, packed 16 x 16 into one sheet so the
    # engine can address them arithmetically, exactly like the tileset.
    for name, index, painter, ramp_name, kwargs in EDGE_LAYERS:
        sheet = Image.new("RGBA", (16 * TILE, 16 * TILE), (0, 0, 0, 0))
        for mask in range(256):
            edge = forge_edge(mask, painter, ramp_name, 2000 + index, kwargs)
            sheet.paste(edge, ((mask % 16) * TILE, (mask // 16) * TILE))
        sheet.save(OUT / "edges" / f"edge_{index:02d}_{name}.png")
        manifest["edges"][str(index)] = f"edge_{index:02d}_{name}"

    # The roof is an edge layer too, with a wall below its open south side.
    forge_roof_edges(2500).save(OUT / "edges" / "edge_17_roof.png")
    manifest["edges"]["17"] = "edge_17_roof"

    # Water, animated.
    manifest["animated"] = {}
    for index, ramp_name in ((12, "water"), (13, "shallow")):
        frames = forge_water_frames(index, ramp_name, 3000 + index)
        names = []
        for f, image in enumerate(frames):
            name = f"{index:02d}_water_f{f}"
            image.save(OUT / "tiles" / f"{name}.png")
            names.append(name)
        manifest["animated"][str(index)] = names

    (OUT / "forge.json").write_text(json.dumps(manifest, indent=1) + "\n")

    total = len(list((OUT / "tiles").glob("*.png")))
    print(f"forged {total} tiles and {len(EDGE_LAYERS)} edge sets "
          f"({len(EDGE_LAYERS) * 256} masks)")

    if args.sheet:
        files = sorted((OUT / "tiles").glob("*.png"))
        scale, cols = 4, 9
        rows = (len(files) + cols - 1) // cols
        contact = Image.new("RGBA", (cols * TILE * scale, rows * TILE * scale),
                            (26, 26, 30, 255))
        for i, f in enumerate(files):
            im = Image.open(f).convert("RGBA").resize((TILE * scale, TILE * scale),
                                                      Image.NEAREST)
            contact.paste(im, ((i % cols) * TILE * scale, (i // cols) * TILE * scale), im)
        path = ROOT / "build/renders/forge_tiles.png"
        path.parent.mkdir(parents=True, exist_ok=True)
        contact.save(path)
        print(f"contact sheet -> {path}")


if __name__ == "__main__":
    main()
