#!/usr/bin/env python3
"""Turn Thalassa's sea section into one weighted event table, and author the
captains' favours.

After Fallout 2's EncounterTable: entries carry a relative weight, an
optional counter (fires N times per run) and optional requires conditions,
and the pool is filtered by conditions BEFORE weights are normalised. The
writer's lines are preserved verbatim — this only changes their shape.

Idempotent: refuses to run once the events exist.
"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / "SwiftUI2048/Resources/thalassa_content.json"

# Risk integers, retired in favour of named tiers a writer can hold in mind.
TIER_FOR_RISK = {30: "common", 35: "common", 40: "frequent", 45: "frequent"}

FAVOURS = [
    {
        "id": "f_bench", "flag": "beat_kid", "name": "Zoe's rounds",
        "detail": "She does the harbour rounds for you. The bench rests everything you own, "
                  "not only what you carry.",
    },
    {
        "id": "f_salve", "flag": "beat_farmer", "name": "Dimitra's leaf",
        "detail": "She names the leaf. Olive salve does half again what it did.",
    },
    {
        "id": "f_flotsam", "flag": "beat_saltman", "name": "Andreas's eye for water",
        "detail": "You read the colour of water the way he does. Crossings you have "
                  "already sailed give up what they are holding.",
    },
    {
        "id": "f_wide", "flag": "beat_climber", "name": "Nikos's outside line",
        "detail": "You learn how he runs the outside. Nothing on the water gets the drop "
                  "on you again.",
    },
    {
        "id": "f_snare", "flag": "beat_diver", "name": "Mira's weighting",
        "detail": "She weights your snares for depth. They hold far better in the deep.",
    },
    {
        "id": "f_recharge", "flag": "beat_keeper", "name": "The Keeper's round",
        "detail": "Somebody has been through every island, putting things back where "
                  "they were left. Search them again.",
    },
]


def main():
    content = json.loads(CONTENT.read_text())
    chart = content["chart"]
    sea = chart["sea"]

    if "events" in sea:
        raise SystemExit("the sea is already a table")

    events = []

    # A creature is the common case, and stays the route's own table.
    events.append({"id": "e_creature", "kind": "creature", "weight": 100})

    # The writer's sightings, each its own entry so any one of them can later
    # grow a condition or a counter without touching the others.
    for index, line in enumerate(sea["sightings"]):
        events.append({
            "id": f"e_sighting_{index + 1}", "kind": "sighting",
            "weight": 9, "text": line,
        })

    for index, piece in enumerate(sea["flotsam"]):
        entry = {
            "id": f"e_flotsam_{index + 1}", "kind": "flotsam",
            "weight": 8, "text": piece["text"],
        }
        if piece.get("item"):
            entry["item"] = piece["item"]
        if piece.get("coin"):
            entry["coin"] = piece["coin"]
        events.append(entry)

    # The legend, no longer a branch in Swift: an ordinary entry that outweighs
    # everything, fires once, and only in deep water past the odometer. The
    # second and third legends now cost a JSON edit each.
    pale = sea["paleOne"]
    events.append({
        "id": "e_pale_one", "kind": "special",
        "weight": 100000, "counter": 1,
        "species": pale["species"], "level": pale["level"],
        "title": pale["title"], "text": pale["intro"],
        "requires": {
            "deepCrossings": pale["after"],
            "tables": ["deep_channel", "night_strait"],
        },
    })

    chart["sea"] = {
        "events": events,
        "steerShow": sea["steerShow"],
        "steerSuccess": sea["steerSuccess"],
        "steerFail": sea["steerFail"],
        "ambush": "It is alongside before the boat can answer.",
        "tiers": {"none": 0, "rare": 5, "uncommon": 15, "common": 30, "frequent": 50},
    }
    chart["favours"] = FAVOURS

    for route in chart["routes"]:
        tier = TIER_FOR_RISK.get(route.get("risk", 0))
        if tier:
            route["tier"] = tier
            route.pop("risk", None)

    problems = []
    species = {s["id"] for s in content["species"]}
    items = {i["id"] for i in content["items"]}
    trainer_flags = {t["flag"] for t in content["trainers"]}
    for event in events:
        if event["kind"] == "special" and event.get("species") not in species:
            problems.append(f"{event['id']}: unknown species")
        if event.get("item") and event["item"] not in items:
            problems.append(f"{event['id']}: unknown item")
        if event["weight"] <= 0:
            problems.append(f"{event['id']}: weightless")
    for favour in FAVOURS:
        if favour["flag"] not in trainer_flags:
            problems.append(f"{favour['id']}: '{favour['flag']}' is nobody's flag")
    for route in chart["routes"]:
        if "tier" not in route and not route.get("risk"):
            problems.append(f"{route['id']}: no risk at all")
    if problems:
        raise SystemExit("REJECTED:\n  " + "\n  ".join(problems))

    CONTENT.write_text(json.dumps(content, indent=1, ensure_ascii=False) + "\n")
    print(f"sea is a table now: {len(events)} events, {len(FAVOURS)} favours, "
          f"{sum(1 for r in chart['routes'] if 'tier' in r)} routes on named tiers")


if __name__ == "__main__":
    main()
