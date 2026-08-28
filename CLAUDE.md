# SwiftUI2048 ("20488")

A 23-game SwiftUI arcade grown out of a 2048 demo: nineteen quick games (2048, Wordle, Flappy, TicTacToe, Data Wars, Connect 4, Reversi, Mastermind, Mancala, Morris, Quoridor, Ricochet, Labyrinth, Snake, Minesweeper, Tessera, Hashi, Numberlink, Sokoban) plus four big ones — Salt and Rust (text RPG), Thalassa (nautical voyage), Sunstone (Golden Sun homage), Kingsreach (turn-based strategy). iOS 26.0 / macOS 26.0; one shared SwiftUI codebase in `SwiftUI2048/` compiled by both targets. UIKit lifecycle: iOS uses `AppDelegate`+`SceneDelegate`, the mac target's shell is `SwiftUI2048-mac/`. Persistence is UserDefaults for scores; Salt and Rust saves to files via `SRSaveStore`.

## Build & test

```bash
xcodebuild -project SwiftUI2048.xcodeproj -scheme "2048" -destination 'platform=iOS Simulator,name=iPhone 17' build
xcodebuild test -project SwiftUI2048.xcodeproj -scheme "2048" -destination 'platform=iOS Simulator,name=iPhone 17'
xcodebuild -project SwiftUI2048.xcodeproj -scheme "2048(macOS)" build   # mac target
```

Tests: `SwiftUI2048Tests` (XCTest), attached to the "2048" scheme — covers 2048 core, tilemap, and the three story games.

## Navigation & state

- Two tabs only (Games library grid + Scores) — never add per-game tabs. `Views/MainTabView.swift` holds the `Game` enum; the grid pushes games via `.navigationDestination(for: Game.self)`.
- 2048's `GameLogic` is an app-wide `environmentObject` injected in `SceneDelegate`, so its stats update live in the scoreboard. Every other game exposes stats as `static var` reads of UserDefaults.
- Compass tokens live in `SwiftUI2048/CompassDesignTokens.swift` (`Color.Compass.*`, `Font.Compass.*`, `CGFloat.Compass.*` / `.CompassRadius.*`, `.compassShadow()`, `Animation.Compass.*`).

## Adding a game

1. `Models/<Game>/` + `Views/<Game>/`. Prefer `@Observable` (+`@State`); only the four oldest games (2048, Wordle, FlappyBird, TicTacToe) still use `ObservableObject` (+`@StateObject`).
2. Add a case to the `Game` enum in `MainTabView.swift` (title, tagline, icon, accent, destination) — the library picks it up automatically. Declaration order IS the order of the library grid, and the first two cases are the owner's favourites; append at the end.
3. Add a score card in `ScoreboardView.swift`. UserDefaults keys: `[GameName]HighScore`, `[GameName]GamesPlayed`.
4. Register every new file in project.pbxproj by hand, in BOTH targets' build phases (iOS and macOS). Reference IDs use unique two-letter prefixes — used: CL core, WL Wordle, FB Flappy, TT TicTacToe, DW DataWars, CF ConnectFour, RV Reversi, MM Mastermind, MC Mancala, NM Morris, QR Quoridor, RR Ricochet, LB Labyrinth, SH Shared, SN Snake, MW Minesweeper, SR SaltAndRust, TS Tests, TM Tilemap, PK Thalassa, GS Sunstone, KR Kingsreach, TE Tessera, HW Hashi, NL Numberlink, SK Sokoban, CP Compass. Pick an unused prefix.
5. iOS-only view APIs go through `Views/Shared/PlatformCompat.swift` (`hidingNavigationBar()`, `minimizingTabBarOnScroll()`, `uppercaseTextEntry()`, …) so the mac target keeps compiling.
6. Game logic that runs a Timer/CADisplayLink must expose a pause method and the view must call it in `.onDisappear` — the run loop retains the target otherwise.

## Salt and Rust

Content-driven: all writing, quests, items, enemies and endings live in `Resources/salt_and_rust_content.json`, not Swift — editing a line of dialogue must never require a recompile. Two rules hold throughout:

