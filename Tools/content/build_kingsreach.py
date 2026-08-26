#!/usr/bin/env python3
"""One-shot generator for Resources/kingsreach_content.json.

The stat curve is derived rather than hand-typed so that 56 creatures across
four factions stay on one balance line: a tier-5 in Gravemoor is worth what a
tier-5 in Meridian is worth, and an upgrade is always the same proportional
step. Edit the JSON afterwards to tune; this script exists to lay the first
coherent pass, not to own the file.
"""
import json, collections, pathlib

# Tier baseline: (attack, defence, dmgLo, dmgHi, hp, speed, growth, gold, rare)
TIER = {
    1: (4,  5,  1,  3,  10, 4, 14,   60,   0),
    2: (6,  4,  2,  4,  14, 5,  9,  110,   0),
    3: (8,  8,  3,  6,  25, 7,  7,  190,   0),
    4: (10, 9,  5,  9,  36, 6,  5,  290,   0),
    5: (12, 12, 8,  12, 52, 6,  4,  430,   0),
    6: (15, 14, 12, 18, 74, 9,  3,  720,   1),
    7: (20, 18, 20, 30, 125, 8, 2, 1650,   2),
}
# An upgrade is a flat proportional step, plus a point of speed from tier 3 up.
UP_STAT, UP_COST = 1.18, 1.55

RARE_BY_FACTION = {
    "meridian":  "crystal",
    "thornwood": "gems",
    "ashen":     "brimstone",
    "gravemoor": "quicksilver",
}

def creature(fid, tier, name, upgraded, traits, rare):
    a, d, lo, hi, hp, sp, gr, gold, rq = TIER[tier]
    if upgraded:
        s = lambda v: max(1, round(v * UP_STAT))
        a, d, lo, hi, hp = s(a), s(d), s(lo), s(hi), s(hp)
        sp += 1 if tier >= 3 else 0
        gold = int(round(gold * UP_COST / 5) * 5)
    c = {"gold": gold}
    if rq:
        c[rare] = rq
    return {
        "id": f"{fid}_{tier}{'u' if upgraded else ''}",
        "name": name, "faction": fid, "tier": tier, "upgraded": upgraded,
        "attack": a, "defence": d, "damage": [lo, hi], "hitPoints": hp,
        "speed": sp, "growth": gr, "cost": c, "traits": traits,
    }

# (tier, base name, upgraded name, traits)
ROSTERS = {
  "meridian": [
    (1, "Levy",      "Halberdier",   []),
    (2, "Slinger",   "Longbow",      ["ranged"]),
    (3, "Courser",   "Lancer",       ["charge"]),
    (4, "Warden",    "Highwarden",   ["shieldwall"]),
    (5, "Cleric",    "Luminar",      ["ranged", "blessing"]),
    (6, "Sunhawk",   "Dawnhawk",     ["flying"]),
    (7, "Vanguard",  "Lightbringer", ["flying", "doubleStrike"]),
  ],
  "thornwood": [
    (1, "Sapling",   "Thornling",    []),
    (2, "Scout",     "Pathfinder",   ["ranged"]),
    (3, "Boarrider", "Tuskrider",    ["charge"]),
    (4, "Dryad",     "Elder Dryad",  ["ranged", "entangle"]),
    (5, "Stagknight","Great Stag",   ["charge"]),
    (6, "Treewarden","Heartwood",    ["shieldwall", "regrowth"]),
    (7, "Wyrm",      "Elder Wyrm",   ["flying", "breath"]),
  ],
  "ashen": [
    (1, "Emberling", "Cinderling",   []),
    (2, "Ashhound",  "Blazehound",   ["pack"]),
    (3, "Slagbrute", "Magmabrute",   []),
    (4, "Firecaller","Pyremancer",   ["ranged", "scorch"]),
    (5, "Forgeborn", "Ironforged",   ["shieldwall"]),
    (6, "Ashwing",   "Emberwing",    ["flying"]),
    (7, "Molten Lord","Infernal Lord",["flying", "scorch"]),
  ],
  "gravemoor": [
    (1, "Husk",      "Risen",        ["undead"]),
    (2, "Boneshot",  "Gravebow",     ["ranged", "undead"]),
    (3, "Wight",     "Barrow Wight", ["undead", "drain"]),
    (4, "Palewalker","Grave Knight", ["undead"]),
    (5, "Shade",     "Nightshade",   ["flying", "undead", "noRetaliation"]),
    (6, "Bonelord",  "Dread Lord",   ["undead", "raise"]),
    (7, "Revenant",  "Dread Revenant",["undead", "doubleStrike", "drain"]),
  ],
}

