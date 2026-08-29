#!/usr/bin/env python3
"""Writes Resources/shoal_levels.json.

Shoal has no fixed boards — the fish are drawn fresh — so a level is its goals
and the moves you get to meet them. There is nothing to solve at authoring time,
but there is something to sanity-check: a level whose goals cannot plausibly be
met in the moves given is just a wall, and one whose goals fall out by accident
is not a level at all. So each is checked against a rough ceiling of what a move
can take.
"""
import json, pathlib, sys

KINDS = {"coral": 0, "aegean": 1, "olive": 2, "gold": 3, "plum": 4, "navy": 5}

#  id, name, blurb, size, kinds in play, moves, {kind: how many}
LEVELS = [
    ("first-catch", "First Catch", "Drag through touching fish of a kind.",
     6, 6, 4, 12, {"coral": 40}),
    ("two-kinds", "Two Kinds", "Two shoals to bring in, and moves for both.",
     6, 6, 4, 16, {"coral": 30, "aegean": 30}),
    ("the-ring", "The Ring", "Bring a chain back onto itself and take the lot.",
     6, 6, 4, 16, {"olive": 40}),
    ("shallows", "Shallows", "Four kinds, close water, rings everywhere.",
     6, 6, 4, 20, {"coral": 30, "olive": 30}),
    ("open-water", "Open Water", "Five kinds. Rings are rarer out here.",
     6, 6, 5, 24, {"aegean": 30, "gold": 30}),
    ("three-shoals", "Three Shoals", "Three at once, and no move to waste.",
     7, 7, 5, 26, {"coral": 28, "aegean": 28, "olive": 28}),
    ("deep-blue", "Deep Blue", "Six kinds. Every chain is shorter than you want.",
     7, 7, 6, 28, {"aegean": 35, "navy": 35}),
    ("the-narrows", "The Narrows", "Few moves. Rings are the only way through.",
     6, 6, 4, 12, {"coral": 35, "olive": 35}),
    ("gold-run", "Gold Run", "One kind, deep water, and a long count.",
     7, 7, 5, 22, {"gold": 55}),
    ("the-whole-sea", "The Whole Sea", "All six kinds and all of them wanted.",
     8, 8, 6, 34, {"coral": 25, "aegean": 25, "olive": 25,
                   "gold": 25, "plum": 25, "navy": 25}),
]


def build():
    out, problems = [], []
    for lid, name, blurb, w, h, kinds, moves, goals in LEVELS:
        squares = w * h
        if len(goals) > kinds:
            problems.append(f"{lid}: wants {len(goals)} kinds but only {kinds} are in play")
        for kind in goals:
            if KINDS[kind] >= kinds:
                problems.append(f"{lid}: wants {kind}, which is not in play")

        # A move takes at most a whole kind off the board — roughly squares/kinds
        # for a ring, and only a handful for a plain chain. Assume every move is
        # a good one and require some headroom on top; anything tighter than that
        # is a level nobody finishes.
        best_per_move = squares / kinds
        ceiling = moves * best_per_move
        total = sum(goals.values())
        if total > ceiling * 0.75:
            problems.append(f"{lid}: needs {total}, but {moves} perfect moves only "
                            f"reach about {ceiling:.0f}")
        # And it must not fall out by accident: a plain two-dot chain every move
        # should not be enough.
        if total < moves * 2.5:
            problems.append(f"{lid}: needs {total}, which {moves} idle moves would give")

        out.append({
            "id": lid, "name": name, "blurb": blurb,
            "width": w, "height": h, "kinds": kinds, "moves": moves,
            "goals": {str(KINDS[k]): v for k, v in goals.items()},
        })
        print(f"  {lid:<14} {w}x{h}  {kinds} kinds  {moves:>2} moves  "
              f"needs {total:>3}  (ceiling ~{ceiling:.0f})")

    for problem in problems:
        print(f"  PROBLEM {problem}")

    doc = {
        "schema": 1,
        "note": ("Shoal levels are goals and a move budget, not fixed boards — the "
                 "fish are drawn fresh each game. Authored in Tools/content/build_shoal.py, "
                 "which checks each level is reachable in the moves given and not "
                 "reachable by accident."),
        "levels": out,
    }
    path = pathlib.Path("SwiftUI2048/Resources/shoal_levels.json")
    path.write_text(json.dumps(doc, indent=2) + "\n")
    print(f"\nwrote {path} — {len(out)} levels, {len(problems)} problems")
    return len(problems)


if __name__ == "__main__":
    sys.exit(1 if build() else 0)