- No randomness anywhere. Skill checks are `skill >= threshold`, combat damage is arithmetic, enemy moves are a fixed rule — the game is a pure function of (save state, content), which is what makes it unit-testable.
- Full state lives in `SRSaveState`; the runtime holds no hidden state, so autosave is just writing what we have and a save round-trip is lossless.

Voice: only quoted dialogue is voiced. MP3s are generated at dev time by `Tools/voice/generate_voice.py` (ElevenLabs) into `Resources/Voice/`, played by `SRVoice` — the app makes no network calls. Validate content with `python3 Tools/validate_salt_and_rust.py`. Doc: `docs/salt-and-rust.md`.

## Thalassa

Played on a procedurally drawn nautical chart (`PKChartView`, one Canvas) over `thalassa_content.json`, whose `chart` section holds islands and routes; crossings roll one seeded encounter; beaten captains unlock routes ("their chart"). Walkable painted scenes are 1536x864 paintings whose ground is a 48x27 ASCII walk grid, authored in `Tools/scenes/walk/` and compiled into the content JSON by `python3 Tools/scenes/build_walk.py`. Shares `TMDialogue`, `TMRandomSource`, `TMImageLoader` but NOT the tilemap engine or the Iso renderer — it had both and was redone. Canon: the lighthouse lamp has NEVER gone out; nothing may show it dark. Docs: `docs/thalassa-voyage.md`, `docs/thalassa-walking.md`, `docs/thalassa-lore.md`.

## Sunstone

GBA three-quarter top-down on square tiles — `TilemapCanvasView` with `Resources/Art/tiles/sunstone_tiles.png` — not isometric. The tileset is index-addressed and its order is a CONTRACT with `LEGEND` + `DECOR_LEGEND` in `Tools/maps/build_maps.py`. Terrain tiles are drawn programmatically by `Tools/art/tileforge.py` (independent generated images never agree with each other; the forge applies one set of rules and draws real material-boundary edges); props stay model-generated; `Tools/art/pack_forge.py` assembles the sheet (terrain 1..17, props 18..32 in LEGEND order). Docs: `docs/sunstone-golden-sun.md`, `docs/sunstone-lore.md`.

## Kingsreach

Heroes-of-Might-and-Magic-shaped turn strategy: an adventure map you walk a hero
across, a town that builds and recruits, and a grid battle against an AI.
Original throughout — it grew out of reading MAKT (`example games/Makt-main`,
gitignored), which despite its README is **not** a game engine: `Sources/Makt` is
26 lines, `Malm` is a model taxonomy with "no logic at all", and the rest parses
`.h3m`/`.lod` files that need a Heroes 3 install. It is GPLv3 and unshippable, so
only the *structure* was taken — seven tiers to a faction, four primaries, a hall
chain and a fort chain, the adventure-object catalogue. Every name and number is
this game's own.

- All balance lives in `Resources/kingsreach_content.json` — creatures, buildings,
  spells, terrain costs. Swift knows the shape of a faction, never its contents,
  so rebalancing a tier-7 or adding the fifth faction is a JSON edit. First pass
  generated by `Tools/content/build_kingsreach.py` (one-shot; the JSON is the
  source of truth now).
- Randomness is injected via `TMRandomSource`, so a seed replays a realm and a
  battle exactly — `KingsreachTests` asserts both. Never call `Int.random` here.
- No timers. The walk animation and the enemy turn are `Task`s the view cancels
  in `onDisappear`; `KRGameLogic.pause()` is the hook. `resolveEndOfDay()` is the
  synchronous seam the tests play four hundred days through.
- Movement is priced in hundredths of a point (grass 100, swamp 175) so terrain
  can cost a fraction of a tile without float drift in a saved game.
- Interactions trigger by *stepping onto* a tile. A blocking object may only ever
  be the last tile of a path — that one asymmetry in `KRPathfinder` is what makes
  "walk over and open it" work, and a test pins it.
