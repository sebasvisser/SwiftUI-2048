#!/usr/bin/env python3
"""Add the Town (scenes + hotspots) and the Crossing (sea events) to
thalassa_content.json. Structure and positions are authored here; every text
is provisional until the writer pass replaces it via
merge_thalassa_scene_writing.py. Idempotent: refuses to run twice.

Hotspot coordinates are unit positions on the 16:9 scene painting, placed by
looking at the actual images. See docs/thalassa-voyage.md - The Town.
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / "SwiftUI2048/Resources/thalassa_content.json"


def hs(id, kind, x, y, **extra):
    spot = {"id": id, "kind": kind, "x": x, "y": y}
    spot.update(extra)
    return spot


SCENES = {
    "harbour": [
        {
            "id": "quay", "name": "The Quay", "art": "backdrop_shore",
            "hotspots": [
                hs("boat", "sail", 0.47, 0.60, label="Your boat"),
                hs("zoe", "person", 0.72, 0.55, person="zoe"),
                hs("to_pens", "passage", 0.87, 0.50, to="pens", label="The pens"),
                hs("shallows", "ground", 0.15, 0.72),
                hs("chandlery", "shop", 0.80, 0.38, label="The chandlery"),
                hs("bench", "heal", 0.66, 0.47, label="The bench"),
                hs("sun_path", "look", 0.33, 0.55,
                   text="The light lies on the water like something spilt."),
                hs("quay_stone", "find", 0.58, 0.68, sets="give_salve",
                   text="Under the loose quay stone, a tin of salve somebody meant to come back for."),
            ],
        },
        {
            "id": "pens", "name": "The Pens", "art": "scene_pens",
            "hotspots": [
                hs("fotis", "person", 0.35, 0.55, person="fotis"),
                hs("pen_rails", "look", 0.60, 0.50,
                   text="The rails are worn smooth where small things rubbed against them."),
                hs("nail", "find", 0.75, 0.45, sets="give_snare",
                   text="On the shining nail, a coiled snare, oiled and ready."),
                hs("back", "passage", 0.06, 0.60, to="quay", label="The quay"),
            ],
        },
    ],
    "terraces": [
        {
            "id": "rows", "name": "The Rows", "art": "backdrop_olive_path",
            "hotspots": [
                hs("boat", "sail", 0.42, 0.44, label="Down to the boat"),
                hs("dimitra", "person", 0.72, 0.60, person="dimitra"),
                hs("grass", "ground", 0.25, 0.80),
                hs("old_tree", "look", 0.10, 0.35,
                   text="The oldest tree leans the way the wind has argued for a century."),
                hs("to_yard", "passage", 0.93, 0.55, to="yard", label="The yard"),
            ],
        },
        {
            "id": "yard", "name": "The Yard", "art": "scene_yard",
            "hotspots": [
                hs("voula", "person", 0.40, 0.55, person="voula"),
                hs("tin", "find", 0.60, 0.58, sets="give_salve",
                   text="A painted tin on the sill, packed for somebody who has not collected it."),
                hs("racks", "look", 0.25, 0.40,
                   text="Drying racks, empty, swept underneath."),
                hs("back", "passage", 0.06, 0.60, to="rows", label="The rows"),
            ],
        },
    ],
    "pans": [
        {
            "id": "flats", "name": "The Pans", "art": "backdrop_salt_flats",
            "hotspots": [
                hs("boat", "sail", 0.575, 0.51, label="The jetty"),
                hs("andreas", "person", 0.68, 0.55, person="andreas"),
                hs("pans_edge", "ground", 0.30, 0.68),
                hs("salt_heap", "look", 0.19, 0.66,
                   text="Salt in white heaps, weighed by eye and never wrong."),
                hs("to_shed", "passage", 0.78, 0.44, to="shed", label="The weigh-shed"),
            ],
        },
        {
            "id": "shed", "name": "The Weigh-Shed", "art": "scene_shed",
            "hotspots": [
                hs("stamatis", "person", 0.60, 0.55, person="stamatis"),
                hs("cot", "heal", 0.80, 0.60, label="The cot"),
                hs("scales", "look", 0.45, 0.40,
                   text="The beam scales hold their level in the dark."),
                hs("sack", "find", 0.30, 0.55, sets="give_poultice",
                   text="Behind the sacks, a poultice wrapped in waxed cloth."),
                hs("back", "passage", 0.06, 0.60, to="flats", label="The pans"),
            ],
        },
    ],
    "steps": [
        {
            "id": "stair", "name": "The Stair", "art": "backdrop_cliff_steps",
            "hotspots": [
                hs("boat", "sail", 0.50, 0.86, label="Down to the boat"),
                hs("nikos", "person", 0.82, 0.55, person="nikos"),
                hs("ledges", "ground", 0.16, 0.55),
                hs("scrub", "look", 0.19, 0.33,
                   text="Wind-bent scrub, holding on the way everything here holds on."),
                hs("crack", "find", 0.63, 0.78, sets="give_salve",
                   text="In the cracked masonry, a climber's cache: salve, dry and sound."),
            ],
        },
    ],
    "blackwater": [
        {
            "id": "mouth", "name": "The Mouth", "art": "backdrop_cistern_caves",
            "hotspots": [
                hs("boat", "sail", 0.52, 0.16, label="Back out to the boat"),
                hs("mira", "person", 0.25, 0.72, person="mira"),
                hs("pool", "ground", 0.50, 0.62),
                hs("columns", "look", 0.68, 0.55,
                   text="Column bases go down into the black and do not report the bottom."),
                hs("to_camp", "passage", 0.90, 0.70, to="camp", label="The divers' camp"),
            ],
        },
        {
            "id": "camp", "name": "The Divers' Camp", "art": "scene_camp",
            "hotspots": [
                hs("eleni", "person", 0.45, 0.55, person="eleni"),
                hs("stores", "shop", 0.65, 0.55, label="The stores"),
                hs("bedroll", "heal", 0.80, 0.62, label="The bedrolls"),
                hs("rope", "look", 0.35, 0.38,
                   text="Dive ropes, coiled and counted twice."),
                hs("weightbelt", "find", 0.25, 0.60, sets="give_snare",
                   text="Under a weight-belt, a snare nobody is using."),
                hs("back", "passage", 0.06, 0.60, to="mouth", label="The mouth"),
            ],
        },
    ],
    "lamp": [
        {
            "id": "rock", "name": "The Rock", "art": "backdrop_lighthouse",
            "hotspots": [
                hs("boat", "sail", 0.90, 0.47, label="Your boat"),
                hs("rocks", "ground", 0.55, 0.78),
                hs("pools", "look", 0.30, 0.83,
                   text="The rock pools hold their own small weather."),
                hs("door", "passage", 0.215, 0.52, to="lamproom", label="The tower door"),
            ],
        },
        {
            "id": "lamproom", "name": "The Lamp Room", "art": "scene_lamproom",
            "hotspots": [
                hs("keeper", "person", 0.50, 0.55, person="keeper"),
                hs("logbook", "find", 0.70, 0.55, sets="give_poultice",
                   text="The logbook. Forty years of weather in one hand."),
                hs("lamp", "look", 0.50, 0.25,
                   text="The lamp, lit. It smells of hot metal and being minded."),
                hs("back", "passage", 0.08, 0.70, to="rock", label="Down to the rock"),
            ],
        },
    ],
}

SEA = {
    "sightings": [
        "Something pale keeps pace with the hull for a while, then does not.",
        "A gull lands on the mast, rides a mile, and leaves without opinion.",
        "The water changes colour where nothing on the chart says it should.",
        "Far off, a fin. Or a wave that wanted to be one.",
        "Salt dries on the gunwale in shapes like handwriting.",
        "Below the boat, briefly, something large minds its own business.",
    ],
    "flotsam": [
        {"item": "salve", "text": "A sealed tin rides the swell. Salve, dry inside."},
        {"item": "snare", "text": "A snare tangled in floating weed, still good."},
        {"coin": 25, "text": "A drowned crate, and in it a purse that no longer minds."},
    ],
    "steerShow": "Something is coming up the strait toward the boat.",
    "steerSuccess": "You put the swell between you and it. It does not follow.",
    "steerFail": "It is faster than the boat.",
    "paleOne": {
        "species": "thalassin", "level": 32, "after": 7,
        "title": "The Pale One",
        "intro": "It has been keeping pace for longer than you knew.",
    },
}


def main():
    content = json.loads(CONTENT.read_text())
    chart = content["chart"]

    if any("scenes" in island for island in chart["islands"]):
        raise SystemExit("scenes already present - the texts are the writer's now")

    problems = []
    dialog_people = {r["id"] for i in chart["islands"] for r in i["residents"]}
    for island in chart["islands"]:
        scenes = SCENES.get(island["id"])
        if not scenes:
            problems.append(f"{island['id']}: no scenes authored")
            continue
        island["scenes"] = scenes

        spots = [h for s in scenes for h in s["hotspots"]]
        kinds = [h["kind"] for h in spots]
        placed = {h["person"] for h in spots if h["kind"] == "person"}
        wanted = {r["id"] for r in island["residents"]}
        if placed != wanted:
            problems.append(f"{island['id']}: residents {sorted(wanted)} vs placed {sorted(placed)}")
        if kinds.count("sail") < 1:
            problems.append(f"{island['id']}: no way back to the boat")
        if bool(island.get("shop")) != ("shop" in kinds):
            problems.append(f"{island['id']}: shop mismatch")
        if island.get("heal", False) != ("heal" in kinds):
            problems.append(f"{island['id']}: heal mismatch")
        if bool(island.get("ground")) != ("ground" in kinds):
            problems.append(f"{island['id']}: ground mismatch")
        scene_ids = {s["id"] for s in scenes}
        for h in spots:
            if h["kind"] == "passage" and h["to"] not in scene_ids:
                problems.append(f"{island['id']}: passage to unknown scene {h['to']}")
            if not (0 <= h["x"] <= 1 and 0 <= h["y"] <= 1):
                problems.append(f"{island['id']}/{h['id']}: off the painting")
        for p in placed:
            if p not in dialog_people:
                problems.append(f"{island['id']}: unknown person {p}")

    chart["sea"] = SEA

    if problems:
        raise SystemExit("REJECTED:\n  " + "\n  ".join(problems))

    CONTENT.write_text(json.dumps(content, indent=1, ensure_ascii=False) + "\n")
    total = sum(len(s["hotspots"]) for i in chart["islands"] for s in i["scenes"])
    print(f"scenes written: {sum(len(i['scenes']) for i in chart['islands'])} scenes, "
          f"{total} hotspots, sea events in place")


if __name__ == "__main__":
    main()