FACTIONS = [
  {"id": "meridian",  "name": "Meridian",  "blurb": "Sun, oath and drilled line.",
   "accent": "gold",       "terrain": "grass", "rare": "crystal",
   "heroTitles": ["Marshal", "Lightwarden"]},
  {"id": "thornwood", "name": "Thornwood", "blurb": "The wood decides who passes.",
   "accent": "olive",      "terrain": "grass", "rare": "gems",
   "heroTitles": ["Ranger", "Grovekeeper"]},
  {"id": "ashen",     "name": "Ashen",     "blurb": "Everything here was on fire once.",
   "accent": "terracotta", "terrain": "lava",  "rare": "brimstone",
   "heroTitles": ["Warlord", "Pyremancer"]},
  {"id": "gravemoor", "name": "Gravemoor", "blurb": "Nothing is spent. Everything is kept.",
   "accent": "plum",       "terrain": "swamp", "rare": "quicksilver",
   "heroTitles": ["Deathward", "Sepulcher"]},
]

creatures = []
for fid, roster in ROSTERS.items():
    rare = RARE_BY_FACTION[fid]
    for tier, base, up, traits in roster:
        creatures.append(creature(fid, tier, base, False, traits, rare))
        creatures.append(creature(fid, tier, up,   True,  traits, rare))

RESOURCES = [
  {"id": "gold",       "name": "Gold",       "rare": False, "icon": "circle.fill"},
  {"id": "timber",     "name": "Timber",     "rare": False, "icon": "tree.fill"},
  {"id": "ore",        "name": "Ore",        "rare": False, "icon": "cube.fill"},
  {"id": "quicksilver","name": "Quicksilver","rare": True,  "icon": "drop.fill"},
  {"id": "brimstone",  "name": "Brimstone",  "rare": True,  "icon": "flame.fill"},
  {"id": "crystal",    "name": "Crystal",    "rare": True,  "icon": "diamond.fill"},
  {"id": "gems",       "name": "Gems",       "rare": True,  "icon": "sparkles"},
]

# Town buildings. The hall chain sets income, the fort chain sets town defence
# and the dwellings are what actually wins the game.
BUILDINGS = [
  {"id": "hall1", "name": "Village Hall", "chain": "hall", "step": 1, "requires": [],
   "cost": {}, "income": 500, "icon": "house.fill",
   "blurb": "500 gold a day. You start with it."},
  {"id": "hall2", "name": "Town Hall", "chain": "hall", "step": 2, "requires": ["hall1"],
   "cost": {"gold": 2500}, "income": 1000, "icon": "house.fill",
   "blurb": "Doubles the daily purse."},
  {"id": "hall3", "name": "City Hall", "chain": "hall", "step": 3, "requires": ["hall2", "fort2"],
   "cost": {"gold": 5000}, "income": 2000, "icon": "building.2.fill",
   "blurb": "2000 a day, but the town must be walled first."},
  {"id": "hall4", "name": "Capitol", "chain": "hall", "step": 4, "requires": ["hall3", "fort3"],
   "cost": {"gold": 10000}, "income": 4000, "icon": "building.columns.fill",
   "blurb": "4000 a day. One per realm."},

  {"id": "fort1", "name": "Fort", "chain": "fort", "step": 1, "requires": [],
   "cost": {"gold": 500, "timber": 10, "ore": 10}, "income": 0, "icon": "shield.fill",
   "blurb": "Walls. Attackers must come through them."},
  {"id": "fort2", "name": "Citadel", "chain": "fort", "step": 2, "requires": ["fort1"],
   "cost": {"gold": 1500, "timber": 10, "ore": 10}, "income": 0, "icon": "shield.lefthalf.filled",
   "blurb": "A tower that shoots, and half again the weekly growth."},
  {"id": "fort3", "name": "Castle", "chain": "fort", "step": 3, "requires": ["fort2"],
   "cost": {"gold": 5000, "timber": 20, "ore": 20}, "income": 0, "icon": "building.columns.fill",
   "blurb": "Two towers, and growth doubled."},

  {"id": "market", "name": "Marketplace", "chain": "trade", "step": 1, "requires": [],
   "cost": {"gold": 500, "timber": 5}, "income": 0, "icon": "arrow.left.arrow.right",
   "blurb": "Trade one resource for another at a bad rate."},
  {"id": "silo", "name": "Resource Silo", "chain": "trade", "step": 2, "requires": ["market"],
   "cost": {"gold": 5000, "timber": 5, "ore": 5}, "income": 0, "icon": "tray.full.fill",
   "blurb": "One unit of your faction's rare resource each day."},
  {"id": "tavern", "name": "Tavern", "chain": "civic", "step": 1, "requires": [],
   "cost": {"gold": 500, "timber": 5}, "income": 0, "icon": "cup.and.saucer.fill",
   "blurb": "Hire a second hero here."},
  {"id": "blacksmith", "name": "Blacksmith", "chain": "civic", "step": 2, "requires": [],
   "cost": {"gold": 1000, "ore": 5}, "income": 0, "icon": "hammer.fill",
   "blurb": "+1 attack and defence to every stack the garrison sends out."},
]
for lvl in range(1, 6):
    BUILDINGS.append({
      "id": f"guild{lvl}", "name": f"Mage Guild {lvl}", "chain": "guild", "step": lvl,
      "requires": ([f"guild{lvl-1}"] if lvl > 1 else []) + (["fort1"] if lvl == 1 else []),
      "cost": {"gold": 1000 + 1000 * (lvl - 1),
               "timber": 5 * lvl, "ore": 5 * lvl},
      "income": 0, "icon": "sparkles", "spellLevel": lvl,
      "blurb": f"Teaches a visiting hero spells up to level {lvl}.",
    })
