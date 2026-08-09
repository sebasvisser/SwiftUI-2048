#!/usr/bin/env python3
"""Add the Voyage chart to thalassa_content.json — structure and provisional
texts. The writer pass replaces every text via integrate_writing.py later;
this script is idempotent so the structure can be re-run safely.

See docs/thalassa-voyage.md for the design.
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / "SwiftUI2048/Resources/thalassa_content.json"

SEA_TABLES = [
    {
        "id": "open_water",
        "minLevel": 5, "maxLevel": 10,
        "title": "Open Water",
        "intro": "Something crosses under the hull without hurrying.",
        "entries": [
            {"species": "kymatis", "weight": 30},
            {"species": "aithra", "weight": 25},
            {"species": "psathyra", "weight": 25},
            {"species": "halites", "weight": 20},
        ],
    },
    {
        "id": "deep_channel",
        "minLevel": 10, "maxLevel": 16,
        "title": "The Deep Channel",
        "intro": "The water goes a colour that has no name on the chart.",
        "entries": [
            {"species": "nerid", "weight": 25},
            {"species": "kryon", "weight": 25},
            {"species": "boreas", "weight": 20},
            {"species": "anemos", "weight": 20},
            {"species": "thalassin", "weight": 10},
        ],
    },
    {
        "id": "night_strait",
        "minLevel": 16, "maxLevel": 24,
        "title": "The Dark Strait",
        "intro": "No lamp on the headland. The water knows it first.",
        "entries": [
            {"species": "thalassin", "weight": 30},
            {"species": "nerid", "weight": 20},
            {"species": "kryon", "weight": 20},
            {"species": "aithra", "weight": 15},
            {"species": "psathyra", "weight": 15},
        ],
    },
]

CHART = {
    "start": "harbour",
    "islands": [
        {
            "id": "harbour", "name": "Vathi", "x": 0.30, "y": 0.72,
            "blurb": "The harbour town. First arrival in six years.",
            "arrival": "Vathi. The pens by the quay are empty, and the man who kept them is still here.",
            "art": "island_harbour",
            "residents": [
                {"id": "fotis", "name": "Fotis", "dialogue": "d_fotis"},
                {"id": "zoe", "name": "Zoe", "dialogue": "d_zoe"},
            ],
            "captain": "t_kid",
            "ground": {"table": "shore", "blurb": "Wade the shallows below the quay."},
            "shop": ["snare", "salve"],
            "heal": True,
        },
        {
            "id": "terraces", "name": "The Terraces", "x": 0.18, "y": 0.52,
            "blurb": "Olive rows an old man planted, kept now by one woman.",
            "arrival": "The Terraces. Sixty-one rows, and every one of them swept.",
            "art": "island_terraces",
            "residents": [
                {"id": "dimitra", "name": "Dimitra", "dialogue": "d_dimitra"},
                {"id": "voula", "name": "Voula", "dialogue": "d_voula"},
            ],
            "captain": "t_farmer",
            "ground": {"table": "olive_path", "blurb": "Walk the long grass between the rows."},
            "shop": [],
            "heal": False,
        },
        {
            "id": "pans", "name": "The Pans", "x": 0.46, "y": 0.55,
            "blurb": "Salt pans cut square into the flat. The trade that outlived the town.",
            "arrival": "The Pans. White squares to the horizon, and a man measuring one of them.",
            "art": "island_pans",
            "residents": [
                {"id": "andreas", "name": "Andreas", "dialogue": "d_andreas"},
                {"id": "stamatis", "name": "Stamatis", "dialogue": "d_stamatis"},
            ],
            "captain": "t_saltman",
            "ground": {"table": "salt_flats", "blurb": "Cross the pans at low water."},
            "shop": [],
            "heal": True,
        },
        {
            "id": "steps", "name": "The Steps", "x": 0.68, "y": 0.66,
            "blurb": "A stair cut into the cliff, climbing to nothing anyone remembers.",
            "arrival": "The Steps. The stair starts below the waterline and does not explain itself.",
            "art": "island_steps",
            "residents": [
                {"id": "nikos", "name": "Nikos", "dialogue": "d_nikos"},
            ],
            "captain": "t_climber",
            "ground": {"table": "cliff_steps", "blurb": "Climb where the wind nests."},
            "shop": [],
            "heal": False,
        },
        {
            "id": "blackwater", "name": "the Black Water", "x": 0.52, "y": 0.32,
            "blurb": "A drowned cistern. The divers say the dark down there is older than the dark up here.",
            "arrival": "The Black Water. A hole in the island with the sea inside it.",
            "art": "island_blackwater",
            "residents": [
                {"id": "mira", "name": "Mira", "dialogue": "d_mira"},
                {"id": "eleni", "name": "Eleni", "dialogue": "d_eleni"},
            ],
            "captain": "t_diver",
            "ground": {"table": "cistern_caves", "blurb": "Dive the flooded galleries."},
            "shop": ["good_snare", "poultice"],
            "heal": True,
        },
        {
            "id": "lamp", "name": "The Lamp", "x": 0.76, "y": 0.16,
            "blurb": "The lighthouse rock. The lamp has been dark since the Quiet.",
            "arrival": "The Lamp. The tower holds its dark the way other towers hold their light.",
            "art": "island_lamp",
            "residents": [
                {"id": "keeper", "name": "The Keeper", "dialogue": "d_keeper"},
            ],
            "captain": "t_keeper",
            "ground": {"table": "lighthouse", "blurb": "Search the lamp ground."},
            "shop": [],
            "heal": False,
        },
    ],
    "routes": [
        {
            "id": "r_vathi_terraces", "name": "The Near Water",
            "from": "harbour", "to": "terraces",
            "via": [[0.22, 0.63]],
            "table": "open_water", "risk": 30,
        },
        {
            "id": "r_vathi_pans", "name": "The Shoal Channel",
            "from": "harbour", "to": "pans",
            "via": [[0.38, 0.66]],
            "table": "open_water", "risk": 35,
            "requires": "beat_kid",
            "hint": "Zoe knows the channel through the shoals. Beat her and she'll draw it.",
        },
        {
            "id": "r_terraces_pans", "name": "The Milk Water",
            "from": "terraces", "to": "pans",
            "via": [[0.32, 0.50]],
            "table": "open_water", "risk": 35,
            "requires": "beat_kid",
            "hint": "Zoe knows the channel through the shoals. Beat her and she'll draw it.",
        },
        {
            "id": "r_pans_steps", "name": "The Long Reach",
            "from": "pans", "to": "steps",
            "via": [[0.58, 0.62]],
            "table": "deep_channel", "risk": 35,
            "requires": "beat_farmer",
            "hint": "Dimitra's chart marks the reach past the pans. She doesn't hand it to strangers.",
        },
        {
            "id": "r_vathi_steps", "name": "The Outside",
            "from": "harbour", "to": "steps",
            "via": [[0.50, 0.80], [0.64, 0.76]],
            "table": "deep_channel", "risk": 45,
            "requires": "beat_climber",
            "hint": "Nikos sails the outside of the island alone. Beat him and it stops being his.",
        },
        {
            "id": "r_steps_blackwater", "name": "The Deep Channel",
            "from": "steps", "to": "blackwater",
            "via": [[0.62, 0.48]],
            "table": "deep_channel", "risk": 40,
            "requires": "beat_saltman",
            "hint": "Andreas charts the deep channel by the colour of the water. Beat him at his own game.",
        },
        {
            "id": "r_blackwater_lamp", "name": "The Dark Strait",
            "from": "blackwater", "to": "lamp",
            "via": [[0.64, 0.22]],
            "table": "night_strait", "risk": 45,
            "requires": "beat_diver",
            "hint": "Nobody sails to a dark lighthouse. Mira has been under it; beat her and she'll take you across the strait on the chart.",
        },
    ],
}


def main():
    content = json.loads(CONTENT.read_text())

    if "chart" in content:
        raise SystemExit("chart already present — its texts are the writer's now; "
                         "edit the content directly rather than re-running the bootstrap")

    content["version"] = 2
    content.pop("startMap", None)
    content["chart"] = CHART

    existing = {t["id"] for t in content["encounters"]}
    for table in SEA_TABLES:
        if table["id"] not in existing:
            content["encounters"].append(table)

    # Sanity: every reference resolves.
    tables = {t["id"] for t in content["encounters"]}
    dialogues = {d["id"] for d in content.get("dialogues", [])}
    trainers = {t["id"] for t in content["trainers"]}
    items = {i["id"] for i in content["items"]}
    islands = {i["id"] for i in CHART["islands"]}
    problems = []
    for island in CHART["islands"]:
        if island["ground"]["table"] not in tables:
            problems.append(f"{island['id']}: unknown table")
        if island.get("captain") and island["captain"] not in trainers:
            problems.append(f"{island['id']}: unknown captain")
        for r in island["residents"]:
            if r["dialogue"] not in dialogues:
                problems.append(f"{island['id']}: unknown dialogue {r['dialogue']}")
        for i in island.get("shop", []):
            if i not in items:
                problems.append(f"{island['id']}: unknown shop item {i}")
    for route in CHART["routes"]:
        if route["from"] not in islands or route["to"] not in islands:
            problems.append(f"{route['id']}: endpoint unknown")
        if route["table"] not in tables:
            problems.append(f"{route['id']}: unknown table")
    if problems:
        raise SystemExit("REJECTED:\n  " + "\n  ".join(problems))

    CONTENT.write_text(json.dumps(content, indent=1, ensure_ascii=False) + "\n")
    print(f"chart written: {len(CHART['islands'])} islands, {len(CHART['routes'])} routes, "
          f"{len(content['encounters'])} tables")


if __name__ == "__main__":
    main()
