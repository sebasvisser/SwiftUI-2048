# SwiftUI2048 ("20488")

A 24-game SwiftUI arcade grown out of a 2048 demo: twenty quick games (2048, Wordle, Flappy, TicTacToe, Data Wars, Connect 4, Reversi, Mastermind, Mancala, Morris, Quoridor, Ricochet, Labyrinth, Snake, Minesweeper, Tessera, Hashi, Numberlink, Sokoban, Shoal) plus four big ones — Salt and Rust (text RPG), Thalassa (nautical voyage), Sunstone (Golden Sun homage), Kingsreach (turn-based strategy). iOS 26.0 / macOS 26.0; one shared SwiftUI codebase in `SwiftUI2048/` compiled by both targets. UIKit lifecycle: iOS uses `AppDelegate`+`SceneDelegate`, the mac target's shell is `SwiftUI2048-mac/`. Persistence is UserDefaults for scores; Salt and Rust saves to files via `SRSaveStore`.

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
- Scores are UserDefaults; a **run in progress** is a file. Data Wars keeps one in Application Support via `DataWarsSaveStore`, written from a `didSet` on each field of the run rather than at the end of each action — there are thirteen methods that move money, stock or days, and a save remembered in thirteen places is a save forgotten in one. Salt and Rust does the same through `SRSaveStore`. Any game with a session longer than a sitting needs this: the view's `@State` dies when you walk back to the library.
- Compass tokens live in `SwiftUI2048/CompassDesignTokens.swift` (`Color.Compass.*`, `Font.Compass.*`, `CGFloat.Compass.*` / `.CompassRadius.*`, `.compassShadow()`, `Animation.Compass.*`).

## Adding a game

1. `Models/<Game>/` + `Views/<Game>/`. Prefer `@Observable` (+`@State`); only the four oldest games (2048, Wordle, FlappyBird, TicTacToe) still use `ObservableObject` (+`@StateObject`).
2. Add a case to the `Game` enum in `MainTabView.swift` (title, tagline, icon, accent, destination) — the library picks it up automatically. Declaration order IS the order of the library grid: the owner's two favourites first, then the newer puzzle games, then the rest in the order they were built. Put a new game where it deserves to be read, not automatically at the end.
3. Add a score card in `ScoreboardView.swift`. UserDefaults keys: `[GameName]HighScore`, `[GameName]GamesPlayed`.
4. Register every new file in project.pbxproj by hand, in BOTH targets' build phases (iOS and macOS). Reference IDs use unique two-letter prefixes — used: CL core, WL Wordle, FB Flappy, TT TicTacToe, DW DataWars, CF ConnectFour, RV Reversi, MM Mastermind, MC Mancala, NM Morris, QR Quoridor, RR Ricochet, LB Labyrinth, SH Shared, SN Snake, MW Minesweeper, SR SaltAndRust, TS Tests, TM Tilemap, PK Thalassa, GS Sunstone, KR Kingsreach, TE Tessera, HW Hashi, NL Numberlink, SK Sokoban, SL Shoal, CP Compass. Pick an unused prefix.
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

**814 boards ship, eight sizes 5x5 to 12x12, four tiers** (Easy 5-6, Medium 7-8,
Hard 9-10, Expert 11-12). None of it is generated on the phone.

### Making the content

Three tools in `Tools/content/`, all compiling against the app's own
`NLModels`/`NLSolver`/`NLGenerator` (compile lines in each header):

- `generate_numberlink.swift` — carve, splice, keep the best. Parallel,
  checkpoints every 20 boards, honours a wall-clock deadline.
- `polish_numberlink.swift` — improves boards already in the file, in place.
  Safe to re-run; it only ever keeps an arrangement with fewer flows.
- `verify_numberlink.swift` — **the real gate.** Proves every shipped board has
  exactly one answer, loading the file exactly as the app does.

The method, and why each step exists:

