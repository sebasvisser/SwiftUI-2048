#!/usr/bin/env python3
"""Merge the writer's chart texts into thalassa_content.json.

Validates coverage first — every island, every route, every sea table must be
addressed, locked routes must have hints — then writes texts only. Structure
(positions, gates, tables, risks) never changes here.
"""

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CONTENT = ROOT / "SwiftUI2048/Resources/thalassa_content.json"
WRITING = ROOT / "build/writing/thalassa_chart_writing.json"


def main():
    content = json.loads(CONTENT.read_text())
    writing = json.loads(WRITING.read_text())
    chart = content["chart"]
    problems = []

    islands = {i["id"]: i for i in chart["islands"]}
    routes = {r["id"]: r for r in chart["routes"]}
    tables = {t["id"]: t for t in content["encounters"]}

    for iid, island in islands.items():
        texts = writing.get("islands", {}).get(iid)
        if not texts:
            problems.append(f"island {iid}: no texts delivered")
            continue
        for key in ("name", "blurb", "arrival", "ground_blurb"):
            if not texts.get(key):
                problems.append(f"island {iid}: missing {key}")

    for rid, route in routes.items():
        texts = writing.get("routes", {}).get(rid)
        if not texts:
            problems.append(f"route {rid}: no texts delivered")
            continue
        if not texts.get("name"):
            problems.append(f"route {rid}: missing name")
        if route.get("requires") and not texts.get("hint"):
            problems.append(f"route {rid}: locked but no hint")

    for tid in ("open_water", "deep_channel", "night_strait"):
        texts = writing.get("sea_tables", {}).get(tid)
        if not texts or not texts.get("title") or not texts.get("intro"):
            problems.append(f"sea table {tid}: missing title/intro")

    for key in ("chart_drawn", "set_sail", "wipe_return", "first_light"):
        if not writing.get("misc", {}).get(key):
            problems.append(f"misc: missing {key}")

    if problems:
        print(f"REJECTED — {len(problems)} problem(s):")
        for p in problems:
            print("  !", p)
        sys.exit(1)

    for iid, texts in writing["islands"].items():
        islands[iid]["name"] = texts["name"]
        islands[iid]["blurb"] = texts["blurb"]
        islands[iid]["arrival"] = texts["arrival"]
        if islands[iid].get("ground"):
            islands[iid]["ground"]["blurb"] = texts["ground_blurb"]
    for rid, texts in writing["routes"].items():
        routes[rid]["name"] = texts["name"]
        if texts.get("hint"):
            routes[rid]["hint"] = texts["hint"]
    for tid, texts in writing["sea_tables"].items():
        tables[tid]["title"] = texts["title"]
        tables[tid]["intro"] = texts["intro"]
    chart["texts"] = {
        "chartDrawn": writing["misc"]["chart_drawn"],
        "setSail": writing["misc"]["set_sail"],
        "wipeReturn": writing["misc"]["wipe_return"],
        "firstLight": writing["misc"]["first_light"],
    }

    CONTENT.write_text(json.dumps(content, indent=1, ensure_ascii=False) + "\n")
    print("chart writing merged.")


if __name__ == "__main__":
    main()
