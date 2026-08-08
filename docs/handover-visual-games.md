# Handover — building the visual RPGs

Written at the end of a long remote session that did the groundwork. Read this
before touching anything. It is written for whoever picks the work up next.

**Assumption to confirm in one line with the user:** "the three games" means
directions **1, 2 and 3** from their brief — Tiny Fallout, Mini Pokémon, Golden
Sun Lite. Tiny Fallout already exists as **Salt and Rust** and needs *visuals
added*; the other two are new builds. If they meant a different three, ask.

---

## 1. Do this first, before writing any feature code

Nothing in this repository has ever been compiled. The previous session had **no
Swift toolchain** — everything was verified structurally (project-file
integrity, brace balance, JSON validity, a content-graph reachability checker),
never by a compiler.

```bash
xcodebuild -project SwiftUI2048.xcodeproj -scheme "2048" \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
xcodebuild test -project SwiftUI2048.xcodeproj -scheme "2048" \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

There are **64 tests** across four files. Get them green before anything else.
Expect a handful of compile errors; several were already caught and fixed by
inspection (an `??` precedence bug, a duplicate parameter label, a missing
`import Observation`), but assume more survive.

Also run the content checker, which catches broken quests before the compiler
ever sees them:

```bash
python3 Tools/validate_salt_and_rust.py
```

---

## 2. Repository facts you would otherwise lose a day to

- **`main` is the only branch that matters.** It holds the 16-game app.
- **`master` is an unrelated history** — the 2019 upstream 2048 repo, no common
  ancestor with `main`. Do not try to merge them. It survives only because it
  holds the original provenance and is still GitHub's default branch.
- **GitHub's default branch is still `master`.** The user should switch it to
  `main` in Settings → Branches. Until they do, a fresh clone lands on the
  wrong history.
- Two stale branches want deleting (both fully contained elsewhere; the remote
  in the previous environment refused ref deletions, so they are still there):
  `claude/expert-review-ui-polish-tk6vfr`, `claude/vibrant-gradients-…`.

---

## 3. How this codebase works

- **Two tabs only** — a Games library and Scores. `CLAUDE.md` forbids per-game
  tabs. Games are pushed from the library.
- **Adding a game is a five-part ritual:** a case in the `Game` enum in
  `MainTabView.swift` (title, tagline, icon, accent, destination), a card in
  `ScoreboardView.swift`, the files on disk, and **manual `project.pbxproj`
  surgery** — build files, file references, groups, and both Sources phases.
  Two-letter ID prefixes are documented at the bottom of `CLAUDE.md`; `SR` and
  `TS` are taken. Xcode will do this for you on a Mac — use it, it is far
  safer than editing the pbxproj by hand as the previous session had to.
- **The Compass Design System is law.** `CompassDesignTokens.swift` holds
  colours, type, a 4pt spacing grid, radii, shadows and animations. CLAUDE.md:
  *never hardcode colors, fonts, spacing, or radii.* The palette is
  Mediterranean — aegean, terracotta, olive, gold, navy — and that is not
  decoration, it is the art direction for everything below.
- Prefer `@Observable` for new game logic, `@State` in the view.
- Anything running a Timer or CADisplayLink must expose a pause method and the
  view must call it in `.onDisappear`.

---

## 4. What the previous session built, and the principles behind it

### 2048
Had carried every bug from the 2019 original. Fixed: broken move detection (a
corrupted row snapshot meant nearly every swipe, including no-op ones, spawned
tiles), two-tiles-per-move spawning, no win or game-over state, a hand-rolled
`objectWillChange` that silently disabled `@Published`. **Do not regress these** —
`GameLogicTests` guards them.

### Salt and Rust — the node-graph RPG
A complete 3–5 hour game: 21 nodes, 16 NPCs, 31 dialogues, 99 lines, 170
options, 10 quests, 19 items, 7 enemies, 6 encounters, 6 endings, 101
conditional epilogues. Design doc: `docs/salt-and-rust.md`.

Three principles hold throughout, and they are the reason it is testable:

1. **No randomness anywhere.** Skill checks are `skill >= threshold`; combat
   damage is arithmetic; enemy moves are a fixed rule. The game is a pure
   function of (save state, content).
2. **All content is JSON**, in `Resources/salt_and_rust_content.json`. Editing a
   line of dialogue never means a recompile.
3. **All state lives in `SRSaveState`.** The runtime holds nothing hidden, so
   autosave is just writing what we have and a save round-trip is lossless.

Also: locked dialogue options stay **visible with their requirement showing**
(`[CRAFT 4] …`). Seeing the door another build would have opened is content.

---

## 5. The art pipeline — new territory, where the real risk is

The previous session ruled out Pokémon and Golden Sun **specifically because
this repo had zero image assets** and no pipeline. Nano Banana removes that
constraint but does not remove the hard part, which is **consistency across
hundreds of assets**. Solve consistency first, then generate volume.

### Start here: there are two working visual prototypes in this repo

`docs/art-bible.md` holds the extracted palettes and the five rules that make
the look work. It is drawn from two prototypes whose **source and screenshots
are committed** under `docs/reference/`:

- `vesper/` — meditative isometric puzzle, four chapters, one per hour of light
- `nocturne/` — arena game in the same world, descending through night

Both were drawn entirely in canvas with zero image assets, which is precisely
what makes them a usable style guide: every colour and rule is explicit in the
source rather than something to eyeball. **Look at the PNGs and read the
palettes before writing a single generation prompt.**

The single most transferable rule: **three flat tones per solid (top / left /
right), no gradients on faces, one warm accent per scene used for exactly one
thing.** That is what makes independently-generated isometric assets cohere.

### Lock these before generating a single sprite

1. **A fixed palette, derived from Compass tokens.** Write the exact hex list
   into a `docs/art-bible.md` and paste it into *every* generation prompt. Then
   **quantise every generated PNG to that palette in post** with a small script.
   Palette quantisation is the single most effective trick for making
   independently-generated assets look like one game.
2. **Fixed canvas sizes.** Suggested: tiles 32×32, characters 32×48, portraits
   256×256, item icons 64×64, battle sprites 96×96. Never scale non-integer.
3. **Generate on flat magenta `#FF00FF`** and key it out with a script.
   Transparent backgrounds from image models are unreliable.
