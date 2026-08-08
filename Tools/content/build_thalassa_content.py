#!/usr/bin/env python3
"""Generate Resources/thalassa_content.json.

The stats are computed from a small table of design intent rather than typed out
one by one, so the roster stays internally consistent: a "bulky" creature is
bulky by the same amount everywhere, and rebalancing means changing one number
here rather than twenty-four in a JSON file.

    python3 Tools/content/build_thalassa_content.py
"""

import json
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "SwiftUI2048/Resources/thalassa_content.json"

# ---------------------------------------------------------------------------
# Type chart. Five types form a cycle; Salt sits outside it.
# ---------------------------------------------------------------------------
# sea -> ember -> grove -> stone -> wind -> sea
CYCLE = ["sea", "ember", "grove", "stone", "wind"]
chart = {t: {} for t in CYCLE + ["salt"]}

for i, attacker in enumerate(CYCLE):
    beats = CYCLE[(i + 1) % len(CYCLE)]
    loses = CYCLE[(i - 1) % len(CYCLE)]
    chart[attacker][beats] = 200
    chart[attacker][loses] = 50

# Salt dries things out and is scattered by wind. Deliberately asymmetric: a
# type that trades cleanly with everything is a type nobody thinks about.
chart["salt"].update({"sea": 200, "grove": 200, "stone": 50, "salt": 50})
for attacker in CYCLE:
    chart[attacker]["salt"] = 100
chart["wind"]["salt"] = 200
chart["sea"]["salt"] = 50

# ---------------------------------------------------------------------------
# Moves
# ---------------------------------------------------------------------------
def move(mid, name, mtype, power, accuracy, uses, blurb, effect=None):
    entry = {"id": mid, "name": name, "type": mtype, "power": power,
             "accuracy": accuracy, "uses": uses, "blurb": blurb}
    if effect:
        entry["effect"] = effect
    return entry

MOVES = [
    move("tackle",   "Tackle",     "stone", 35, 100, 30, "A plain shoulder charge."),
    move("scratch",  "Rake",       "grove", 35, 100, 30, "Quick and shallow."),
    move("splash",   "Douse",      "sea",   40,  95, 25, "A slap of cold water."),
    move("surge",    "Surge",      "sea",   65,  90, 12, "The sea arrives all at once."),
    move("undertow", "Undertow",   "sea",   80,  80,  8, "Something pulls you under."),
    move("pebble",   "Pebbledash", "stone", 45,  95, 20, "Small stones, thrown hard."),
    move("slab",     "Slabfall",   "stone", 75,  80, 10, "A slab comes loose."),
    move("gravel",   "Gravel Bite","stone", 55,  95, 15, "Grinding and patient."),
    move("thorn",    "Thornlash",  "grove", 50,  95, 20, "Old wood, sharp ends."),
    move("root",     "Rootgrip",   "grove", 70,  85, 10, "The ground takes hold."),
    move("bloom",    "Bloomburst", "grove", 85,  80,  6, "Everything opens at once."),
    move("spark",    "Cinder",     "ember", 45, 100, 20, "A handful of sparks."),
    move("scorch",   "Scorch",     "ember", 70,  85, 10, "Paint blisters."),
    move("kiln",     "Kilnbreath", "ember", 90,  75,  6, "Dry heat with weight behind it."),
    move("gust",     "Gust",       "wind",  40, 100, 25, "Enough to lean into."),
    move("squall",   "Squall",     "wind",  65,  90, 12, "Sideways rain."),
    move("gale",     "Gale",       "wind",  85,  80,  7, "The kind that takes roofs."),
    move("grit",     "Saltgrit",   "salt",  50,  95, 18, "It gets into everything."),
    move("brine",    "Brine",      "salt",  70,  85, 10, "Slow, thorough, unkind."),
    move("crust",    "Salt Crust", "salt",  85,  80,  6, "Everything stiffens."),
    move("harden",   "Harden",     "stone",  0, 100, 15, "Set your feet.",
         {"kind": "raiseDefence", "amount": 25}),
    move("sharpen",  "Whet",       "salt",   0, 100, 15, "Ready yourself.",
         {"kind": "raiseAttack", "amount": 25}),
    move("wither",   "Wither",     "grove",  0,  90, 12, "Take the strength out of it.",
         {"kind": "lowerAttack", "amount": 25}),
    move("erode",    "Erode",      "sea",    0,  90, 12, "Wear the edges off.",
         {"kind": "lowerDefence", "amount": 25}),
]

