#!/usr/bin/env python3
"""Generate Resources/sunstone_content.json.

The whole design rests on the four abilities being both puzzle tools and combat
spells, so both halves are defined side by side here — an ability that clears
boulders is also the move that hurts things weak to Lift.

    python3 Tools/content/build_sunstone_content.py
"""

import json
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "SwiftUI2048/Resources/sunstone_content.json"

# ---------------------------------------------------------------------------
# Puzzle objects. Each kind is blocked -> passable by exactly one ability, so
# an obstacle teaches you which ability you are missing rather than which key.
# ---------------------------------------------------------------------------
def kind(kid, initial, states, transitions):
    return {"id": kid, "initial": initial, "states": states, "transitions": transitions}

OBJECT_KINDS = [
    kind("boulder", "idle",
         {"idle":    {"solid": True,  "flag": None, "sprite": "o_boulder",
                      "describe": "A fallen block, too heavy to shift by hand."},
          "cleared": {"solid": False, "flag": None, "sprite": None,
                      "describe": "You set the block down out of the way."}},
         {"idle": {"lift": "cleared"}}),

    kind("barrier", "idle",
         {"idle":    {"solid": True,  "flag": None, "sprite": "o_barrier",
                      "describe": "Dead thorn, packed solid across the gap."},
          "cleared": {"solid": False, "flag": None, "sprite": "o_ash",
                      "describe": "The thorn goes up fast and leaves grey ash."}},
         {"idle": {"scorch": "cleared"}}),

    kind("gap", "idle",
         {"idle":    {"solid": True,  "flag": None, "sprite": "o_gap",
                      "describe": "A dry channel, too wide to step over. A seed pod sits at the lip."},
          "bridged": {"solid": False, "flag": None, "sprite": "o_vine",
                      "describe": "The pod drinks and throws a vine across in seconds."}},
         {"idle": {"douse": "bridged"}}),

    kind("platform", "idle",
         {"idle":  {"solid": True,  "flag": None, "sprite": "o_platform",
                    "describe": "A slab floating just out of reach on still water."},
          "moved": {"solid": False, "flag": None, "sprite": "o_platform_near",
                    "describe": "One shove of air and the slab comes to you."}},
         {"idle": {"gale": "moved"}}),

    # The brazier is the exception: it never blocks, it sets a flag. Three of
    # them open the summit door, which gives the game one puzzle that is about
    # searching rather than about clearing.
    kind("brazier_a", "unlit",
         {"unlit": {"solid": False, "flag": None, "sprite": "o_brazier",
                    "describe": "A cold brazier. Old oil still in the bowl."},
          "lit":   {"solid": False, "flag": "lit_a", "sprite": "o_brazier_lit",
                    "describe": "It catches, and holds."}},
         {"unlit": {"scorch": "lit"}}),
    kind("brazier_b", "unlit",
         {"unlit": {"solid": False, "flag": None, "sprite": "o_brazier",
                    "describe": "A cold brazier, half full of rain."},
          "lit":   {"solid": False, "flag": "lit_b", "sprite": "o_brazier_lit",
                    "describe": "The water boils off, then it takes."}},
         {"unlit": {"scorch": "lit"}}),
    kind("brazier_c", "unlit",
         {"unlit": {"solid": False, "flag": None, "sprite": "o_brazier",
                    "describe": "The last brazier. Wind comes hard through here."},
          "lit":   {"solid": False, "flag": "lit_c", "sprite": "o_brazier_lit",
                    "describe": "Lit. Somewhere above, something heavy moves."}},
         {"unlit": {"scorch": "lit"}}),

    # Opened by the three braziers rather than by an ability.
    kind("summit_door", "shut",
         {"shut": {"solid": True, "flag": None, "sprite": "o_door_shut",
                   "describe": "Three cold sockets in the stone. Nothing turns."},
          "open": {"solid": False, "flag": None, "sprite": "o_door_open",
                   "describe": "The stone grinds back."}},
         {}),
]

# ---------------------------------------------------------------------------
MOVES = [
    {"id": "strike", "name": "Strike", "ability": None, "power": 22, "cost": 0,
     "blurb": "A plain hit. Costs nothing, which is the point."},
    {"id": "guard_strike", "name": "Shield Bash", "ability": None, "power": 18, "cost": 0,
     "blurb": "Heavy and slow."},
    {"id": "m_lift", "name": "Upheave", "ability": "lift", "power": 30, "cost": 4,
     "blurb": "The ground comes up under them."},
    {"id": "m_douse", "name": "Deluge", "ability": "douse", "power": 30, "cost": 4,
     "blurb": "More water than anything here has seen in years."},
    {"id": "m_scorch", "name": "Sear", "ability": "scorch", "power": 32, "cost": 5,
     "blurb": "Held heat, close range."},
    {"id": "m_gale", "name": "Downdraught", "ability": "gale", "power": 28, "cost": 4,
     "blurb": "Air with weight behind it."},
    {"id": "m_sweep", "name": "Sandstorm", "ability": "gale", "power": 18, "cost": 8,
     "sweeps": True, "blurb": "Everything in front of you at once."},
    {"id": "m_quake", "name": "Fault", "ability": "lift", "power": 20, "cost": 9,
     "sweeps": True, "blurb": "The whole floor answers."},
    {"id": "m_mend", "name": "Mend", "ability": "douse", "power": 0, "cost": 5,
     "heal": 34, "blurb": "Water where it is needed."},
]

