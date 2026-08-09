#!/usr/bin/env python3
"""Merge the writer's scene texts into thalassa_content.json.

Coverage validated first: every look/find hotspot must be addressed, the sea
section must be complete, flotsam order preserved. Structure (positions,
kinds, sets) never changes here.
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / "SwiftUI2048/Resources/thalassa_content.json"
WRITING = ROOT / "build/writing/thalassa_scene_writing.json"


def main():
    content = json.loads(CONTENT.read_text())
    writing = json.loads(WRITING.read_text())
    chart = content["chart"]
    problems = []

    spots = {}
    for island in chart["islands"]:
        for scene in island.get("scenes", []):
            for spot in scene["hotspots"]:
                spots[f"{island['id']}/{scene['id']}/{spot['id']}"] = spot

    for key, spot in spots.items():
        if spot["kind"] in ("look", "find") and key not in writing.get("hotspots", {}):
            problems.append(f"hotspot {key}: no text delivered")
    for key in writing.get("hotspots", {}):
        if key not in spots:
            problems.append(f"writer addressed unknown hotspot {key}")
    for key in writing.get("labels", {}):
        if key not in spots:
            problems.append(f"writer labelled unknown hotspot {key}")

    sea = writing.get("sea", {})
    if len(sea.get("sightings", [])) < 6:
        problems.append("sea: fewer than six sightings")
    if len(sea.get("flotsam", [])) != len(chart["sea"]["flotsam"]):
        problems.append("sea: flotsam count changed")
    for field in ("steerShow", "steerSuccess", "steerFail"):
        if not sea.get(field):
            problems.append(f"sea: missing {field}")
    if not sea.get("paleOne", {}).get("intro") or not sea.get("paleOne", {}).get("title"):
        problems.append("sea: the Pale One is underdressed")

    if problems:
        print(f"REJECTED — {len(problems)} problem(s):")
        for p in problems:
            print("  !", p)
        sys.exit(1)

    for key, texts in writing["hotspots"].items():
        if texts.get("text"):
            spots[key]["text"] = texts["text"]
    for key, label in writing.get("labels", {}).items():
        spots[key]["label"] = label

    old = chart["sea"]
    old["sightings"] = sea["sightings"]
    for piece, new in zip(old["flotsam"], sea["flotsam"]):
        piece["text"] = new["text"]
    old["steerShow"] = sea["steerShow"]
    old["steerSuccess"] = sea["steerSuccess"]
    old["steerFail"] = sea["steerFail"]
    old["paleOne"]["title"] = sea["paleOne"]["title"]
    old["paleOne"]["intro"] = sea["paleOne"]["intro"]

    CONTENT.write_text(json.dumps(content, indent=1, ensure_ascii=False) + "\n")
    print("scene writing merged.")


if __name__ == "__main__":
    main()