# ---------------------------------------------------------------------------
# Species
#
# A build shapes the four base stats; a tier scales them. Every creature is
# therefore comparable to every other, and a new one cannot accidentally be
# twice as good as the roster.
# ---------------------------------------------------------------------------
BUILDS = {
    "bruiser": (44, 52, 34, 38),   # hits hard, folds
    "bulwark": (56, 34, 54, 26),   # slow wall
    "swift":   (38, 42, 32, 56),   # fast, fragile
    "even":    (46, 42, 42, 40),   # no weakness, no edge
}
TIERS = {"base": 100, "evolved": 138, "loner": 118}

def species(sid, name, types, build, tier, catch, moves, blurb,
            evolves_to=None, evolves_at=None):
    hp, atk, dfn, spd = BUILDS[build]
    scale = TIERS[tier]
    entry = {
        "id": sid, "name": name, "types": types, "blurb": blurb,
        "baseHP": hp * scale // 100,
        "baseAttack": atk * scale // 100,
        "baseDefence": dfn * scale // 100,
        "baseSpeed": spd * scale // 100,
        "catchRate": catch,
        "moves": [{"move": m, "level": lv} for m, lv in moves],
        "art": sid,
    }
    if evolves_to:
        entry["evolvesTo"] = evolves_to
        entry["evolvesAt"] = evolves_at
    return entry

SPECIES = [
    # --- Sea (4): one line + two loners
    species("kymatis", "Kymatis", ["sea"], "swift", "base", 190,
            [("splash", 1), ("erode", 6), ("surge", 12), ("undertow", 22)],
            "A hand's-breadth of moving water that refuses to disperse.",
            "kymatra", 16),
    species("kymatra", "Kymatra", ["sea"], "swift", "evolved", 70,
            [("splash", 1), ("erode", 6), ("surge", 12), ("undertow", 20), ("gale", 30)],
            "Taller than a man and moving the wrong way up the beach."),
    species("nerid", "Nerid", ["sea"], "even", "loner", 120,
            [("splash", 1), ("gust", 8), ("surge", 15), ("squall", 24)],
            "Sings on the intake of breath. Nobody has learned the words."),
    species("thalassin", "Thalassin", ["sea", "salt"], "bulwark", "loner", 80,
            [("splash", 1), ("grit", 7), ("harden", 13), ("brine", 21)],
            "Carries its own tidepool. Will not be hurried."),

    # --- Stone (4)
    species("kalder", "Kalder", ["stone"], "bulwark", "base", 180,
            [("tackle", 1), ("harden", 5), ("pebble", 11), ("gravel", 20)],
            "A stone that has decided which way is downhill.",
            "marmara", 18),
    species("marmara", "Marmara", ["stone"], "bulwark", "evolved", 65,
            [("tackle", 1), ("harden", 5), ("pebble", 11), ("gravel", 18), ("slab", 28)],
            "Quarried once, and has not forgiven it."),
    species("petrion", "Petrion", ["stone", "ember"], "bruiser", "loner", 90,
            [("tackle", 1), ("spark", 9), ("pebble", 16), ("scorch", 25)],
            "Warm to the touch, always, on the shaded side too."),
    species("kalymna", "Kalymna", ["stone", "grove"], "even", "loner", 110,
            [("tackle", 1), ("scratch", 6), ("root", 14), ("slab", 26)],
            "A boulder that grew a fig tree and now goes where the roots go."),

    # --- Grove (4)
    species("elaia", "Elaia", ["grove"], "even", "base", 190,
            [("scratch", 1), ("wither", 7), ("thorn", 12), ("root", 21)],
            "Older than it looks, which is already very old.",
            "dendron", 17),
    species("dendron", "Dendron", ["grove"], "even", "evolved", 70,
            [("scratch", 1), ("wither", 7), ("thorn", 12), ("root", 19), ("bloom", 29)],
            "Walks between terraces at night and is back before dawn."),
    species("myrtia", "Myrtia", ["grove", "wind"], "swift", "loner", 130,
            [("scratch", 1), ("gust", 8), ("thorn", 15), ("squall", 23)],
            "Smells of crushed leaves. Never quite where you looked."),
    species("sykia", "Sykia", ["grove", "salt"], "bulwark", "loner", 95,
            [("scratch", 1), ("grit", 9), ("harden", 15), ("bloom", 27)],
            "Fruits out of season, and only near the shore."),

    # --- Ember (4)
    species("pyrsos", "Pyrsos", ["ember"], "bruiser", "base", 175,
            [("spark", 1), ("sharpen", 6), ("scorch", 13), ("kiln", 24)],
            "A signal fire that outlived the war it was lit for.",
            "kaminos", 18),
    species("kaminos", "Kaminos", ["ember"], "bruiser", "evolved", 60,
            [("spark", 1), ("sharpen", 6), ("scorch", 13), ("kiln", 22), ("slab", 31)],
            "Kiln-shaped, kiln-tempered, and entirely awake."),
    species("anthaki", "Anthaki", ["ember", "wind"], "swift", "loner", 115,
            [("spark", 1), ("gust", 7), ("squall", 16), ("scorch", 25)],
            "Embers that travel. The reason the far terrace burned."),
    species("lampas", "Lampas", ["ember", "salt"], "even", "loner", 100,
            [("spark", 1), ("grit", 8), ("brine", 17), ("kiln", 26)],
            "Burns with a green edge and leaves a white residue."),

    # --- Wind (4)
    species("anemos", "Anemos", ["wind"], "swift", "base", 185,
            [("gust", 1), ("sharpen", 6), ("squall", 12), ("gale", 23)],
            "The draught under a door that was bricked up years ago.",
            "zephyra", 16),
    species("zephyra", "Zephyra", ["wind"], "swift", "evolved", 65,
            [("gust", 1), ("sharpen", 6), ("squall", 12), ("gale", 21), ("bloom", 30)],
            "Arrives before the weather does, and is blamed for it."),
    species("boreas", "Boreas", ["wind", "stone"], "bulwark", "loner", 85,
            [("gust", 1), ("harden", 8), ("pebble", 16), ("gale", 27)],
            "Cold off the headland. Scours paint to bare wood."),
    species("aithra", "Aithra", ["wind", "sea"], "even", "loner", 105,
            [("gust", 1), ("splash", 7), ("surge", 15), ("squall", 24)],
            "Spray held up in air, going where it likes."),

    # --- Salt (4)
    species("halites", "Halites", ["salt"], "bulwark", "base", 180,
            [("grit", 1), ("harden", 6), ("brine", 14), ("crust", 25)],
            "Grew in the bottom of a pan nobody washed for forty years.",
            "almyra", 19),
    species("almyra", "Almyra", ["salt"], "bulwark", "evolved", 60,
            [("grit", 1), ("harden", 6), ("brine", 14), ("crust", 23), ("slab", 32)],
            "A shape the cistern made on purpose. Probably."),
    species("kryon", "Kryon", ["salt", "stone"], "bruiser", "loner", 90,
            [("grit", 1), ("tackle", 7), ("gravel", 16), ("crust", 26)],
            "Facets like a broken window. Cuts on the way past."),
    species("psathyra", "Psathyra", ["salt", "sea"], "swift", "loner", 125,
            [("grit", 1), ("splash", 8), ("erode", 15), ("brine", 24)],
            "Dissolves in fresh water and knows it. Stays near the shore."),
]

