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
LEGEND = {
    ".": (1,  False, 0),   # dirt path
    ",": (2,  False, 0),   # paving
    "g": (3,  False, 0),   # long grass (encounter)
    "s": (4,  False, 0),   # sand
    "w": (5,  True,  0),   # water
    "#": (6,  True,  0),   # wall / cliff
    "T": (1,  True,  7),   # tree
    "R": (1,  True,  8),   # rock
    "H": (2,  True,  9),   # house wall
    "D": (2,  False, 10),  # doorway
    "f": (11, False, 0),   # floor (interior)
    "=": (12, True,  0),   # interior wall
    "~": (13, False, 0),   # shallow water
    "^": (14, True,  0),   # crag
    "b": (15, False, 0),   # boardwalk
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

    ground, decor, collision = [], [], []
    zone_cells = {}

    for y, row in enumerate(grid):
        for x, glyph in enumerate(row):
            if glyph not in LEGEND:
                raise SystemExit(f"{path.name}: unknown glyph {glyph!r} at ({x}, {y})")
            tile, solid, dec = LEGEND[glyph]
            ground.append(tile)
            decor.append(dec)
            collision.append(solid)
            zone_cells.setdefault(glyph, []).append((x, y))

    warps, zones, objects = [], [], []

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
                script = script[1:-1].replace('\\"', '"')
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
        "spawn": spawn,
        "ground": ground,
        "decor": decor,
        "collision": collision,
        "warps": warps,
        "zones": zones,
        "objects": objects,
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
