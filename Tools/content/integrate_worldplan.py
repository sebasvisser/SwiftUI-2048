#!/usr/bin/env python3
"""Turn a world designer's plan into .map sources, validated first.

The plan (`build/writing/<game>_worldplan.json`) replaces map grids wholesale.
Everything is checked before a single file is written: the grids are
rectangular and use only known glyphs, warps pair up and land on walkable
tiles, every object the game logic depends on survives, and the ability-gate
geometry holds — the tide-shrine warp reachable only across its platform.

    python3 Tools/content/integrate_worldplan.py sunstone --check
    python3 Tools/content/integrate_worldplan.py sunstone
"""

import argparse
import json
import re
import subprocess
import sys
from collections import deque
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

WALKABLE = set(". ' , ; v d g s b f F ~".split())
ALL_GLYPHS = WALKABLE | set("# ^ = H w T Y R o * D | P B C W S + u x".split())

GAMES = {
    "sunstone": {
        "maps_dir": ROOT / "Tools/maps/sunstone",
        "content": ROOT / "SwiftUI2048/Resources/sunstone_content.json",
        # Object ids the game logic or dialogue depends on. Losing one in a
        # redesign breaks a quest, invisibly, later.
        "required_objects": {
            "village": ["v_sign", "v_rest", "v_gap"],
            "sun_road": ["r_platform", "r_sign"],
            "ember_shrine": ["e_fight", "e_boulder", "e_brazier", "e_sign"],
            "tide_shrine": ["t_fight", "t_brazier", "t_sign"],
            "gale_terrace": ["g_fight", "g_barrier", "g_brazier"],
            "stone_deep": ["d_fight", "d_boulder", "d_sign"],
            "summit_stair": ["s_door", "s_gap", "s_sign"],
            "sunstone_chamber": ["c_fight"],
        },
        "npc_prefix": "npc_",
    },
}

NUMBER_PREFIX = {"village": "01", "sun_road": "02", "ember_shrine": "03",
                 "tide_shrine": "04", "gale_terrace": "05", "stone_deep": "06",
                 "summit_stair": "07", "sunstone_chamber": "08"}


def parse_directive_coords(directives):
    """(kind, id, x, y) for objects; warps as ('warp', to, x, y)."""
    out = []
    for line in directives:
        m = re.match(r"warp\s+(\d+),(\d+)\s*->\s*(\S+)\s+(\d+),(\d+)", line)
        if m:
            out.append(("warp", m.group(3), int(m.group(1)), int(m.group(2)),
                        int(m.group(4)), int(m.group(5))))
            continue
        m = re.match(r'object\s+(\S+)\s+(\S+)\s+(?:"(?:[^"\\]|\\.)*"|\S+)\s+at\s+(\d+),(\d+)', line)
        if m:
            out.append(("object", m.group(1), int(m.group(3)), int(m.group(4)), m.group(2), None))
    return out


def validate(plan, game):
    problems = []
    maps = {m["id"]: m for m in plan.get("maps", [])}

    existing_ids = set(GAMES[game]["required_objects"])
    if set(maps) != existing_ids:
        problems.append(f"map ids changed: got {sorted(maps)}, need {sorted(existing_ids)}")

    for mid, m in maps.items():
        grid = m.get("grid", [])
        if not grid:
            problems.append(f"{mid}: empty grid")
            continue
        width = len(grid[0])
        if any(len(row) != width for row in grid):
            problems.append(f"{mid}: grid is not rectangular")
        bad = {c for row in grid for c in row} - ALL_GLYPHS
        if bad:
            problems.append(f"{mid}: unknown glyphs {sorted(bad)}")
        if not (32 <= width <= 64 and 24 <= len(grid) <= 56):
            problems.append(f"{mid}: {width}x{len(grid)} is outside the 32-64 x 24-56 brief")

        def walkable(x, y):
            return 0 <= y < len(grid) and 0 <= x < len(grid[y]) and grid[y][x] in WALKABLE

        spawn = m.get("spawn") or {}
        if not walkable(spawn.get("x", -1), spawn.get("y", -1)):
            problems.append(f"{mid}: spawn not walkable")

        entries = parse_directive_coords(m.get("directives", []))
        seen_objects = {e[1] for e in entries if e[0] == "object"}
        for required in GAMES[game]["required_objects"][mid]:
            if required not in seen_objects:
                problems.append(f"{mid}: required object '{required}' lost in redesign")
        for kind, name, x, y, *_ in entries:
            if kind == "warp" and not walkable(x, y):
                problems.append(f"{mid}: warp to {name} at ({x},{y}) not walkable")
        # Density: the whole point of the exercise. Furniture is props AND the
        # planted decor — a fence post and an olive tree do the same job of
        # making ground read as somebody's ground. The first version counted
        # props alone and rejected a plan whose density lived in its trees.
        furniture = sum(row.count(c) for row in grid for c in "|PBCWS+uxTYRo*")
        walk = sum(row.count(c) for row in grid for c in "".join(WALKABLE))
        if walk and furniture * 8 < walk:
            problems.append(f"{mid}: {furniture} furnishings for {walk} walkable tiles — still an empty board")

        for look in plan.get("looks", []):
            if look["map"] == mid and not (0 <= look["y"] < len(grid) and 0 <= look["x"] < width):
                problems.append(f"{mid}: look at ({look['x']},{look['y']}) off grid")
        for find in plan.get("finds", []):
            if find["map"] == mid and not (0 <= find["y"] < len(grid) and 0 <= find["x"] < width):
                problems.append(f"{mid}: find at ({find['x']},{find['y']}) off grid")

    # Warp pairing across the whole plan.
    pairs = set()
    for mid, m in maps.items():
        for e in parse_directive_coords(m.get("directives", [])):
            if e[0] == "warp":
                pairs.add((mid, e[1]))
    for a, b in sorted(pairs):
        if b in maps and (b, a) not in pairs:
            problems.append(f"{a} -> {b} has no return warp")

    # The gate: the tide-shrine warp must be unreachable without crossing the
    # platform. Flood-fill sun_road treating puzzle objects as solid.
    road = maps.get("sun_road")
    if road:
        grid = road["grid"]
        entries = parse_directive_coords(road.get("directives", []))
        blocked_objects = {(x, y) for k, n, x, y, kind, _ in entries
                           if k == "object" and kind in ("platform", "boulder", "barrier", "gap")}
        warp = next(((x, y) for k, n, x, y, *_ in entries if k == "warp" and n == "tide_shrine"), None)
        platform = next(((x, y) for k, n, x, y, kind, _ in entries
                         if k == "object" and kind == "platform"), None)
        if warp and warp not in blocked_objects and warp != platform:
            spawn = (road["spawn"]["x"], road["spawn"]["y"])
            seen, queue = {spawn}, deque([spawn])
            while queue:
                x, y = queue.popleft()
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if (nx, ny) in seen or not (0 <= ny < len(grid) and 0 <= nx < len(grid[ny])):
                        continue
                    if grid[ny][nx] not in WALKABLE or (nx, ny) in blocked_objects:
                        continue
                    seen.add((nx, ny))
                    queue.append((nx, ny))
            if warp in seen:
                problems.append("sun_road: tide_shrine warp reachable without the platform — the Gale gate does not gate")

    return problems