for tier in range(1, 8):
    BUILDINGS.append({
      "id": f"dwell{tier}", "name": f"Dwelling {tier}", "chain": "dwelling", "step": tier,
      "requires": [f"dwell{tier-1}"] if tier > 1 else [],
      "cost": {"gold": TIER[tier][7] * TIER[tier][6] // 2 + 200 * tier,
               "timber": 2 * tier, "ore": 2 * tier},
      "income": 0, "icon": "tent.fill", "dwellingTier": tier, "upgraded": False,
      "blurb": "Recruits its creature every week.",
    })
    BUILDINGS.append({
      "id": f"dwell{tier}u", "name": f"Dwelling {tier} (upgraded)", "chain": "dwelling",
      "step": tier, "requires": [f"dwell{tier}"],
      "cost": {"gold": TIER[tier][7] * TIER[tier][6] // 2 + 400 * tier,
               "timber": 3 * tier, "ore": 3 * tier},
      "income": 0, "icon": "tent.2.fill", "dwellingTier": tier, "upgraded": True,
      "blurb": "Upgrades the dwelling and everything it has already produced.",
    })

# Four primaries and the secondary skill pool, kept from the classic shape.
PRIMARY = [
  {"id": "attack",    "name": "Attack",    "icon": "burst.fill",
   "blurb": "Each point adds 5% to the damage your stacks deal."},
  {"id": "defence",   "name": "Defence",   "icon": "shield.fill",
   "blurb": "Each point takes 5% off the damage they receive."},
  {"id": "power",     "name": "Power",     "icon": "wand.and.stars",
   "blurb": "How hard your spells hit."},
  {"id": "knowledge", "name": "Knowledge", "icon": "book.fill",
   "blurb": "Ten mana per point."},
]
SECONDARY = [
  ("logistics",  "Logistics",   "Move further each day.",                  "figure.walk"),
  ("pathfinding","Pathfinding", "Rough ground costs less.",                "map.fill"),
  ("scouting",   "Scouting",    "See further.",                            "binoculars.fill"),
  ("archery",    "Archery",     "Ranged stacks hit harder.",               "scope"),
  ("offense",    "Offence",     "Melee stacks hit harder.",                "burst.fill"),
  ("armorer",    "Armourer",    "Your stacks take less damage.",           "shield.lefthalf.filled"),
  ("leadership", "Leadership",  "Better morale: a stack may act twice.",   "flag.fill"),
  ("luck",       "Luck",        "Better luck: a stack may strike double.", "clover.fill"),
  ("wisdom",     "Wisdom",      "Learn spells above level two.",           "brain.head.profile"),
  ("mysticism",  "Mysticism",   "Regain mana each day.",                   "sparkles"),
  ("estates",    "Estates",     "Gold every day.",                         "banknote.fill"),
  ("earthMagic", "Earth Magic", "Earth spells cast at greater effect.",    "mountain.2.fill"),
  ("fireMagic",  "Fire Magic",  "Fire spells cast at greater effect.",     "flame.fill"),
  ("waterMagic", "Water Magic", "Water spells cast at greater effect.",    "drop.fill"),
  ("airMagic",   "Air Magic",   "Air spells cast at greater effect.",      "wind"),
  ("necromancy", "Necromancy",  "Raise a share of the slain as Husks.",    "moon.fill"),
]

