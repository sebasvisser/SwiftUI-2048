# Salt and Rust — design document

A node-graph RPG in the spirit of Fallout 1: exploration through knowledge,
quests with multiple solutions, deterministic skill checks, rare and lethal
combat, several endings. Target play length **3–5 hours**.

Built inside the existing multi-game app as one more entry in the Games
library, reusing the Compass Design System.

---

## 1. The core decision

**No tilemap. No sprites.** The world is a graph of ~21 location nodes, each a
short prose scene with exits, NPCs, and objects. This removes the art pipeline
entirely — the part that kills solo RPGs — and keeps every system that actually
creates depth: dialogue, skill checks, quests, combat, builds, endings.

**The world opens through what you learn, not where you walk.** Rumors,
documents, and NPC trust set flags; flags unlock new map nodes and new dialogue
options. Exploration and discovery are conversational, not spatial.

---

## 2. Premise

Forty years after **the Quiet** — not a war, just every system failing at once —
you arrive at **Cape Vela**, a Mediterranean coastal town whose cistern is
turning brackish. The town has one season left.

Under the headland is **the Deepwater**: a sealed pre-Quiet listening station
with, if the rumors are true, a working desalination plant.

You are a **diviner** — an itinerant water-finder. Everyone wants you to find
the water. Nobody agrees on who should get it.

**The question the game asks: who gets the water?**

---

## 3. Factions

| Faction | Voice | Wants | Cost |
|---|---|---|---|
| **The Harbour** | Mayor Sofia Kallas | Central control, strict rationing | Order bought with quiet authoritarianism |
| **The Grove** | Old Yannis | Water for the olive terraces | Tradition preserved, the town shrinks |
| **The Divers** | Mira | Open the Deepwater, sell access | A boom, then exploitation |
| **VELA** | the station itself | To complete its original directive | Not human, not hostile, not safe |

Reputation with each faction is a signed integer, moved by choices. It gates
dialogue, companions, and endings.

---

## 4. Character

### Skills (four, deliberately few)

| Skill | Covers |
|---|---|
| **NERVE** | Intimidation, resolve, forcing doors, combat nerve |
| **TONGUE** | Persuasion, lies, haggling |
| **CRAFT** | Machines, locks, electronics, repair |
| **LORE** | History, medicine, reading pre-Quiet documents |

Start at 1 each, 2 points to allocate. Max 6. Points from level-ups and a few
one-off rewards. Roughly 10–12 points across a full run — **you cannot max
everything**, which is the entire point.

### Deterministic checks

A check is `skill >= threshold`. **No dice.** Locked options are *shown, greyed,
with their requirement visible* (`[CRAFT 4] Rewire the junction box`).

This is a deliberate design decision:

- Success reflects **your build**, not luck.
- No save-scumming, so no incentive to fight the save system.
- Seeing locked options is itself content — it advertises other builds and
  drives replay.

### Health and wounds

Health does not regenerate on its own. Healing costs items or NPC favours.
Wounds persist across scenes, which makes avoiding combat a real strategy.

---

## 5. World

21 nodes across 4 areas.

**Cape Vela** (8) — Harbour, Square, Taverna, Cistern House, Chapel, Workshop,
Grove Road, Mayor's House
**The Grove** (4) — Lower Terraces, Farmhouse, Dry Well, Shrine
**The Wreck** (3) — Beach, Hull, Captain's Cabin
**The Deepwater** (6) — Blast Door, Dormitory, Pump Hall, Archive, Control Room,
VELA Core

Nodes unlock via flags, not walking. Learning *about* the Dry Well is what puts
it on your map.

---

## 6. Cast

16 NPCs. Every one appears in at least two quests — a character reused three
times feels more alive than three characters used once.

