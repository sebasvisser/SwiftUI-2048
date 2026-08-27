#!/usr/bin/env python3
"""Authoring pipeline for Resources/tessera_puzzles.json.

Pictures are drawn as ASCII here, the way the tilemaps are drawn as ASCII in
Tools/maps. This script computes each picture's clues, then runs a real line
solver over them and REFUSES to ship a puzzle that cannot be reached by pure
deduction. A nonogram you have to guess at is a broken nonogram, and the only
way to know is to try to solve it the way a person would.

The Swift side re-derives clues from the solution, so the JSON carries the
picture and nothing that could drift out of step with it.
"""
import json, pathlib, sys

# ---------------------------------------------------------------- solver

def clues_for(line):
    """Run lengths of filled cells, the numbers printed beside a line."""
    out, run = [], 0
    for cell in line:
        if cell:
            run += 1
        elif run:
            out.append(run); run = 0
    if run:
        out.append(run)
    return out or [0]

UNKNOWN, FILLED, EMPTY = 0, 1, 2

def line_possibilities(cells, runs):
    """Which values each cell can still take, over every valid arrangement.

    Returns (possible_filled, possible_empty) or None if the line is already
    contradictory. This is the whole solver: everything else is propagation.
    """
    n = len(cells)
    runs = [r for r in runs if r > 0]
    can_fill = [c != EMPTY for c in cells]
    can_empty = [c != FILLED for c in cells]

    feasible_memo = {}

    def feasible(i, j):
        key = (i, j)
        if key in feasible_memo:
            return feasible_memo[key]
        if j == len(runs):
            result = all(can_empty[t] for t in range(i, n))
        else:
            result = False
            # leave this cell blank
            if i < n and can_empty[i] and feasible(i + 1, j):
                result = True
            if not result:
                length = runs[j]
                if i + length <= n and all(can_fill[t] for t in range(i, i + length)):
                    after = i + length
                    if after == n:
                        result = feasible(after, j + 1)
                    elif can_empty[after]:
                        result = feasible(after + 1, j + 1)
        feasible_memo[key] = result
        return result

    if not feasible(0, 0):
        return None

    possible_filled = [False] * n
    possible_empty = [False] * n
    seen = set()

    def walk(i, j):
        if (i, j) in seen:
            return
        seen.add((i, j))
        if j == len(runs):
            for t in range(i, n):
                possible_empty[t] = True
            return
        if i < n and can_empty[i] and feasible(i + 1, j):
            possible_empty[i] = True
            walk(i + 1, j)
        length = runs[j]
        if i + length <= n and all(can_fill[t] for t in range(i, i + length)):
            after = i + length
            if after == n:
                if feasible(after, j + 1):
                    for t in range(i, after):
                        possible_filled[t] = True
                    walk(after, j + 1)
            elif can_empty[after] and feasible(after + 1, j + 1):
                for t in range(i, after):
                    possible_filled[t] = True
                possible_empty[after] = True
                walk(after + 1, j + 1)

    walk(0, 0)
    return possible_filled, possible_empty


def solve(row_clues, col_clues, height, width):
    """Propagate line deductions to a fixpoint. Returns (grid, rounds) or None.

    Never guesses — if this cannot finish a puzzle, neither can a player
    reasoning honestly, and the puzzle does not ship.
    """
    grid = [[UNKNOWN] * width for _ in range(height)]
    rounds = 0
    while True:
        rounds += 1
        changed = False
        for r in range(height):
            got = line_possibilities(grid[r], row_clues[r])
            if got is None:
                return None
            pf, pe = got
            for c in range(width):
                if pf[c] and not pe[c] and grid[r][c] != FILLED:
                    grid[r][c] = FILLED; changed = True
                elif pe[c] and not pf[c] and grid[r][c] != EMPTY:
                    grid[r][c] = EMPTY; changed = True
                elif not pf[c] and not pe[c]:
                    return None
        for c in range(width):
            column = [grid[r][c] for r in range(height)]
            got = line_possibilities(column, col_clues[c])
            if got is None:
                return None
            pf, pe = got
            for r in range(height):
                if pf[r] and not pe[r] and grid[r][c] != FILLED:
                    grid[r][c] = FILLED; changed = True
                elif pe[r] and not pf[r] and grid[r][c] != EMPTY:
                    grid[r][c] = EMPTY; changed = True
                elif not pf[r] and not pe[r]:
                    return None
        if not changed:
            break
        if rounds > 200:
            return None
    if any(cell == UNKNOWN for row in grid for cell in row):
        return None
    return grid, rounds


# ---------------------------------------------------------------- pictures
# '#' is a filled tile, '.' is background. Drawn at the size they are played.

