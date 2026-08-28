#!/usr/bin/env python3
"""Authoring pipeline for Resources/sokoban_levels.json.

Levels are drawn as ASCII here, the way the tilemaps are. Every one is then put
through a real solver, and a level that cannot be finished — or that turns out
to be trivial — does not ship. The solver also reports the shortest solution,
which is what the game shows as the push target and how difficulty is assigned.

The classic Thinking Rabbit level sets are copyrighted; every level here is
drawn from scratch.

    #  wall      $  crate        .  goal
    @  player    *  crate on goal   +  player on goal
"""
import json, pathlib, sys
from collections import deque

WALL, FLOOR, GOAL = '#', ' ', '.'


def parse(art):
    walls, goals, crates, player = set(), set(), set(), None
    for y, row in enumerate(art):
        for x, ch in enumerate(row):
            p = (x, y)
            if ch == '#':
                walls.add(p)
            elif ch in '.*+':
                goals.add(p)
            if ch in '$*':
                crates.add(p)
            if ch in '@+':
                player = p
    return walls, goals, frozenset(crates), player


def dead_squares(walls, goals, width, height):
    """Squares a crate can never be pushed off again.

    Worked out by walking backwards from every goal: pull a crate in each
    direction as far as it will go, and mark everything reached. Anything not
    reached is a square from which no goal is achievable, so a crate arriving
    there has ended the level.
    """
    live = set()
    for goal in goals:
        stack = [goal]
        seen = {goal}
        while stack:
            x, y = stack.pop()
            live.add((x, y))
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                # Pull: crate moves from (x+dx, y+dy) to (x, y); the puller
                # needs to stand a further step back.
                src = (x + dx, y + dy)
                stand = (x + 2 * dx, y + 2 * dy)
                if src in walls or stand in walls:
                    continue
                if not (0 <= src[0] < width and 0 <= src[1] < height):
                    continue
                if src not in seen:
                    seen.add(src)
                    stack.append(src)
    return {(x, y)
            for y in range(height) for x in range(width)
            if (x, y) not in walls and (x, y) not in live}


def reachable(player, crates, walls):
    """Squares the player can walk to without pushing anything."""
    seen = {player}
    stack = [player]
    while stack:
        x, y = stack.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = (x + dx, y + dy)
            if n in walls or n in crates or n in seen:
                continue
            seen.add(n)
            stack.append(n)
    return seen


def solve(art, push_limit=200000):
    """Shortest solution in pushes. Returns (pushes, moves) or None.

    Searched over (normalised player position, crates) so that two states
    differing only by where the player idles are the same state.
    """
    walls, goals, crates, player = parse(art)
    if player is None or len(crates) != len(goals) or not crates:
        return None

    width = max(len(r) for r in art)
    height = len(art)
    dead = dead_squares(walls, goals, width, height) - goals

    def normalise(p, cs):
        return min(reachable(p, cs, walls))

    start = (normalise(player, crates), crates)
    if crates & dead:
        return None

    # BFS in pushes; moves are tracked alongside for display only.
    queue = deque([(start[0], start[1], 0, 0)])
    seen = {start}
    explored = 0

    while queue:
        pos, cs, pushes, moves = queue.popleft()
        if cs == goals:
            return pushes, moves
        explored += 1
        if explored > push_limit:
            return None

        walkable = reachable(pos, cs, walls)
        for crate in cs:
            cx, cy = crate
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                stand = (cx - dx, cy - dy)
                dest = (cx + dx, cy + dy)
                if stand not in walkable:
                    continue
                if dest in walls or dest in cs:
                    continue
                if dest in dead:
                    continue
                moved = frozenset((cs - {crate}) | {dest})
                # Two crates side by side against a wall can never be separated.
                if frozen_deadlock(moved, walls, goals):
                    continue
                key = (normalise(crate, moved), moved)
                if key in seen:
                    continue
                seen.add(key)
                queue.append((key[0], moved, pushes + 1, moves + 1))
    return None


def frozen_deadlock(crates, walls, goals):
    """A 2x2 block of crates and walls can never move again."""
    for (x, y) in crates:
        for dx, dy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            block = [(x, y), (x + dx, y), (x, y + dy), (x + dx, y + dy)]
            if all(p in crates or p in walls for p in block):
                if any(p in crates and p not in goals for p in block):
                    return True
    return False


# --------------------------------------------------------------- the levels
# Original, drawn for this game. Ordered roughly by how much thinking they ask.