- Terrain is painted, not tiled from a sheet: flat colour over a warm ground plus
  a per-terrain texture mark, because terrain costs movement and must not be
  signalled by hue alone. `KRMapView.drawTexture` is the seam a forged tileset
  would replace.

## Tessera

Nonograms — the numbers beside each row and column are the run lengths, and the
picture falls out of the arithmetic. The whole game rests on one promise: every
puzzle is reachable by deduction alone, never by guessing.

- `TESolver` is what makes that true. It propagates line deductions to a
  fixpoint and never backtracks, so if it cannot finish a puzzle, no honest
  player can either. Used three ways: the tests assert every shipped picture is
  fair, the generator throws away candidates that are not, and hints offer the
  tile that became knowable *earliest* rather than a random reveal.
- Pictures are authored as ASCII in `Tools/content/build_tessera.py`, which runs
  the same solver in Python and refuses to write out an unfair puzzle. Edit the
  ASCII, re-run, never hand-edit `Resources/tessera_puzzles.json`.
- Clues are derived from the picture in Swift rather than stored beside it — two
  copies of one fact drift apart eventually.
- Endless mode grows blobs rather than flipping coins per tile: random noise
  almost never makes a fair nonogram, because the clues come out as ones and
  twos with too much slack for a line to be deducible.
- Tiles are real Buttons, not a Canvas, so each is a VoiceOver and Voice Control
  target; a drag gesture sits *alongside* them (`simultaneousGesture`) so a run
  of eight tiles is one swipe and a tap is still a tap.
- Tile size is computed from the available width, floored by a `@ScaledMetric`
  minimum — a fixed size makes a 5x5 a postage stamp and a 15x15 untappable.

## Hashi

Hashiwokakero. Numbered islands, joined by bridges that run straight, never
cross, and come at most two to a pair — until every number is met and the whole
thing is one connected piece.

- **No content file.** A puzzle is a pure function of its number, so "Medium 12"
  is the same board on every device and the picker is just 1...30. `HashiTests`
  therefore carries all the content quality: it generates every numbered puzzle
  and proves each one fair.
- Puzzles are grown backwards — reach out from a placed island, lay bridges,
  refuse any reach that would cross — so the answer is legal by construction.
  The numbers are then read off it and the bridges rubbed out.
- `HWSolver` is the gate. Three rules (tally, crossing, connectivity) run to a
  standstill; when they stall it proves a bridge count impossible by fixing it
  and deriving a contradiction, rather than guessing and backtracking. A plain
  ring of four islands is unsolvable without that step — two bridges top and
  bottom satisfies every tally while splitting the board, and only contradiction
  rules it out. `testAConnectivityOnlyDeductionIsMade` pins exactly that.
- Most grown boards are rejected, so the generator draws up to 600 times per
  number. A draw is a fraction of a millisecond; hard boards land in ~30ms, off
  the main thread in the picker.
- Bridges are one Canvas, islands are real Buttons on top: lines are easier to
  draw than to lay out, and islands are what the player aims at, so they get to
  be controls. Two bridges are drawn as two lines, never a thicker one.

## Numberlink

Flow-style: join each pair of matching terminals with a path, without crossing,
covering every square. Full coverage is not decoration — it is what collapses a
board with countless sloppy answers down to exactly one.

- **Puzzles are generated offline** by `Tools/content/generate_numberlink.swift`
  (compile line in its header) into `Resources/numberlink_puzzles.json`. Carving
  a board is trivial; *proving* it has one answer is a search, and a single good
  9x9 costs dozens of rejected ones — about 100s for 24 of them. Fine at a desk,
  unthinkable in a tap. `NLGenerator` still lives in the app because the tool
  compiles against it.
- The JSON stores each colour's run **in order**. Terminals were originally
  derived from the grid as "cells with one same-coloured neighbour" — wrong, a
  flow may legally run alongside itself, which silently broke a third of the
  boards. Storing the route removes the ambiguity for good.
- `NLSolver` counts answers, stopping at two. Two cuts make it tractable: the
  head must still reach its own terminal, and every unused cell must still be
  reachable by a flow in play — the second is only sound *because* coverage is
  required, and it is the powerful one. It works on flat indices with reused
  buffers; the readable `Set<NLPoint>` version made a 7x7 check take 470ms.