PUZZLES = [
    # ---- 5x5, the ones that teach the rules ----
    ("star", "Star", [
        "..#..",
        ".###.",
        "#####",
        ".###.",
        "..#.."]),
    ("tree", "Cypress", [
        "..#..",
        ".###.",
        "#####",
        "..#..",
        "..#.."]),
    ("cup", "Goblet", [
        "#####",
        "#...#",
        ".###.",
        "..#..",
        ".###."]),
    ("boat", "Little Boat", [
        "..#..",
        "..#..",
        "..#..",
        "#####",
        ".###."]),
    ("key", "Key", [
        ".###.",
        ".#.#.",
        ".###.",
        "..#..",
        "..##."]),
    ("cross", "Crossroads", [
        "..#..",
        "..#..",
        "#####",
        "..#..",
        "..#.."]),
    ("heart", "Heart", [
        ".#.#.",
        "#####",
        "#####",
        ".###.",
        "..#.."]),
    ("arrow", "Arrow", [
        "..#..",
        ".###.",
        "#.#.#",
        "..#..",
        "..#.."]),

    # ---- 10x10, where deduction starts to bite ----
    ("amphora", "Amphora", [
        "..######..",
        "..#....#..",
        "...####...",
        "...####...",
        "..######..",
        ".########.",
        ".########.",
        ".########.",
        "..######..",
        "...####..."]),
    ("sailboat", "Sloop", [
        "....#.....",
        "....##....",
        "....###...",
        "....####..",
        "....#####.",
        "....######",
        "....#.....",
        "##########",
        ".########.",
        "..######.."]),
    ("fish", "Fish", [
        "..........",
        "...####...",
        "..######..",
        ".#######.#",
        ".#########",
        ".#######.#",
        "..######..",
        "...####...",
        "..........",
        ".........."]),
    ("anchor", "Anchor", [
        "....##....",
        "....##....",
        "..######..",
        "....##....",
        "....##....",
        "#...##...#",
        "#...##...#",
        "#..####..#",
        "##########",
        "..######.."]),
    ("lantern", "Lantern", [
        "....##....",
        "...####...",
        "..######..",
        ".########.",
        ".#.####.#.",
        ".#.####.#.",
        ".########.",
        "..######..",
        "...####...",
        "....##...."]),
    ("shell", "Shell", [
        "...####...",
        "..######..",
        ".########.",
        "##########",
        "##########",
        "#.######.#",
        "#.#....#.#",
        ".#.####.#.",
        "..#....#..",
        "...####..."]),
    ("bird", "Swift", [
        "..........",
        ".##.......",
        ".####.....",
        "..######..",
        "...#######",
        "..######..",
        ".####.....",
        ".##.......",
        "..........",
        ".........."]),
    ("grapes", "Grapes", [
        ".....#....",
        "....##....",
        "...####...",
        "..######..",
        ".########.",
        "..######..",
        ".########.",
        "..######..",
        "...####...",
        "....##...."]),

    # ---- 15x15, the long evenings ----
    ("lighthouse", "Lighthouse", [
        "......###......",
        ".....#####.....",
        "......###......",
        "......###......",
        ".....#####.....",
        "....#######....",
        "....##...##....",
        "....##...##....",
        "....#######....",
        "...#########...",
        "...##.....##...",
        "...##.....##...",
        "..###########..",
        ".#############.",
        "###############"]),
    ("ship", "Galleon", [
        ".......#.......",
        ".......##......",
        ".......###.....",
        ".......####....",
        ".......#####...",
        ".......######..",
        ".......#######.",
        ".......#.......",
        ".......#.......",
        "...............",
        "###############",
        ".#############.",
        "..###########..",
        "...#########...",
        "....#######...."]),
    ("rose", "Compass Rose", [
        ".......#.......",
        "......###......",
        ".....#####.....",
        "....#######....",
        "...#########...",
        "##.....#.....##",
        "###...###...###",
        "###############",
        "###...###...###",
        "##.....#.....##",
        "...#########...",
        "....#######....",
        ".....#####.....",
        "......###......",
        ".......#......."]),
    ("crown", "Crown", [
        "...............",
        "#.....###.....#",
        "##....###....##",
        "###...###...###",
        "####.#####.####",
        "###############",
        "###############",
        "###############",
        ".#############.",
        ".#.#########.#.",
        ".#############.",
        "..###########..",
        "..###########..",
        "...............",
        "..............."]),
]


def build():
    out, rejected = [], []
    for pid, name, art in PUZZLES:
        height = len(art)
        width = len(art[0])
        if any(len(row) != width for row in art):
            sys.exit(f"{pid}: rows are not all {width} wide")

        solution = [[1 if ch == '#' else 0 for ch in row] for row in art]
        row_clues = [clues_for(row) for row in solution]
        col_clues = [clues_for([solution[r][c] for r in range(height)])
                     for c in range(width)]

        result = solve(row_clues, col_clues, height, width)
        if result is None:
            rejected.append((pid, name, "needs guessing"))
            continue
        grid, rounds = result
        recovered = [[1 if cell == FILLED else 0 for cell in row] for row in grid]
        if recovered != solution:
            rejected.append((pid, name, "solver disagreed with the picture"))
            continue

        difficulty = ("easy" if width <= 5 else
                      "medium" if width <= 10 else "hard")
        out.append({
            "id": pid, "name": name,
            "width": width, "height": height,
            "difficulty": difficulty,
            "rounds": rounds,
            "solution": art,
        })
        print(f"  ok   {pid:<12} {width}x{height:<3} {difficulty:<7} "
              f"{rounds} rounds of deduction")

    for pid, name, why in rejected:
        print(f"  SKIP {pid:<12} {why}")

    doc = {
        "schema": 1,
        "note": ("Pictures are authored as ASCII in Tools/content/build_tessera.py "
                 "and verified there by a real line solver — every puzzle here is "
                 "reachable by deduction alone, with no guessing. Clues are derived "
                 "from the solution in Swift so the two cannot drift apart."),
        "puzzles": out,
    }
    path = pathlib.Path("SwiftUI2048/Resources/tessera_puzzles.json")
    path.write_text(json.dumps(doc, indent=2) + "\n")
    print(f"\nwrote {path} — {len(out)} puzzles, {len(rejected)} rejected")
    return len(rejected)


if __name__ == "__main__":
    sys.setrecursionlimit(10000)
    sys.exit(1 if build() else 0)
