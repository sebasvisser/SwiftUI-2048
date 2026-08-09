#!/usr/bin/env python3
"""Compile ASCII map sources into the JSON the tilemap engine reads.

Hand-writing a 28x22 map as three flat arrays of integers is how you get a warp
one tile off and never find out. The source of truth is therefore a picture of
the map that a human can read and edit, and this turns it into JSON.

Each source is a .map file:

    id: harbour_town
    name: Harbour Town
    tileset: overworld
    spawn: 6,14
    ---
    <ascii grid>
    ---
    warp A -> olive_path 3,18
    zone g = encounter shore
    object t1 trainer t_kid at 9,11 sprite npc_kid

    python3 Tools/maps/build_maps.py
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCES = Path(__file__).resolve().parent

# glyph -> (ground tile, solid, decor tile)
#
# The index order is the contract with ORDER in Tools/art/pack_sprites.sh.
# Decor tiles are transparent cut-outs drawn over the ground, so a tree glyph
# picks whatever ground suits the place it stands in — that is why there are
# several tree glyphs rather than one. Baking the ground into the decor tile is
# what previously put a sand square under every tree standing on paving.
LEGEND = {
    # ground
    ".": (1,  False, 0),   # dirt path
    "'": (2,  False, 0),   # dirt, stonier variant
    ",": (3,  False, 0),   # paving
    ";": (4,  False, 0),   # paving, older and mossier
    "v": (5,  False, 0),   # short grass
    "d": (6,  False, 0),   # dry grass
    "g": (7,  False, 0),   # long grass (encounter zones live here)
    "s": (8,  False, 0),   # sand
    "b": (9,  False, 0),   # boardwalk
    "f": (10, False, 0),   # interior floorboards
    "F": (11, False, 0),   # interior flagstones
    # water
    "w": (12, True,  0),   # deep water
    "~": (13, False, 0),   # shallow water, wadeable
    # blocking
    "#": (14, True,  0),   # cliff
    "^": (15, True,  0),   # crag
    "=": (16, True,  0),   # interior wall
    "H": (17, True,  0),   # house roof
}

# Decor glyphs: (decor tile, solid). They carry no ground of their own and
# inherit it from their surroundings — a tree on a paved square stands on
# paving, the same tree on a beach stands on sand. Giving each decor glyph a
# fixed ground is what previously drew every bush on its own green rectangle in
# the middle of a plaza.
DECOR_LEGEND = {
    "T": (18, True),   # olive tree
    "Y": (19, True),   # cypress
    "R": (20, True),   # boulder
    "o": (21, False),  # bush, walk-through
    "*": (22, False),  # flowers
    "D": (23, False),  # doorway
    # Props — the furniture that makes a place read as lived in. Klamath is a
    # cattle pen because of its fence posts, not despite them.
    "|": (24, True),   # fence
    "P": (25, True),   # amphora, searchable
    "B": (26, True),   # barrel/crate, searchable
    "C": (27, True),   # cart
    "W": (28, True),   # well
    "S": (29, True),   # rubble pile
    "+": (30, True),   # campfire ring
    "u": (31, False),  # scrub tuft, walk-through
    "x": (32, False),  # debris, walk-through
}


def parse(path):
    text = path.read_text()
    chunks = text.split("\n---\n")
    if len(chunks) < 2:
        raise SystemExit(f"{path.name}: expected a header and a grid separated by ---")

    header = {}
    for line in chunks[0].strip().splitlines():
        if not line.strip() or line.strip().startswith("#"):
            continue
        key, _, value = line.partition(":")
        header[key.strip()] = value.strip()

    grid = [row for row in chunks[1].split("\n") if row.strip()]
    directives = chunks[2].strip().splitlines() if len(chunks) > 2 else []
    return header, grid, directives


def build(path, known_ids):
    header, grid, directives = parse(path)
    height = len(grid)
    width = max(len(row) for row in grid)
    grid = [row.ljust(width, "#") for row in grid]

    def inherited_ground(x, y):
        """The ground a decoration is standing on.

        Nearest plain ground glyph, searched in rings outward, so a tree in the
        middle of a copse still finds the surface the copse sits on. Falls back
        to dirt in the pathological case of a map made entirely of trees.
        """
        for radius in range(1, max(width, height)):
            for dy in range(-radius, radius + 1):
                for dx in range(-radius, radius + 1):
                    if max(abs(dx), abs(dy)) != radius:
                        continue
                    nx, ny = x + dx, y + dy
                    if 0 <= ny < len(grid) and 0 <= nx < len(grid[ny]):
                        neighbour = grid[ny][nx]
                        if neighbour in LEGEND:
                            return LEGEND[neighbour][0]
        return 1

    ground, decor, collision = [], [], []
    zone_cells = {}

    for y, row in enumerate(grid):
        for x, glyph in enumerate(row):
            if glyph in LEGEND:
                tile, solid, dec = LEGEND[glyph]
            elif glyph in DECOR_LEGEND:
                dec, solid = DECOR_LEGEND[glyph]
                tile = inherited_ground(x, y)
            else:
                raise SystemExit(f"{path.name}: unknown glyph {glyph!r} at ({x}, {y})")
            ground.append(tile)
            decor.append(dec)
            collision.append(solid)
            zone_cells.setdefault(glyph, []).append((x, y))

    warps, zones, objects = [], [], []
    looks, finds = [], []

    for line in directives:
        line = line.strip()
        if not line or line.startswith("#"):
            continue

        m = re.match(r"warp\s+(\d+),(\d+)\s*->\s*(\S+)\s+(\d+),(\d+)(?:\s+requires\s+(\S+))?$", line)
        if m:
            x, y, to, tx, ty, req = m.groups()
            warp = {"x": int(x), "y": int(y), "to": to, "tx": int(tx), "ty": int(ty)}
            if req:
                warp["requires"] = req
            warps.append(warp)
            continue

        m = re.match(r"zone\s+(\S)\s*=\s*(encounter|trigger)\s+(\S+)$", line)
        if m:
            glyph, kind, key = m.groups()
            # Every cell of that glyph becomes a 1x1 zone. Simpler than asking an
            # author to describe rectangles, and the engine does not care.
            for (x, y) in zone_cells.get(glyph, []):
                zones.append({"kind": kind, "key": key, "x": x, "y": y, "w": 1, "h": 1})
            continue

        # `script` may be a bare id or a quoted string — a sign's text is its
        # script, and sign text has spaces in it.
        m = re.match(r'object\s+(\S+)\s+(\S+)\s+("(?:[^"\\]|\\.)*"|\S+)\s+at\s+(\d+),(\d+)'
                     r'(?:\s+sprite\s+(\S+))?(?:\s+solid\s+(true|false))?'
                     r'(?:\s+requires\s+(\S+))?$', line)
        if m:
            oid, kind, script, x, y, sprite, solid, req = m.groups()
            if script.startswith('"'):
                script = script[1:-1].replace('\\"', '"').replace("\\n", "\n")
            obj = {"id": oid, "kind": kind, "script": script,
                   "x": int(x), "y": int(y)}
            if sprite:
                obj["sprite"] = sprite
            if solid is not None:
                obj["solid"] = solid == "true"
            if req:
                obj["requires"] = req
            objects.append(obj)
            continue

        m = re.match(r'look\s+(\d+),(\d+)\s+("(?:[^"\\]|\\.)*")$', line)
        if m:
            x, y, text = m.groups()
            looks.append({"x": int(x), "y": int(y),
                          "text": text[1:-1].replace('\\"', '"').replace("\\n", "\n")})
            continue

        m = re.match(r'find\s+(\d+),(\d+)\s+("(?:[^"\\]|\\.)*")(?:\s+sets\s+(\S+))?$', line)
        if m:
            x, y, text, flag = m.groups()
            entry = {"x": int(x), "y": int(y),
                     "text": text[1:-1].replace('\\"', '"').replace("\\n", "\n")}
            if flag:
                entry["sets"] = flag
            finds.append(entry)
            continue

        raise SystemExit(f"{path.name}: cannot parse directive {line!r}")

    spawn = None
    if "spawn" in header:
        sx, sy = header["spawn"].split(",")
        spawn = {"x": int(sx), "y": int(sy)}

    return {
        "id": header["id"],
        "name": header.get("name", header["id"]),
        "width": width,
        "height": height,
        "tileset": header.get("tileset", "overworld"),
        "palette": header.get("palette"),
        "interior": header.get("interior", "").lower() == "true" or None,
        "spawn": spawn,
        "ground": ground,
        "decor": decor,
        "collision": collision,
        "warps": warps,
        "zones": zones,
        "objects": objects,
        "looks": looks,
        "finds": finds,
        "enterText": header.get("enter"),
    }


def main():
    group = sys.argv[1] if len(sys.argv) > 1 else "thalassa"
    source_dir = SOURCES / group
    out_dir = ROOT / "SwiftUI2048" / "Resources" / "Maps" / group.capitalize()
    out_dir.mkdir(parents=True, exist_ok=True)

    sources = sorted(source_dir.glob("*.map"))
    if not sources:
        raise SystemExit(f"no .map files in {source_dir}")

    maps = [build(p, set()) for p in sources]
    known = {m["id"] for m in maps}

    problems = []
    for m in maps:
        for warp in m["warps"]:
            if warp["to"] not in known:
                problems.append(f"{m['id']}: warp to unknown map '{warp['to']}'")
            index = warp["y"] * m["width"] + warp["x"]
            if index >= len(m["collision"]) or m["collision"][index]:
                problems.append(f"{m['id']}: warp at ({warp['x']}, {warp['y']}) is on a solid tile")
        if m["spawn"]:
            index = m["spawn"]["y"] * m["width"] + m["spawn"]["x"]
            if m["collision"][index]:
                problems.append(f"{m['id']}: spawn is inside a wall")

    # A warp with no partner is a one-way door, which is nearly always a typo.
    pairs = {(m["id"], w["to"]) for m in maps for w in m["warps"]}
    for a, b in sorted(pairs):
        if (b, a) not in pairs:
            problems.append(f"{a} -> {b} has no return warp")

    for m in maps:
        (out_dir / f"{m['id']}.json").write_text(json.dumps(m, indent=1) + "\n")
        print(f"  {m['id']}: {m['width']}x{m['height']}, "
              f"{len(m['warps'])} warps, {len(m['zones'])} zone cells, {len(m['objects'])} objects")

    if problems:
        print("\nPROBLEMS")
        for p in problems:
            print("  !", p)
        raise SystemExit(1)
    print(f"\n{len(maps)} maps -> {out_dir.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
