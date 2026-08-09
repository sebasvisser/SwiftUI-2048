#!/usr/bin/env python3
"""Merge a writer's deliverable into a game's content and maps.

The writers produce `build/writing/<game>_writing.json` against the contract in
`build/writing/SCHEMA.md`. This enforces that contract mechanically and then
merges: dialogues and blurb patches into the content JSON, NPCs and sign text
into the .map sources (which are then recompiled).

Nothing is merged if anything fails — a half-integrated script is worse than a
rejected one, because it fails in front of the player instead of in front of
the writer.

    python3 Tools/content/integrate_writing.py thalassa
    python3 Tools/content/integrate_writing.py sunstone --check   # validate only
"""

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

GAMES = {
    "thalassa": {
        "content": ROOT / "SwiftUI2048/Resources/thalassa_content.json",
        "maps": ROOT / "Tools/maps/thalassa",
        "patchable": ["trainers", "species", "items", "moves", "encounters"],
        "fight_flags": {"beat_kid", "beat_farmer", "beat_saltman", "beat_climber",
                        "beat_diver", "beat_keeper"},
        "items": True,
    },
    "sunstone": {
        "content": ROOT / "SwiftUI2048/Resources/sunstone_content.json",
        "maps": ROOT / "Tools/maps/sunstone",
        "patchable": ["enemies", "fighters", "moves", "encounters", "endings"],
        "fight_flags": {"beat_road", "beat_ember", "beat_tide", "beat_gale",
                        "beat_deep", "beat_keeper", "lit_a", "lit_b", "lit_c",
                        "reached_summit", "joined_orin", "joined_tessa", "joined_brann"},
        "items": False,
    },
}

WALKABLE = set(". ' , ; v d g s b f F ~".split())
SPRITES = {"npc_kid", "npc_old", "npc_farmer", "npc_climber", "npc_diver",
           "npc_keeper", "npc_shop", "npc_sign", "npc_bed"}


def fail(problems):
    print(f"\nREJECTED — {len(problems)} problem(s):")
    for p in problems:
        print("  !", p)
    sys.exit(1)


def load_maps(directory):
    maps = {}
    for path in sorted(directory.glob("*.map")):
        head, grid, tail = path.read_text().split("\n---\n")
        mid = next(l for l in head.splitlines() if l.startswith("id:")).split(":", 1)[1].strip()
        rows = [r for r in grid.split("\n") if r.strip()]
        maps[mid] = {"path": path, "head": head, "rows": rows, "tail": tail}
    return maps


def validate(writing, game, maps, content):
    problems = []

    # --- dialogues ---
    dialogue_ids = set()
    known_flags = set(game["fight_flags"])
    for dialogue in writing.get("dialogues", []):
        for line in dialogue.get("lines", []):
            for option in line.get("options") or []:
                known_flags.update(option.get("sets") or [])

    for dialogue in writing.get("dialogues", []):
        did = dialogue.get("id", "?")
        dialogue_ids.add(did)
        line_ids = {l["id"] for l in dialogue.get("lines", [])}

        entries = dialogue.get("entries", [])
        if not entries:
            problems.append(f"{did}: no entries")
        elif entries[-1].get("requires"):
            problems.append(f"{did}: last entry is conditional — a fresh save meets silence")
        for entry in entries:
            if entry.get("line") not in line_ids:
                problems.append(f"{did}: entry -> missing line '{entry.get('line')}'")
            for flag in entry.get("requires") or []:
                if flag not in known_flags:
                    problems.append(f"{did}: entry requires '{flag}', which nothing sets")

        for line in dialogue.get("lines", []):
            for option in line.get("options") or []:
                nxt = option.get("next")
                if nxt is not None and nxt not in line_ids:
                    problems.append(f"{did}/{line['id']}: option -> missing line '{nxt}'")
                if option.get("requires") and not option.get("hint"):
                    problems.append(f"{did}/{line['id']}: locked option without hint")
                for flag in option.get("requires") or []:
                    if flag not in known_flags:
                        problems.append(f"{did}/{line['id']}: requires '{flag}', which nothing sets")
                for flag in option.get("sets") or []:
                    if flag.startswith("give_"):
                        if not game["items"]:
                            problems.append(f"{did}/{line['id']}: give_ flag in a game with no inventory")
                        else:
                            item = flag[len("give_"):]
                            if not any(i["id"] == item for i in content.get("items", [])):
                                problems.append(f"{did}/{line['id']}: gives unknown item '{item}'")

    # --- npc placement ---
    for npc in writing.get("npcs", []):
        mid = npc.get("map")
        if mid not in maps:
            problems.append(f"npc {npc.get('id')}: unknown map '{mid}'")
            continue
        rows = maps[mid]["rows"]
        x, y = npc.get("x", -1), npc.get("y", -1)
        if not (0 <= y < len(rows) and 0 <= x < len(rows[y])):
            problems.append(f"npc {npc.get('id')}: ({x},{y}) off the {mid} grid")
        elif rows[y][x] not in WALKABLE:
            problems.append(f"npc {npc.get('id')}: ({x},{y}) on '{rows[y][x]}' — not walkable")
        if npc.get("dialogue") not in dialogue_ids:
            problems.append(f"npc {npc.get('id')}: dialogue '{npc.get('dialogue')}' not delivered")
        sprite = npc.get("sprite")
        if sprite and sprite not in SPRITES:
            problems.append(f"npc {npc.get('id')}: unknown sprite '{sprite}'")

    # --- signs ---
    for sign in writing.get("signs", []):
        mid = sign.get("map")
        if mid not in maps:
            problems.append(f"sign patch: unknown map '{mid}'")
            continue
        if f"object {sign.get('id')} sign " not in maps[mid]["tail"]:
            problems.append(f"sign patch: no sign object '{sign.get('id')}' on {mid}")

    # --- patches ---
    for kind, patches in (writing.get("patches") or {}).items():
        if kind not in game["patchable"]:
            problems.append(f"patches.{kind}: not patchable in this game")
            continue
        existing = {entry["id"] for entry in content.get(kind, [])}
        for patch in patches:
            if kind == "endings" and patch["id"] not in existing:
                continue        # writers may add endings
            if patch.get("id") not in existing:
                problems.append(f"patches.{kind}: unknown id '{patch.get('id')}'")

    return problems