LEVELS = [
    ("first-push", "First Push", [
        "#######",
        "#     #",
        "# @$. #",
        "#     #",
        "#######"]),
    ("two-of-them", "Two of Them", [
        "########",
        "#      #",
        "# @$ . #",
        "#  $ . #",
        "#      #",
        "########"]),
    ("corner", "Corner", [
        "#######",
        "#  .  #",
        "#  $  #",
        "# $@. #",
        "#     #",
        "#######"]),
    ("the-hall", "The Hall", [
        "#########",
        "#       #",
        "# $$$   #",
        "# @     #",
        "#   ... #",
        "#       #",
        "#########"]),
    ("pillars", "Pillars", [
        "#########",
        "#  ...  #",
        "# # # # #",
        "#  $$$  #",
        "#   @   #",
        "#########"]),
    ("the-turn", "The Turn", [
        "########",
        "#      #",
        "# #### #",
        "# $  . #",
        "# @  . #",
        "# $    #",
        "#      #",
        "########"]),
    ("narrow", "Narrow", [
        "##########",
        "#        #",
        "# $ $ $  #",
        "### ## ###",
        "#  . . . #",
        "#    @   #",
        "##########"]),
    ("the-well", "The Well", [
        "#########",
        "#   #   #",
        "# $ # . #",
        "#   #   #",
        "## ### ##",
        "#   @   #",
        "# $   . #",
        "#       #",
        "#########"]),
    ("crossing", "Crossing", [
        "#########",
        "#   .   #",
        "#   $   #",
        "# .$@$. #",
        "#   $   #",
        "#   .   #",
        "#########"]),
    ("the-nook", "The Nook", [
        "##########",
        "#        #",
        "#  #  #  #",
        "# $$  $$ #",
        "#  #  #  #",
        "#        #",
        "# .... @ #",
        "#        #",
        "##########"]),
    ("four-corners", "Four Corners", [
        "##########",
        "#        #",
        "# .    . #",
        "#  $  $  #",
        "#   @    #",
        "#  $  $  #",
        "# .    . #",
        "#        #",
        "##########"]),
    ("the-yard", "The Yard", [
        "##########",
        "#        #",
        "#  ####  #",
        "# $    $ #",
        "# . @  . #",
        "# $    $ #",
        "#  ####  #",
        "# .    . #",
        "##########"]),
    ("the-island", "The Island", [
        "##########",
        "#        #",
        "#  $  $  #",
        "#  .##.  #",
        "#   ##   #",
        "#  .##.  #",
        "#  $  $  #",
        "#   @    #",
        "##########"]),
    ("the-drift", "The Drift", [
        "###########",
        "#         #",
        "#  $   $  #",
        "#    #    #",
        "# .  #  . #",
        "#    #    #",
        "#  $ @ $  #",
        "#  .   .  #",
        "#         #",
        "###########"]),
    ("the-shuffle", "The Shuffle", [
        "##########",
        "#        #",
        "# $$$$   #",
        "#        #",
        "#  ####  #",
        "#        #",
        "# ....   #",
        "#   @    #",
        "##########"]),
    ("the-comb", "The Comb", [
        "###########",
        "#         #",
        "# # # # # #",
        "# $ $ $ $ #",
        "#         #",
        "# . . . . #",
        "#    @    #",
        "###########"]),
]


def build():
    out, rejected = [], []
    for lid, name, art in LEVELS:
        width = max(len(r) for r in art)
        art = [r.ljust(width) for r in art]
        walls, goals, crates, player = parse(art)

        if player is None:
            rejected.append((lid, "no player")); continue
        if len(crates) != len(goals):
            rejected.append((lid, f"{len(crates)} crates but {len(goals)} goals")); continue

        result = solve(art)
        if result is None:
            rejected.append((lid, "cannot be solved")); continue
        pushes, moves = result
        if pushes < 1:
            rejected.append((lid, "already solved")); continue

        difficulty = ("easy" if pushes <= 8 else
                      "medium" if pushes <= 20 else "hard")
        out.append({
            "id": lid, "name": name,
            "width": width, "height": len(art),
            "crates": len(crates),
            "minimumPushes": pushes,
            "difficulty": difficulty,
            "rows": art,
        })
        print(f"  ok   {lid:<14} {len(crates)} crates, {pushes:>3} pushes  {difficulty}")

    for lid, why in rejected:
        print(f"  SKIP {lid:<14} {why}")

    doc = {
        "schema": 1,
        "note": ("Levels are drawn as ASCII in Tools/content/build_sokoban.py and "
                 "solved there before shipping — every level here is finishable, and "
                 "minimumPushes is the shortest solution the solver found. Original "
                 "levels; the classic sets are copyrighted."),
        "levels": out,
    }
    path = pathlib.Path("SwiftUI2048/Resources/sokoban_levels.json")
    path.write_text(json.dumps(doc, indent=2) + "\n")
    print(f"\nwrote {path} — {len(out)} levels, {len(rejected)} rejected")
    return len(rejected)


if __name__ == "__main__":
    sys.exit(1 if build() else 0)