FIGHTERS = [
    {"id": "sela", "name": "Sela", "blurb": "Walked up here on purpose. Nobody does that.",
     "maxHealth": 90, "maxEther": 24, "attack": 26, "defence": 20, "speed": 22,
     "moves": ["strike", "m_lift", "m_quake"], "art": "f_sela"},
    {"id": "orin", "name": "Orin", "blurb": "Keeps the terraces. Keeps his opinions.",
     "maxHealth": 110, "maxEther": 18, "attack": 22, "defence": 28, "speed": 14,
     "moves": ["guard_strike", "m_scorch"], "requires": "joined_orin", "art": "f_orin"},
    {"id": "tessa", "name": "Tessa", "blurb": "Came for the water and stayed for the argument.",
     "maxHealth": 78, "maxEther": 30, "attack": 20, "defence": 16, "speed": 26,
     "moves": ["strike", "m_douse", "m_mend"], "requires": "joined_tessa", "art": "f_tessa"},
    {"id": "brann", "name": "Brann", "blurb": "Talks to the wind. The wind mostly listens.",
     "maxHealth": 84, "maxEther": 26, "attack": 24, "defence": 18, "speed": 30,
     "moves": ["strike", "m_gale", "m_sweep"], "requires": "joined_brann", "art": "f_brann"},
]

ENEMIES = [
    {"id": "husk", "name": "Dry Husk", "blurb": "What is left when a thing stops being watered.",
     "health": 46, "attack": 16, "defence": 10, "speed": 12,
     "weakTo": "douse", "moves": ["strike"], "art": "e_husk"},
    {"id": "cinder", "name": "Cinderling", "blurb": "Small, hot, and entirely without plans.",
     "health": 38, "attack": 20, "defence": 8, "speed": 24,
     "weakTo": "douse", "resists": "scorch", "moves": ["strike"], "art": "e_cinder"},
    {"id": "shard", "name": "Stone Shard", "blurb": "Came off something larger and kept going.",
     "health": 62, "attack": 18, "defence": 24, "speed": 8,
     "weakTo": "gale", "resists": "lift", "moves": ["guard_strike"], "art": "e_shard"},
    {"id": "gust", "name": "Whistler", "blurb": "You hear it well before you see it.",
     "health": 44, "attack": 22, "defence": 12, "speed": 30,
     "weakTo": "lift", "resists": "gale", "moves": ["strike"], "art": "e_gust"},
    {"id": "drowned", "name": "Sump Thing", "blurb": "Lived in the cistern. Resents the light.",
     "health": 70, "attack": 24, "defence": 18, "speed": 14,
     "weakTo": "scorch", "resists": "douse", "moves": ["strike"], "art": "e_drowned"},
    {"id": "keeper", "name": "The Lamplighter", "blurb": "Kept the light. Will not be moved from it.",
     "health": 160, "attack": 30, "defence": 26, "speed": 20,
     "weakTo": None, "moves": ["strike", "guard_strike"], "art": "e_keeper"},
]

ENCOUNTERS = [
    {"id": "enc_road", "title": "On the Sun Road", "intro": "Two husks come out of the dry grass.",
     "enemies": ["husk", "husk"], "flag": "beat_road", "grants": "lift"},
    {"id": "enc_ember", "title": "The Ember Shrine", "intro": "The shrine is not empty.",
     "enemies": ["cinder", "cinder", "husk"], "flag": "beat_ember", "grants": "scorch",
     "reward": "joined_orin"},
    {"id": "enc_tide", "title": "The Tide Shrine", "intro": "Something is already in the water.",
     "enemies": ["drowned", "husk"], "flag": "beat_tide", "grants": "douse",
     "reward": "joined_tessa"},
    {"id": "enc_gale", "title": "The Gale Terrace", "intro": "The wind here has opinions.",
     "enemies": ["gust", "gust", "shard"], "flag": "beat_gale", "grants": "gale",
     "reward": "joined_brann"},
    {"id": "enc_deep", "title": "The Stone Deep", "intro": "The dark moves.",
     "enemies": ["shard", "shard", "drowned"], "flag": "beat_deep"},
    {"id": "enc_summit", "title": "The Summit", "intro": "\"The lamp has been out for a year. Say why you should light it.\"",
     "enemies": ["keeper", "cinder", "cinder"], "flag": "beat_keeper", "reward": "reached_summit"},
]

ENDINGS = [
    {"id": "end_full", "title": "The Lamp Relit",
     "requires": ["reached_summit", "lit_a", "lit_b", "lit_c"],
     "text": "You light the last socket and the lamp takes, slowly, the way old things do. "
             "From the terraces below it looks like a star that has come down to sit on the "
             "headland. Nobody comes up to thank you. They light their own fires instead, in "
             "answer, all the way down the coast, and that is better."},
    {"id": "end_summit", "title": "The Summit, Unlit",
     "requires": ["reached_summit"],
     "text": "The Lamplighter steps aside and the summit is yours, and cold. The sockets stay "
             "dark; you never found what feeds them. You stand a while in the wind, and then "
             "you go back down. The terraces are still there. That was always the point."},
]

content = {
    "version": 1,
    "startMap": "village",
    "objectKinds": OBJECT_KINDS,
    "fighters": FIGHTERS,
    "enemies": ENEMIES,
    "moves": MOVES,
    "encounters": ENCOUNTERS,
    "endings": ENDINGS,
}

OUT.parent.mkdir(parents=True, exist_ok=True)
OUT.write_text(json.dumps(content, indent=2, ensure_ascii=False) + "\n")
print(f"{OUT.name}: {len(OBJECT_KINDS)} object kinds, {len(FIGHTERS)} fighters, "
      f"{len(ENEMIES)} enemies, {len(MOVES)} moves, {len(ENCOUNTERS)} encounters, "
      f"{len(ENDINGS)} endings")
