#!/usr/bin/env python3
"""Author and compile the walkable ground of Thalassa's painted scenes.

A scene is a 1536x864 painting. Walking on it needs three things the painting
cannot tell us by itself: where the ground is, how far away each part of it
is, and where the character may not go. So each scene carries a walk grid:

    48 x 27 cells (32px each), authored as an ASCII picture:
        '.' walkable ground
        '#' not ground

and two scalars, `nearScale` and `farScale`, which size the character at the
bottom and top of the walkable band. Depth is conveyed by that scale rather
than by sorting the character against painted scenery, which is the classic
pre-rendered-background trick and the reason this needs no cut-out art.

    python3 Tools/scenes/build_walk.py --draft     # flood-fill a first pass
    python3 Tools/scenes/build_walk.py --preview   # overlay PNGs to check by eye
    python3 Tools/scenes/build_walk.py             # compile into the content
"""

import argparse
import json
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / "SwiftUI2048/Resources/thalassa_content.json"
ART = ROOT / "SwiftUI2048/Resources/Art/backdrops"
SOURCES = Path(__file__).resolve().parent / "walk"
PREVIEW = ROOT / "build" / "walk_preview"

COLUMNS, ROWS = 48, 27
CELL = 32


def load_scenes():
    """(island_id, scene_id, art) for every scene in the chart."""
    content = json.loads(CONTENT.read_text())
    out = []
    for island in content["chart"]["islands"]:
        for scene in island.get("scenes", []):
            out.append((island["id"], scene["id"], scene["art"]))
    return content, out


def draft(art_name):
    """A first-pass walkmesh: flood-fill the ground from the bottom edge.

    Ground in these paintings is a broad, tonally continuous region touching
    the bottom of the frame — a quay, a floor, a stretch of shallows. A
    colour-tolerant fill from the bottom centre finds it well enough to be
    worth correcting by hand, which beats drawing 1296 cells from nothing.
    """
    image = Image.open(ART / f"{art_name}.jpg").convert("RGB")
    small = image.resize((COLUMNS, ROWS), Image.LANCZOS)
    pixels = small.load()

    seeds = [(COLUMNS // 2, ROWS - 1), (COLUMNS // 4, ROWS - 1),
             (3 * COLUMNS // 4, ROWS - 1)]
    reference = [pixels[x, y] for x, y in seeds]

    def close(a, b, tolerance=34):
        return sum(abs(int(p) - int(q)) for p, q in zip(a, b)) <= tolerance * 3

    # Ground never reaches the top of a painting: above the horizon is sky,
    # sea or roofline, and letting the fill up there is how a walkmesh ends
    # up including a wall that happens to share the floor's tone.
    horizon = int(ROWS * 0.42)

    walk = [[False] * COLUMNS for _ in range(ROWS)]
    stack = list(seeds)
    while stack:
        x, y = stack.pop()
        if not (0 <= x < COLUMNS and horizon <= y < ROWS) or walk[y][x]:
            continue
        if not any(close(pixels[x, y], ref) for ref in reference):
            continue
        walk[y][x] = True
        stack.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])

    # The character stands on the ground, so the band must reach the bottom.
    for x in range(COLUMNS):
        walk[ROWS - 1][x] = walk[ROWS - 1][x] or walk[ROWS - 2][x]
    return walk


def to_text(walk):
    return "\n".join("".join("." if cell else "#" for cell in row) for row in walk)


def from_text(text):
    rows = [line for line in text.strip().splitlines() if line and not line.startswith("#!")]
    return [[c == "." for c in row.ljust(COLUMNS, "#")[:COLUMNS]] for row in rows[:ROWS]]


def preview(art_name, walk, out_path):
    """The painting with its walkable cells tinted, so a wrong cell is a
    thing you can see rather than a thing you discover by walking into it."""
    image = Image.open(ART / f"{art_name}.jpg").convert("RGB")
    tint = Image.new("RGB", image.size, (0, 200, 255))
    mask = Image.new("L", (COLUMNS, ROWS), 0)
    mask_pixels = mask.load()
    for y, row in enumerate(walk):
        for x, cell in enumerate(row):
            if cell:
                mask_pixels[x, y] = 110
    image = Image.composite(tint, image, mask.resize(image.size, Image.NEAREST))
    image.save(out_path, quality=88)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--draft", action="store_true",
                        help="write flood-filled first passes for scenes with no source")
    parser.add_argument("--preview", action="store_true")
    args = parser.parse_args()

    content, scenes = load_scenes()
    SOURCES.mkdir(parents=True, exist_ok=True)

    if args.draft:
        for island, scene, art in scenes:
            path = SOURCES / f"{island}_{scene}.walk"
            if path.exists():
                print(f"  keep   {path.name}")
                continue
            path.write_text(to_text(draft(art)) + "\n")
            print(f"  draft  {path.name}")
        return

    grids = {}
    missing = []
    for island, scene, art in scenes:
        path = SOURCES / f"{island}_{scene}.walk"
        if not path.exists():
            missing.append(path.name)
            continue
        grids[(island, scene)] = from_text(path.read_text())
    if missing:
        raise SystemExit("no walk source for: " + ", ".join(missing) + "\n(run --draft)")

    if args.preview:
        PREVIEW.mkdir(parents=True, exist_ok=True)
        for island, scene, art in scenes:
            out = PREVIEW / f"{island}_{scene}.jpg"
            preview(art, grids[(island, scene)], out)
            print(f"  {out}")
        return

    problems = []
    for island_data in content["chart"]["islands"]:
        for scene in island_data.get("scenes", []):
            grid = grids[(island_data["id"], scene["id"])]
            walkable = sum(sum(row) for row in grid)
            if walkable < 60:
                problems.append(f"{island_data['id']}/{scene['id']}: only {walkable} "
                                "walkable cells — nowhere to walk")
            # Every hotspot must be something you can stand at. A thing high
            # on a wall is reached by standing on the floor beneath it, so
            # the test is whether any walkable cell lies below it in roughly
            # its own column — not whether ground touches the pin itself.
            for spot in scene["hotspots"]:
                cx = min(COLUMNS - 1, max(0, int(spot["x"] * COLUMNS)))
                cy = min(ROWS - 1, max(0, int(spot["y"] * ROWS)))
                standing = any(grid[y][x]
                               for y in range(cy, ROWS)
                               for x in range(max(0, cx - 5), min(COLUMNS, cx + 6)))
                if not standing:
                    problems.append(f"{island_data['id']}/{scene['id']}/{spot['id']}: "
                                    "nowhere to stand beneath it")
            scene["walk"] = {
                "columns": COLUMNS, "rows": ROWS,
                "cells": to_text(grid).split("\n"),
            }

    if problems:
        print(f"REJECTED — {len(problems)} problem(s):")
        for p in problems:
            print("  !", p)
        raise SystemExit(1)

    CONTENT.write_text(json.dumps(content, indent=1, ensure_ascii=False) + "\n")
    total = sum(sum(sum(row) for row in g) for g in grids.values())
    print(f"walk grids compiled: {len(grids)} scenes, {total} walkable cells")


if __name__ == "__main__":
    main()