1. **Carve dense.** Short paths mean a crowded board, which is both far more
   likely to have one answer and far quicker to prove. Long-path boards carved
   at random almost never survive: at 10x10, fifteen seconds of searching
   produced *none at all*.
2. **Splice.** Join two flows whose ends touch, keeping the join only while the
   board still has one answer. This is what takes a 12x12 from 42 flows to 25.
3. **Polish.** Splicing dead-ends where no join survives. Cutting a flow in two
   — which only ever *adds* information, so uniqueness holds — and splicing
   again in a different order gets past it. Improved 202 of 299 boards.
4. **Keep the best of many restarts.** Any one board dead-ends long before it is
   good; a fresh carve helps far more than grinding the same one.

`NLGenerator.recipe` and the per-size plan in the generator are tuned by
measurement, not taste — see the comments there.

### Things that will bite

- **Verification cost explodes with size**: 0.09s average at 7x7, 22.5s at
  12x12, with wild board-to-board variance. That is why the exhaustive pass is
  a tool and not a test. `NumberlinkTests` proves a sample of the small sizes and
  covers *structure* on all 814; run `verify_numberlink` after any content change.
- **The palette is a hard cap on flows.** `NLPalette.count` is 24 glyphs over 12
  colours. It was 16, and a generated 11x11 carries twenty flows — `% 16` wrapped
  two of them onto the same glyph *and* the same colour, which is unplayable. A
  test now asserts it. Twenty 12x12 boards were dropped for exceeding it.
- **The JSON stores each flow's run in order.** Terminals were once derived from
  the grid as "cells with one same-coloured neighbour" — false, since a flow may
  run alongside itself, and it silently broke a third of the boards.
- **Ship it compact.** `json.dump(separators=(",",":"))`: pretty-printing this
  many coordinate pairs cost 2.3MB of pure whitespace.
- 12x12 averages 23.8 flows where a commercial board carries ~17. That is a
  limit of this method, not a bug — the density matches the 10x10s, so it is
  consistent with the set. Beating it needs a different generator.

## Shoal

Drag through touching fish of one kind to take them. Bring the chain back round
onto itself and you take **every** fish of that kind on the board.

That one rule is the game. The obvious move — the long greedy chain — is usually
wrong, because it spends the very fish you needed to close a ring with. Almost
every interesting decision comes from that tension, and `SLChain.isRing` is the
line of code the whole thing hangs on.

The mechanic is the one from Two Dots, which is Playdots' app; a game rule is not
copyrightable but a name and an art style are, so the name, the fish, the shapes
and the levels here are this game's own.

- **No fixed boards.** Fish are drawn fresh, so a level is its goals and a move
  budget, not a puzzle with an answer. Nothing to solve at authoring time —
  which is why this is the one puzzle game here with no solver.
- `Tools/content/build_shoal.py` still checks each level two ways: that the goals
  are reachable in the moves given, and that they are *not* reachable by idle
  play. It caught two levels that would have solved themselves.
- A move is one drag, whatever it took. A chain of eight and a ring of four cost
  the same, which is what makes the ring worth hunting.
- Six kinds is past what colour alone can carry, so each kind is a **shape**
  as well as a colour, and `SLKind.spoken` gives VoiceOver "green triangle"
  rather than "green".
- While a ring is being drawn every fish of that kind lights up, so the board
  shows what the ring would take before the finger lifts. That preview is the
  game teaching its own best move.
- New fish come from an injected `TMRandomSource`, so a seeded test sees the same
  board every time and can assert exactly what a move did.

## Finishing a puzzle (all five puzzle games)

`Views/Shared/PuzzleSolvedOverlay.swift` is the completion screen for Tessera,
Hashi, Numberlink, Sokoban and Shoal. It is one view rather than four that resemble each
other, because they had already drifted: two offered a way onward and two did
not, and of those two, one generated a random puzzle and the other replayed the
level just finished.

- Two unequal actions: a small quiet button back to the list, and a large gold
  **Next**. Carrying on is what a player almost always wants, so it dominates.