4. **Reference-image chaining.** Generate one canonical character, then feed
   that image back in as reference for every other pose and direction. This
   matters more than prompt wording.
5. **Sheets, not singles.** Ask for a four-frame walk cycle as one image and
   slice it programmatically — consistency within one generation is far better
   than across four.

### Rendering gotchas that will bite

- **`.interpolation(.none)`** on every pixel-art `Image`, or SwiftUI blurs it.
- Use one **atlas PNG per category plus a JSON manifest of frame rects** rather
  than hundreds of asset-catalog entries. That mirrors the content-driven
  approach already used and keeps map data editable without a rebuild.
- `Canvas` for tilemaps, `drawingGroup()` for busy scenes.
- Render only visible tiles; a camera that follows the player is enough.

### Suggested structure

```
docs/reference/          # the two prototypes: source + screenshots
docs/art-bible.md        # palettes, rules, prompt template
SwiftUI2048/Resources/Art/
  tiles_overworld.png + tiles_overworld.json
  chars_party.png     + chars_party.json
  creatures.png       + creatures.json
Tools/
  art_postprocess.py     # magenta key-out, palette quantise, atlas pack
```

Build `Tools/art_postprocess.py` **before** generating the bulk of the art.

---

## 6. The three games

Ship them one at a time. Each should land in the Games library as a complete,
playable entry before the next is started.

### A. Salt and Rust — add visuals to what exists
Lowest risk, highest immediate payoff, and it teaches the pipeline on a game
whose logic is already finished and tested. Add: 21 location illustrations, 16
character portraits, item icons, and sprites for the 7 enemies on the existing
6×5 combat grid. **Change no game logic.** The content JSON already has `icon`
fields holding SF Symbol names — add an `art` field alongside rather than
replacing them, so the game still runs if an asset is missing.

Open question the user never answered: the prose voice is dry and understated
(*"Being grown up about it mostly means less water."*). Ask whether that voice
is right **before** commissioning portraits, because the art must match it.

### B. Mini Pokémon — the first real tilemap
New systems: tilemap renderer with collision and warps, 4-direction walk
animation, encounter zones, 20–30 creatures with a type chart, capture,
evolution, trainer battles.

**On randomness:** this genre needs it (capture rolls, damage variance). Do not
abandon testability — follow the pattern already in `GameLogic`: an **injectable
`randomInt`** with a seeded generator in tests. Keep the type chart and damage
formula pure and unit-test them.

Keep maps in JSON: layers, collision, warps, spawns. Same rule as everywhere
else — content is data.

### C. Golden Sun Lite — the hardest, do it last
Environmental puzzles *are* the tilemap, so it depends on B's renderer being
solid. Ability-gated exploration (an ability unlocks routes), a small overworld,
turn-based combat. Build it on the tilemap engine from B rather than a second
one.

---

## 7. Rules to hold

- Content in JSON, never in Swift.
- Compass tokens for every colour, font, spacing value and radius.
- Two tabs. Never add a third.
- Salt and Rust stays deterministic. New games may use RNG, but injected.
- Every milestone is playable and ships into the Games library.
- Run the tests and the content validator before every commit.
- Commit to `main`, small and often.

## 8. Where to look

| Thing | Path |
|---|---|
| Project conventions | `CLAUDE.md` |
| Salt and Rust design | `docs/salt-and-rust.md` |
| Content validator | `Tools/validate_salt_and_rust.py` |
| Art bible (palettes, rules) | `docs/art-bible.md` |
| Visual prototypes | `docs/reference/vesper/`, `docs/reference/nocturne/` |
| Design tokens | `SwiftUI2048/CompassDesignTokens.swift` |
| Game registration | `SwiftUI2048/Views/MainTabView.swift` |
| Shared UI components | `SwiftUI2048/Views/Shared/StandardGameComponents.swift` |
| Grid helpers, BFS-friendly | `SwiftUI2048/Models/Shared/GameProtocols.swift` |
| Tests | `SwiftUI2048Tests/` |