# ---------------------------------------------------------------------------
ITEMS = [
    {"id": "snare", "name": "Reed Snare", "kind": "snare", "price": 40, "power": 100,
     "blurb": "Woven wet, dried hard. Holds most things once.", "icon": "circle.hexagongrid"},
    {"id": "good_snare", "name": "Wire Snare", "kind": "snare", "price": 140, "power": 175,
     "blurb": "Salvaged wire. Holds most things twice.", "icon": "circle.hexagongrid.fill"},
    {"id": "salve", "name": "Olive Salve", "kind": "potion", "price": 30, "power": 30,
     "blurb": "Oil, wax and something bitter.", "icon": "cross.vial"},
    {"id": "poultice", "name": "Poultice", "kind": "potion", "price": 90, "power": 80,
     "blurb": "Boiled linen and herbs. Smells worse than it works.", "icon": "cross.case"},
]

ENCOUNTERS = [
    {"id": "shore", "minLevel": 3, "maxLevel": 6, "entries": [
        {"species": "kymatis", "weight": 40}, {"species": "psathyra", "weight": 25},
        {"species": "halites", "weight": 20}, {"species": "aithra", "weight": 15}]},
    {"id": "olive_path", "minLevel": 5, "maxLevel": 9, "entries": [
        {"species": "elaia", "weight": 40}, {"species": "myrtia", "weight": 25},
        {"species": "kalder", "weight": 20}, {"species": "anemos", "weight": 15}]},
    {"id": "salt_flats", "minLevel": 8, "maxLevel": 13, "entries": [
        {"species": "halites", "weight": 35}, {"species": "kryon", "weight": 25},
        {"species": "sykia", "weight": 20}, {"species": "lampas", "weight": 20}]},
    {"id": "cliff_steps", "minLevel": 11, "maxLevel": 16, "entries": [
        {"species": "boreas", "weight": 30}, {"species": "anemos", "weight": 25},
        {"species": "kalymna", "weight": 25}, {"species": "anthaki", "weight": 20}]},
    {"id": "cistern_caves", "minLevel": 14, "maxLevel": 20, "entries": [
        {"species": "thalassin", "weight": 30}, {"species": "marmara", "weight": 20},
        {"species": "nerid", "weight": 25}, {"species": "kryon", "weight": 25}]},
    {"id": "lighthouse", "minLevel": 18, "maxLevel": 24, "entries": [
        {"species": "petrion", "weight": 30}, {"species": "kaminos", "weight": 20},
        {"species": "zephyra", "weight": 25}, {"species": "almyra", "weight": 25}]},
]