- `onNext` is optional. At the end of a set it is nil, the button disappears, and
  the list button takes over the prominent role rather than leaving a gap.
- "Next" always means *the following card in the section the player picked from*
  — same difficulty, and for Numberlink the same board size too. Tessera's
  endless mode is the one exception: there is always another, so it generates one.
- The picker owns the list, so the picker supplies `onNext`; the board view never
  works out what follows it.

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

## Shipping to the App Store

Reviewed against App Store guidelines and fixed; the state of play:

- **Names are the risk, not the mechanics.** Game rules are not copyrightable,
  names are. Ten games were renamed off trademarks: Wordle→Quintet (NYT has
  DMCA'd clones and Apple has pulled them), Flappy→Glide, Connect 4→Drop Four,
  Mastermind→Codebreaker (both Hasbro), Quoridor→Passage (Gigamic),
  Ricochet→Deflect, Labyrinth→Shiftmaze (Ravensburger), Sokoban→Warehouse
  (Thinking Rabbit), Hashi→Bridges, Numberlink→Wires (Nikoli puzzle names).
  Only the display strings changed — enum cases, types and file names are as
  they were. Kept: Reversi (Othello is the mark), Mancala, Morris, Snake,
  TicTacToe, Minesweeper (generic descriptive), 2048 (MIT, untrademarked).
- **The app is `Pastimes`,** not "2048". Naming an anthology after one of its
  entries is Guideline 2.3.1.
- `PrivacyInfo.xcprivacy` is required and present. The app collects nothing and
  has no networking at all; the only declaration is `UserDefaults` under reason
  `CA92.1`. If you ever add an API on Apple's required-reason list, it goes here.
- `UIRequiredDeviceCapabilities` is `arm64`. It said `armv7` — 32-bit, dead
  since the iPhone 5 — inherited from the demo this repo grew out of.
- **App icons must have no alpha.** All fifteen did; they are flattened onto
  white now. `sips --setProperty hasAlpha no` does *not* work — it reports
  success and changes nothing. Composite properly (Pillow, or any real image
  tool) and verify with `sips -g hasAlpha`.
- **Portrait only.** Every game is laid out for a portrait phone, so declaring
  landscape only invited a reviewer to rotate and find a broken screen.
- **Content loaders must not `fatalError`.** All five catalogues did, which made
  a missing or unreadable JSON a launch crash that took the other twenty-three
  games with it. They return `.empty` and assert in debug instead. This nearly
  shipped: removing one field from a generator stopped a file decoding, and no
  test caught it, because tests run against whatever file is present.

### Decisions taken, so they are not re-litigated

- **English only, deliberately** (2026-08-31). The ten-language rule is waived
  for this app until it has shipped once: 320 `Text()` literals and 84
  accessibility labels is a project, not a tidy-up, and there is more to learn
  from what people actually play than from translating all of it up front.
  Nothing about it blocks review — the App Store accepts single-language apps.
- **Deployment target stays iOS 26.0** (2026-08-31), knowingly. It excludes
  almost every device in use; the newest APIs are worth more here than reach.
  Do not "helpfully" lower it.

## Gotchas

- `Models/Iso` + `Views/Iso` (isometric renderer) and `Tools/maps/thalassa/*.map` are unreferenced leftovers of Thalassa's first version; only Sunstone has compiled maps in `Resources/Maps/`.
- README.md still describes the original iOS-13 2048 demo, not this app.
- `SwiftUI2048/MainMenu.xib` is an orphan from that demo — nothing in code or any
  plist references it, and modern `ibtool` rejects its `<command input=…>`
  elements, which broke the iOS build outright. It has been removed from the iOS
  Resources build phase; the file is still on disk. Do not add it back.
- Wordle's dictionary is `SwiftUI2048/wordle_words.txt`.
- `Tools/content/*.py` are one-shot build/merge scripts for Thalassa/Sunstone content and writing — not part of a regular workflow.