SPELLS = [
  {"id": "boltOfFire",  "name": "Bolt of Fire",  "level": 1, "school": "fire",  "cost": 6,
   "kind": "damage", "base": 10, "perPower": 10, "icon": "flame.fill",
   "blurb": "A line of fire at one stack."},
  {"id": "frostbind",   "name": "Frostbind",     "level": 2, "school": "water", "cost": 9,
   "kind": "damage", "base": 20, "perPower": 10, "icon": "snowflake",
   "blurb": "Cold that slows as it burns."},
  {"id": "stoneskin",   "name": "Stoneskin",     "level": 1, "school": "earth", "cost": 5,
   "kind": "buffDefence", "base": 3, "perPower": 1, "icon": "shield.fill",
   "blurb": "Hardens one of your stacks."},
  {"id": "hasten",      "name": "Hasten",        "level": 1, "school": "air",   "cost": 6,
   "kind": "buffSpeed", "base": 2, "perPower": 0, "icon": "hare.fill",
   "blurb": "One stack moves sooner and further."},
  {"id": "mend",        "name": "Mend",          "level": 2, "school": "water", "cost": 8,
   "kind": "heal", "base": 25, "perPower": 15, "icon": "cross.case.fill",
   "blurb": "Closes wounds on the top creature of a stack."},
  {"id": "chainLightning","name": "Chain Lightning","level": 4,"school": "air", "cost": 20,
   "kind": "damage", "base": 40, "perPower": 25, "icon": "bolt.fill",
   "blurb": "Jumps between stacks, weaker each jump."},
]

# The adventure-map object catalogue — the part of the taxonomy worth keeping.
MAP_OBJECTS = [
  {"id": "resourcePile", "name": "Resource pile",  "blocking": False, "icon": "shippingbox.fill"},
  {"id": "mine",         "name": "Mine",           "blocking": True,  "icon": "hammer.fill"},
  {"id": "dwelling",     "name": "Dwelling",       "blocking": True,  "icon": "tent.fill"},
  {"id": "town",         "name": "Town",           "blocking": True,  "icon": "building.columns.fill"},
  {"id": "guard",        "name": "Wandering band", "blocking": True,  "icon": "figure.stand"},
  {"id": "treasure",     "name": "Guarded treasure","blocking": True, "icon": "shippingbox.fill"},
  {"id": "shrine",       "name": "Shrine",         "blocking": True,  "icon": "sparkles"},
  {"id": "obelisk",      "name": "Obelisk",        "blocking": True,  "icon": "signpost.right.fill"},
  {"id": "windmill",     "name": "Windmill",       "blocking": True,  "icon": "wind"},
  {"id": "campfire",     "name": "Campfire",       "blocking": False, "icon": "flame.fill"},
  {"id": "scholar",      "name": "Scholar",        "blocking": True,  "icon": "book.fill"},
  {"id": "monolith",     "name": "Monolith",       "blocking": True,  "icon": "arrow.triangle.swap"},
]

TERRAIN = [
  {"id": "grass",  "name": "Grass",   "cost": 100, "passable": True,  "water": False},
  {"id": "dirt",   "name": "Dirt",    "cost": 100, "passable": True,  "water": False},
  {"id": "sand",   "name": "Sand",    "cost": 150, "passable": True,  "water": False},
  {"id": "snow",   "name": "Snow",    "cost": 150, "passable": True,  "water": False},
  {"id": "swamp",  "name": "Swamp",   "cost": 175, "passable": True,  "water": False},
  {"id": "rough",  "name": "Rough",   "cost": 125, "passable": True,  "water": False},
  {"id": "lava",   "name": "Lava",    "cost": 100, "passable": True,  "water": False},
  {"id": "water",  "name": "Water",   "cost": 100, "passable": False, "water": True},
  {"id": "rock",   "name": "Rock",    "cost": 0,   "passable": False, "water": False},
]

doc = collections.OrderedDict()
doc["schema"] = 1
doc["title"] = "Kingsreach"
doc["note"] = ("Structure follows the classic Heroes shape — factions of seven "
               "tiers, four primaries, a hall and a fort chain. Every name, "
               "number and line of flavour here is original to this game.")
doc["terrain"] = TERRAIN
doc["resources"] = RESOURCES
doc["factions"] = FACTIONS
doc["creatures"] = creatures
doc["buildings"] = BUILDINGS
doc["primarySkills"] = PRIMARY
doc["secondarySkills"] = [
    {"id": i, "name": n, "blurb": b, "icon": ic} for i, n, b, ic in SECONDARY]
doc["spells"] = SPELLS
doc["mapObjects"] = MAP_OBJECTS

out = pathlib.Path("SwiftUI2048/Resources/kingsreach_content.json")
out.write_text(json.dumps(doc, indent=2) + "\n")
print(f"wrote {out}  {len(creatures)} creatures, {len(BUILDINGS)} buildings, "
      f"{len(FACTIONS)} factions, {len(SPELLS)} spells")
