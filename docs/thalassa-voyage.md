# Thalassa: The Voyage

*The complete visual redo — why the walking world died and what replaced it.*

## The problem this solves

Thalassa launched as a tilemap game rendered in the same isometric language as
Sunstone. That made it a worse Sunstone: same blocks, same checker ground, same
pawn — but without the ability-gated puzzles that justify Sunstone's geometry.
Two games sharing one visual language means one of them is a skin.

The portfolio thesis is now **three games, three languages**:

| Game | World | Language |
|---|---|---|
| Salt and Rust | text | prose + painted stills + voice |
| Sunstone | isometric procedural | Monument Valley / Vesper sculpture |
| **Thalassa** | **the sea** | **a living nautical chart + painted vistas** |

## The idea

Thalassa is Greek for *the sea* — so the sea is the world. The player is a
small boat on a hand-drawn chart of the archipelago. There is no walking and
no grid. The verbs are:

- **Sail** — tap a connected island; the boat crosses along a rhumb line.
  Crossings are where wild creatures strike (one seeded roll per crossing).
- **Dock** — an island opens as a painted vista with its people and places.
- **Talk** — the writer's ten characters live on these islands. Dialogue is
  unchanged: same `TMDialogue` runner, same flags, same gift convention.
- **Hunt** — each island has a named *ground* (The Shallows, The Long Grass,
  The Pans, The Steps, The Black Water, The Lamp Ground). Exploring a ground
  is a deliberate encounter — hunting is intentional, not an ambush tax.
- **Challenge** — six local captains (the old trainers). Beating a captain
  wins **their chart**: routes they know open to you. Progression is literal
  cartography.

## Rules that carry over unchanged

- All content in `thalassa_content.json`, never Swift.
- All randomness through the injected `TMRandomSource`; the run stores its
  seed; a seeded test sees exact numbers.
- The whole run lives in `PKSaveState` (now v2: `islandID` replaces
  `mapID/x/y/facing`). Old saves are discarded, not migrated.
- Battles, capture, evolution, party, the type chart: untouched.

## The chart (content, not code)

```json
"chart": {
  "start": "harbour",
  "islands": [{
    "id": "harbour", "name": "Vathi", "x": 0.32, "y": 0.68,
    "blurb": "…", "arrival": "…", "art": "island_harbour",
    "residents": [{"id": "fotis", "name": "Fotis", "dialogue": "d_fotis"}],
    "captain": "t_kid",
    "ground": {"table": "shore", "blurb": "…"},
    "shop": ["snare", "salve"], "heal": true
  }],
  "routes": [{
    "id": "r_harbour_terraces", "name": "…",
    "from": "harbour", "to": "terraces",
    "via": [[0.38, 0.60]],
    "table": "olive_path", "risk": 35,
    "requires": null, "hint": "…"
  }]
}
```

- Island positions are unit coordinates; the chart view maps them to screen.
- A route's `table` is the **destination's** encounter table, so sailing
  toward danger *is* the difficulty curve, and every species stays catchable
  at sea even if the player never hunts.
- `requires` is a flag (usually `beat_*`); a locked route draws dimmed with
  its `hint`. The captains' levels (5 → 26) pace the chain.
- `risk` is the percent chance of one encounter per crossing, rolled once at
  a fixed fraction of the leg from the run's seeded stream.

## Geography

Six islands. The chain is gated by captains' charts; two shortcut straits are
optional rewards.

Canon note: the lamp has never gone out — the Keeper has minded it for forty
years, and the writer's ending is that it will not go out alone. Nothing on
the chart may ever show it dark.

```
        The Lamp (lighthouse, Keeper, 18–24)
           |            requires beat_diver
        Black Water (cistern, Mira + Eleni, 14–20)
           |            requires beat_saltman        \
        The Steps (cliff, Nikos, 11–16) — shortcut to Vathi after beat_climber
           |            requires beat_farmer
        The Pans (salt flats, Andreas + Stamatis, 8–13)
           |            requires beat_kid
        The Terraces (olive, Dimitra + Voula, 5–9)
           |            open
        Vathi (harbour, Fotis + Zoe, 3–6) — start, shop, heal
```

## The chart view (procedural, Canvas)

No image tiles. The sea, the lines, the lettering and the boat are drawn —
the same discipline as Sunstone's renderer, in a different language:

- Deep Aegean gradient; drifting wave glyphs (seeded placement, slow phase);
  pale shallows halo around each island.
- Rhumb lines as dashed arcs through `via` waypoints; a locked route is
  dimmed with a lock glyph and its hint on tap; the active crossing glows.
- The boat: painted sprite, gentle bob, heading-aware tilt, fading wake.
- Undiscovered islands are dotted outlines with no name — the chart fills in
  as you sail, which is the exploration made visible.
- A compass rose, drawn, anchoring the corner.
- All motion behind `accessibilityReduceMotion`; the boat still crosses
  (that is information), the water stops performing.