TRAINERS = [
    {"id": "t_kid", "name": "Zoe", "blurb": "Nine, and entirely unafraid.",
     "intro": "\"I've got two. Bet you can't beat both.\"",
     "defeat": "\"Fine. FINE.\"", "flag": "beat_kid", "reward": 60, "art": "t_kid",
     "team": [{"species": "kymatis", "level": 5}, {"species": "elaia", "level": 6}]},
    {"id": "t_farmer", "name": "Dimitra", "blurb": "Holding a hoe she was not raised to hold.",
     "intro": "\"Mind the terraces. And me.\"",
     "defeat": "\"Go on, then.\"", "flag": "beat_farmer", "reward": 110, "art": "t_farmer",
     "team": [{"species": "elaia", "level": 9}, {"species": "kalder", "level": 10},
              {"species": "myrtia", "level": 9}]},
    {"id": "t_saltman", "name": "Andreas", "blurb": "Harbourmaster of a harbour with nothing to master.",
     "intro": "\"Nothing comes in. Nothing goes out. Including you.\"",
     "defeat": "\"Hm. Tide turns.\"", "flag": "beat_saltman", "reward": 170, "art": "t_saltman",
     "team": [{"species": "halites", "level": 13}, {"species": "kryon", "level": 14},
              {"species": "psathyra", "level": 13}]},
    {"id": "t_climber", "name": "Nikos", "blurb": "Fewer opinions, more rope.",
     "intro": "\"Steps are mine. Have been for years.\"",
     "defeat": "\"Take them, then.\"", "flag": "beat_climber", "reward": 230, "art": "t_climber",
     "team": [{"species": "boreas", "level": 17}, {"species": "anemos", "level": 16},
              {"species": "kalymna", "level": 17}]},
    {"id": "t_diver", "name": "Mira", "blurb": "Salt-bleached and quick.",
     "intro": "\"You came down here on purpose. That's something.\"",
     "defeat": "\"Alright. You're not useless.\"", "flag": "beat_diver", "reward": 300, "art": "t_diver",
     "team": [{"species": "thalassin", "level": 20}, {"species": "nerid", "level": 20},
              {"species": "kymatra", "level": 21}]},
    {"id": "t_keeper", "name": "The Keeper", "blurb": "Has kept the light burning with nothing to burn.",
     "intro": "\"The lamp has been lit for forty years. Show me why it should stay lit.\"",
     "defeat": "\"Then it stays lit. Go on up.\"", "flag": "beat_keeper", "reward": 500, "art": "t_keeper",
     "team": [{"species": "kaminos", "level": 24}, {"species": "almyra", "level": 24},
              {"species": "zephyra", "level": 25}, {"species": "petrion", "level": 26}]},
]

content = {
    "version": 1,
    "startMap": "harbour_town",
    "typeChart": {"multipliers": chart},
    "species": SPECIES,
    "moves": MOVES,
    "items": ITEMS,
    "encounters": ENCOUNTERS,
    "trainers": TRAINERS,
    "starters": ["kymatis", "elaia", "pyrsos"],
}

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(json.dumps(content, indent=2, ensure_ascii=False) + "\n")
print(f"{OUT.name}: {len(SPECIES)} species, {len(MOVES)} moves, "
      f"{len(TRAINERS)} trainers, {len(ENCOUNTERS)} encounter tables")