Sofia Kallas (mayor) · Old Yannis (elder) · Mira (diver) · Petros (taverna) ·
Elena (doctor) · Kostas (mechanic) · Father Nikos · Dimitra (Yannis's daughter) ·
Andreas (harbourmaster) · Zoe (child, rumor-monger) · Stavros (enforcer) ·
Old Maria (hermit) · Captain Ilias (wreck survivor) · Theo (archive recordings,
dead) · VELA (station intelligence) · Nikos the Diver

**Companions (2):** Mira and Kostas can accompany you into the Deepwater. They
comment, object, and can refuse or leave based on what you have done. Two
reactive companions produce more "living world" than twenty static NPCs.

---

## 7. Quests

Ten. **Every quest has at least three solutions** before any new quest is
written — depth through interaction, not volume.

| # | Quest | Solutions |
|---|---|---|
| 1 | The Failing Cistern | CRAFT repair · LORE diagnose · NERVE force a confession |
| 2 | Salt in the Well | Track the saboteur · buy the truth · accuse publicly |
| 3 | The Diver's Debt | Pay · intimidate Stavros · expose his racket |
| 4 | Bread and Circuses | Petros hoards; steal · negotiate · report |
| 5 | The Sealed Door | CRAFT bypass · LORE codeword · NERVE explosives |
| 6 | What Theo Knew | Archive recordings; three readings of the same evidence |
| 7 | The Sick Child | Trade for medicine · craft it · steal it |
| 8 | Ghosts in the Pump Hall | Repair · reroute · shut down |
| 9 | VELA's Question | The station tests you; answers shift the finale |
| 10 | The Vote | Finale: who gets the water |

---

## 8. Combat

Small-grid tactical: **6×5**, 2 AP per turn (move + act, or act twice), cover,
flanking. Movement range via BFS — the same reachability code Labyrinth already
uses.

**8–12 encounters in the whole game**, most avoidable, only two mandatory. Three
to four turns each. Combat is **rare and lethal**, never a treadmill. Enemies:
scavengers, feral dogs, Stavros's crew, a maintenance automaton, a security
drone, VELA's guardian.

---

## 9. Time pressure

The **cistern level** starts at 100 and drops 1 per day; most significant
actions cost a day. Certain events accelerate it. It is *not* a fail timer —
it shifts which endings remain reachable. Roughly 60 days of budget for a
40-day critical path: enough slack to explore, enough pressure to matter.

---

## 10. Endings

Five, resolved from flags and reputation, each with an epilogue for the town and
for each companion:

1. **Harbour** — rationed order, quiet oppression
2. **Grove** — the terraces live, the town shrinks
3. **Divers** — a boom, then the exploitation
4. **Commons** — you break the lock; chaos, then something fragile and shared
5. **Seal it** — the town dies, the secret keeps

---

## 11. Architecture

```
Models/SaltAndRust/
  SRModels.swift        Codable content: nodes, NPCs, dialogue, conditions, effects
  SRSaveState.swift     Versioned save snapshot
  SRSaveStore.swift     JSON in Application Support, atomic writes
  SRContentLoader.swift Bundle JSON → content
  SRGameLogic.swift     @Observable runtime
Views/SaltAndRust/
  SaltAndRustView.swift Root: title / continue / node scene
  SRDialogueView.swift  Dialogue with visible skill gates
Resources/SaltAndRust/
  content.json          All content, data-driven
```

**Content lives in JSON, never in Swift.** Tuning a line must not require a
recompile.

**Everything is deterministic given (save state, content).** No hidden RNG in
dialogue or checks, so the whole game is unit-testable.

---

## 12. Roadmap

Every milestone is playable and ships into the Games library.

| M | Deliverable | Status |
|---|---|---|
| **M0** | Spine: save/load, JSON content, node travel, dialogue with skill checks and flag gating | shipped |
| **M1** | Quests and journal, node actions, notes, reputation | shipped |
| **M2** | Tactical combat, inventory, equipment, trade, 7 enemies, 6 encounters | shipped |
| **M3** | Cape Vela + the Grove + the Wreck: 16 NPCs, shops, rumor-gated nodes | shipped |
| **M4** | The Deepwater: 6 nodes, the pump hall, the archive, VELA, a boss | shipped |
| **M5** | 6 endings with 101 conditional epilogues | shipped |

Shipped totals: 21 nodes, 16 NPCs, 31 dialogues, 99 lines, 170 options,
10 quests, 19 items, 7 enemies, 6 encounters, 6 endings.

Remaining before it is *finished* rather than *complete*: audio, balance passes
from real play, and a second editorial pass on the prose.

---

## 13. Risks

| Risk | Mitigation |
|---|---|
| Writing volume (~150 dialogue nodes) | Write one quest end-to-end *before* extending the engine, so the engine serves the writing |
| Combat becomes a chore | Hard cap: 12 encounters, most skippable |
| Save corruption ruins a 3-hour run | Versioned schema, atomic writes, tested first |
| Content trapped in Swift | JSON from day one |
| Scope creep into a tilemap | Non-negotiable: the graph *is* the design |