def merge(writing, game, maps, content):
    # Content: dialogues replace wholesale, patches are per-field by id.
    content["dialogues"] = writing.get("dialogues", [])
    for kind, patches in (writing.get("patches") or {}).items():
        rows = content.get(kind, [])
        by_id = {row["id"]: row for row in rows}
        for patch in patches:
            row = by_id.get(patch["id"])
            if row is None:
                rows.append(dict(patch))    # a new ending
            else:
                for key, value in patch.items():
                    if key != "id":
                        row[key] = value
    game["content"].write_text(json.dumps(content, indent=2, ensure_ascii=False) + "\n")

    # Maps: sign text swapped in place, NPC objects appended.
    for mid, data in maps.items():
        tail = data["tail"]
        for sign in writing.get("signs", []):
            if sign["map"] != mid:
                continue
            text = sign["text"].replace('"', '\\"').replace("\n", "\\n")
            # A function replacement, because re.sub interprets escape sequences
            # in a string replacement — it was turning the escaped \n back into
            # a real newline and splitting the one-line directive in half.
            tail = re.sub(rf'(object {re.escape(sign["id"])} sign )"(?:[^"\\]|\\.)*"',
                          lambda m, t=text: m.group(1) + '"' + t + '"', tail)
        for npc in writing.get("npcs", []):
            if npc["map"] != mid:
                continue
            line = f'object {npc["id"]} npc {npc["dialogue"]} at {npc["x"]},{npc["y"]}'
            if npc.get("sprite"):
                line += f' sprite {npc["sprite"]}'
            if line not in tail:
                tail = tail.rstrip() + "\n" + line
        data["path"].write_text(f'{data["head"]}\n---\n' + "\n".join(data["rows"]) + f"\n---\n{tail.strip()}\n")

    if "lore" in writing:
        (ROOT / "docs" / f"{game['name']}-lore.md").write_text(writing["lore"].strip() + "\n")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("game", choices=sorted(GAMES))
    parser.add_argument("--check", action="store_true", help="Validate without merging")
    args = parser.parse_args()

    game = dict(GAMES[args.game], name=args.game)
    source = ROOT / "build" / "writing" / f"{args.game}_writing.json"
    if not source.is_file():
        sys.exit(f"no deliverable at {source}")

    writing = json.loads(source.read_text())
    content = json.loads(game["content"].read_text())
    maps = load_maps(game["maps"])

    problems = validate(writing, game, maps, content)
    dialogues = writing.get("dialogues", [])
    lines = sum(len(d.get("lines", [])) for d in dialogues)
    options = sum(len(l.get("options") or []) for d in dialogues for l in d.get("lines", []))
    print(f"{args.game}: {len(dialogues)} dialogues, {lines} lines, {options} options, "
          f"{len(writing.get('npcs', []))} NPCs placed, {len(writing.get('signs', []))} signs")

    if problems:
        fail(problems)
    print("contract: PASSED")
    if args.check:
        return

    merge(writing, game, maps, content)
    result = subprocess.run([sys.executable, str(ROOT / "Tools/maps/build_maps.py"), args.game],
                            capture_output=True, text=True)
    print(result.stdout.strip().splitlines()[-1] if result.stdout else "")
    if result.returncode != 0:
        sys.stderr.write(result.stderr)
        sys.exit("map recompile failed AFTER merge — fix the maps before committing")
    print("merged and recompiled")


if __name__ == "__main__":
    main()