## Island vistas (painted, generated)

Each island is one painted scene (1536×864, the Salt and Rust pipeline) shown
full-bleed behind the island's actions. Chart markers are smaller keyed
illustrations chained from one anchor so the archipelago reads as one hand.
Battles are backed by the ground's painting, replacing the palette gradient —
a fight in the Black Water looks like the Black Water.

## The Town (the adventure layer)

An island is not a page of buttons; it is one or two **painted scenes you
stand in**. The scene painting fills the screen height and pans horizontally
under your finger — the Broken Sword mobile grammar — and everything you can
touch is a **hotspot**: a small breathing glow dot anchored to a point on the
painting (Return to Monkey Island's single-tap rule: no verbs, tapping a
thing does the obvious thing to it).

Hotspot kinds, all content, never code:

| kind | does |
|---|---|
| `person` | opens dialogue (and the captain's challenge, if they are one) |
| `ground` | hunt in the island's encounter table |
| `shop` | opens the trade sheet |
| `heal` | rest the party |
| `passage` | walk to another scene of the same island |
| `sail` | back to the chart |
| `look` | a writer's line in the log |
| `find` | once per run: a writer's line plus a small gift, then it is a `look` |

Coverage is enforced by test: every resident stands somewhere exactly once,
shop/heal/ground/captain hotspots exist iff the island offers them, scene 1
always has the boat (`sail`), and passages pair up.

The six ground-level battle backdrops double as each island's first scene —
the place you fight in is the place you were standing, which is continuity
for free. Five new paintings add the second rooms: the Pens, the Yard, the
Weigh-Shed, the Divers' Camp, and the Lamp Room.

## Favours (the RuneScape layer)

RuneScape's achievement diaries never pay a stat stick: every reward is a
**rule change** you can say out loud ("the Camelot teleport moved"). Each
captain grants one, alongside their chart:

| Captain | The rule that changes |
|---|---|
| Zoe | the bench rests the box, not only the party |
| Dimitra | olive salve heals half again |
| Andreas | a crossing you have already sailed gives up flotsam |
| Nikos | nothing on the water gets the drop on you again |
| Mira | snares hold far better in deep water |
| The Keeper | every island's find is back where it was left |

**Design rule, adopted verbatim: no captain reward may be a number on a
creature.** Levelling already does numbers. The favours are listed in the
Party screen, because a rule you cannot remember is a rule you do not have.

## The Crossing (the Fallout layer)

What made Fallout's overmap travel great: events on an interval, **shown
before they land** with a skill-gated chance to avoid them, variety beyond
combat, and rare special encounters as a reward for sailing a lot. Ported
into the Voyage's determinism:

- **Events are one weighted table**, after Fallout 2's `EncounterTable`:
  entries carry a relative `weight`, an optional `counter` (fires N times per
  run) and optional `requires` conditions, and the pool is **filtered by
  conditions before the weights are normalised** — so gating an event changes
  *what* you meet, never *how often*. A new sighting, a new legend, a
  crossing that only happens once you have caught twenty species: all JSON.
- Routes name a **risk tier** (`rare` … `frequent`) rather than a hand-typed
  integer, with the tier table in content.
- **Two gates, both deterministic.** The first is whether anything happens.
  The second is *how strongly* it triggered: a marginal roll is seen coming
  and offers **Meet it / Steer wide**; a strong one is simply on you. That is
  Fallout 2's rule that only a strongly-triggered encounter can ambush you,
  and it is what stops Steer wide being a formality.
- **Steer wide** succeeds iff your lead creature's speed beats the wild
  one's — the Outdoorsman check, no new randomness — and the card says so
  before you choose. Knowledge, not a gamble. A legend never ambushes: a set
  piece announces itself.
- A crossing **rests the party a little**, which removes the sail-home-to-use-
  the-bed tax without taking the bed's purpose away.
- **The Pale One**: sail the deep waters often enough and, once per run, one
  crossing meets something the tables would never have rolled — the same
  species the deep is full of, grown to a size the deep should not allow.
  Fallout's special encounter, earned by the odometer, not the dice. It is
  spent the moment it surfaces: met, outrun or fled, it does not come twice.
- Routes remember being sailed: a line you have crossed draws brighter, the
  way Fallout's map fills in.

## What was deleted

- `PKWorldControls.swift` (the d-pad) — there is nothing to walk on.
- `Resources/Maps/Thalassa/` — nine tilemap JSONs, gone.
- Thalassa's dependence on `TMWorld`, `ISOScene`, `ISOWorldView` — Sunstone
  keeps all three; Thalassa no longer imports a world it doesn't live in.
- Step-counter random ambushes. Encounters are now consented to (grounds) or
  risked knowingly (crossings).

## Save v2

`islandID` + everything that already existed (party, box, inventory, coin,
flags, seen/caught, steps → now counts crossings, battlesWon, seed). Version
bumped to 2; the store's version check already discards older shapes.