def emit(plan, game):
    maps_dir = GAMES[game]["maps_dir"]
    for m in plan["maps"]:
        mid = m["id"]
        old = next(maps_dir.glob(f"*_{mid}.map"), None) or (maps_dir / f"{NUMBER_PREFIX[mid]}_{mid}.map")
        old_head = {}
        if old.exists():
            head = old.read_text().split("\n---\n")[0]
            for line in head.splitlines():
                key, _, value = line.partition(":")
                old_head[key.strip()] = value.strip()

        head_lines = [f"id: {mid}",
                      f"name: {m.get('name', old_head.get('name', mid))}",
                      f"tileset: {old_head.get('tileset', 'overworld')}"]
        if old_head.get("palette"):
            head_lines.append(f"palette: {old_head['palette']}")
        if old_head.get("interior"):
            head_lines.append(f"interior: {old_head['interior']}")
        head_lines.append(f"spawn: {m['spawn']['x']},{m['spawn']['y']}")
        if m.get("enterText"):
            head_lines.append("enter: " + m["enterText"].replace("\n", " "))

        directives = list(m.get("directives", []))
        for look in plan.get("looks", []):
            if look["map"] == mid:
                text = look["text"].replace('"', '\\"').replace("\n", "\\n")
                directives.append(f'look {look["x"]},{look["y"]} "{text}"')
        for find in plan.get("finds", []):
            if find["map"] == mid:
                text = find["text"].replace('"', '\\"').replace("\n", "\\n")
                line = f'find {find["x"]},{find["y"]} "{text}"'
                if find.get("sets"):
                    line += f' sets {find["sets"]}'
                directives.append(line)

        old.write_text("\n".join(head_lines) + "\n---\n"
                       + "\n".join(m["grid"]) + "\n---\n"
                       + "\n".join(directives) + "\n")

    result = subprocess.run([sys.executable, str(ROOT / "Tools/maps/build_maps.py"), game],
                            capture_output=True, text=True)
    sys.stdout.write(result.stdout)
    if result.returncode != 0:
        sys.stderr.write(result.stderr)
        sys.exit("map recompile failed")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("game", choices=sorted(GAMES))
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()

    plan_path = ROOT / "build" / "writing" / f"{args.game}_worldplan.json"
    if not plan_path.is_file():
        sys.exit(f"no plan at {plan_path}")
    plan = json.loads(plan_path.read_text())

    for m in plan.get("maps", []):
        grid = m.get("grid", [])
        furniture = sum(row.count(c) for row in grid for c in "|PBCWS+uxTYRo*")
        print(f"  {m['id']:18} {len(grid[0]) if grid else 0}x{len(grid)}  furnishings={furniture}")

    problems = validate(plan, args.game)
    if problems:
        print(f"\nREJECTED — {len(problems)} problem(s):")
        for p in problems:
            print("  !", p)
        sys.exit(1)
    print("worldplan: PASSED")
    if not args.check:
        emit(plan, args.game)


if __name__ == "__main__":
    main()