- Tuning is measured, not guessed: shorter carved paths mean more flows, which
  makes far more boards well-posed *and* makes the search vastly faster. See
  `NLGenerator.recipe`.
- Sixteen flows need more than colour to tell apart, so every flow carries a
  glyph on its terminals and `NLPalette.name` gives VoiceOver a word for it.

## Sokoban

Push crates onto the marked squares. Only push, only one at a time, never pull.

- Levels are drawn as ASCII in `Tools/content/build_sokoban.py`, which solves
  each one before shipping and records the shortest solution as
  `minimumPushes` — that number is both the difficulty band and the target the
  game shows. Edit the ASCII, re-run; never hand-edit the JSON.
- The solver earns its keep. Of the first fifteen levels drawn it rejected
  three, including one whose four crates sat in a 2x2 block and so could never
  be separated at all. It also taught a design rule worth remembering: **a crate
  in the row beside the border wall can never be pushed perpendicular to it**,
  because the player would have to stand inside the wall. Levels want open
  interiors, not corridors hugging the edge.
- `SKLevel` is fixed geometry and `SKState` is just (player, crates). Keeping
  them apart is what makes undo a stack of very small values — and undo is not a
  convenience here, it is the game.
- Three inputs: swipe, tap-a-square-to-walk (pathfinds, never pushes), and an
  on-screen pad. The pad is not a fallback — it is the only one that works under
  VoiceOver and Voice Control, so it stays on screen.
- Being stuck is allowed. A wedged crate is flagged, never prevented.

## Tilemap engine (`Models/Tilemap` + `Views/Tilemap`)

Used by Sunstone; reuse it for any future game you walk around in.

- Maps are ASCII pictures in `Tools/maps/<game>/*.map`, compiled with `python3 Tools/maps/build_maps.py <game>` into `Resources/Maps/<Game>/`. Edit the `.map`, never the JSON — the compiler validates warp targets, warps on solid tiles, spawns inside walls, and warps with no return.
- No timers: `TMWorld.advance(by:)` is driven from `TimelineView(.animation)`, so nothing on the run loop retains the world.
- Randomness is injected via `TMRandomSource` (tests use `TMSeededRandom`) — never call `Int.random` or `shuffled()` in game logic.
- Tilesets are index-addressed grids needing no manifest; sprite atlases carry the JSON manifest `art_postprocess.py --pack` writes.

## Art pipeline (source of truth: `docs/art-bible.md`)

```bash
python3 Tools/art_build.py Tools/art/<game>.json   # generate from manifest; resumable, skips existing outputs
./Tools/art/pack_sprites.sh                        # pack tileset grids + sprite atlases
python3 Tools/test_art_postprocess.py              # postprocess test suite
```

Lessons that each cost a regeneration: a reference image beats the words next to it (chain like with like — an interior anchored on an exterior comes back an exterior); the palette line silently eats magenta unless the prompt exempts the background; the API refuses prompts containing a character's proper name; pixel tiles quantise to `--palette tileset` (Compass is a UI palette with no brown in it); every tile prompt carries the mosaic rule (a model asked for pixel art at 1K draws 1024px detail that becomes noise at 32px).

## Gotchas

- `Models/Iso` + `Views/Iso` (isometric renderer) and `Tools/maps/thalassa/*.map` are unreferenced leftovers of Thalassa's first version; only Sunstone has compiled maps in `Resources/Maps/`.
- README.md still describes the original iOS-13 2048 demo, not this app.
- `SwiftUI2048/MainMenu.xib` is an orphan from that demo — nothing in code or any
  plist references it, and modern `ibtool` rejects its `<command input=…>`
  elements, which broke the iOS build outright. It has been removed from the iOS
  Resources build phase; the file is still on disk. Do not add it back.
- Wordle's dictionary is `SwiftUI2048/wordle_words.txt`.
- `Tools/content/*.py` are one-shot build/merge scripts for Thalassa/Sunstone content and writing — not part of a regular workflow.
