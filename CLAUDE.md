# CLAUDE.md - Multi-Game SwiftUI App

## Project Overview

A SwiftUI multi-game iOS/macOS app with 18 games. Navigation: two tabs — a **Games** library (card grid in a `NavigationStack`, defined in `MainTabView.swift` via the `Game` enum) and a **Scores** tab with the unified scoreboard. Game views are pushed from the library and hide the tab bar while playing.

All UI uses the **Compass Design System** tokens in `CompassDesignTokens.swift` (`Color.Compass.*`, `Font.Compass.*`, `CGFloat.Compass.*`, `CGFloat.CompassRadius.*`, `.compassShadow()`, `Animation.Compass.*`). Never hardcode colors, fonts, spacing, or radii.

**Build Command:**
```bash
xcodebuild -project SwiftUI2048.xcodeproj -scheme "2048" -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build
```

## Current Games

| Game | Models | Views | State Pattern |
|------|--------|-------|---------------|
| 2048 | `GameLogic.swift`, `BlockMatrix.swift` | `GameView.swift`, `BlockGridView.swift` | `ObservableObject` |
| Wordle | `Models/Wordle/*.swift` | `Views/Wordle/*.swift` | `ObservableObject` |
| FlappyBird | `Models/FlappyBird/*.swift` | `Views/FlappyBird/*.swift` | `ObservableObject` |
| TicTacToe | `Models/TicTacToe/*.swift` | `Views/TicTacToe/*.swift` | `ObservableObject` |
| DataWars | `Models/DataWars/*.swift` | `Views/DataWars/*.swift` | `@Observable` (iOS 17+) |
| ConnectFour | `Models/ConnectFour/*.swift` | `Views/ConnectFour/*.swift` | `@Observable` |
| Reversi | `Models/Reversi/*.swift` | `Views/Reversi/*.swift` | `@Observable` |
| Mastermind | `Models/Mastermind/*.swift` | `Views/Mastermind/*.swift` | `@Observable` |
| Mancala | `Models/Mancala/*.swift` | `Views/Mancala/*.swift` | `@Observable` |
| NineMensMorris | `Models/NineMensMorris/*.swift` | `Views/NineMensMorris/*.swift` | `@Observable` |
| Quoridor | `Models/Quoridor/*.swift` | `Views/Quoridor/*.swift` | `@Observable` |
| RicochetRobots | `Models/RicochetRobots/*.swift` | `Views/RicochetRobots/*.swift` | `@Observable` |
| Labyrinth | `Models/Labyrinth/*.swift` | `Views/Labyrinth/*.swift` | `@Observable` |
| Snake | `Models/Snake/*.swift` | `Views/Snake/*.swift` | `@Observable` |
| Minesweeper | `Models/Minesweeper/*.swift` | `Views/Minesweeper/*.swift` | `@Observable` |
| Salt and Rust | `Models/SaltAndRust/*.swift` | `Views/SaltAndRust/*.swift` | `@Observable` |
| Thalassa | `Models/Thalassa/*.swift` | `Views/Thalassa/*.swift` | `@Observable` |
| Sunstone | `Models/Sunstone/*.swift` | `Views/Sunstone/*.swift` | `@Observable` |

## Adding a New Game - Quick Reference

### 1. File Structure
```
SwiftUI2048/
├── Models/
│   └── [GameName]/
│       └── [GameName]GameLogic.swift    # Game state & logic
├── Views/
│   └── [GameName]/
│       └── [GameName]View.swift         # Main view
```

### 2. Game Logic Template (ObservableObject pattern)
```swift
import Foundation
import SwiftUI

final class [GameName]GameLogic: ObservableObject {
    // MARK: - Published State
    @Published private(set) var score: Int = 0
    @Published private(set) var gameState: GameState = .playing

    // MARK: - Persistence Keys
    private let highScoreKey = "[GameName]HighScore"
    private let gamesPlayedKey = "[GameName]GamesPlayed"

    // MARK: - Initialization
    init() {
        // Load persisted data
    }

    // MARK: - Game Actions
    func newGame() { }
    func makeMove() { }

    // MARK: - Persistence
    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "[GameName]GamesPlayed")
    }

    private func saveHighScore(_ score: Int) {
        let current = UserDefaults.standard.integer(forKey: highScoreKey)
        if score > current {
            UserDefaults.standard.set(score, forKey: highScoreKey)
        }
    }
}
```

### 3. Main View Template
```swift
import SwiftUI

struct [GameName]View: View {
    @StateObject private var gameLogic = [GameName]GameLogic()

    var body: some View {
        ZStack {
            // Standard dark gradient background
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.10, green: 0.12, blue: 0.16),
                    Color(red: 0.15, green: 0.17, blue: 0.22)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .edgesIgnoringSafeArea(.all)

            VStack(spacing: 0) {
                headerView
                    .padding(.top, 8)
                    .padding(.bottom, 16)

                // Game content here

                bottomView
                    .padding(.bottom, 32)
            }
        }
    }

    // Standard header: Left stat | Title | Right stat
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("SCORE")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(gameLogic.score)")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(.accentColor)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            Text("[GameName]")
                .font(Font.system(size: 32).weight(.black))
                .foregroundColor(.white)
                .shadow(color: .accentColor.opacity(0.5), radius: 10)

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("BEST")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(highScore)")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(.white)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, 16)
    }

    // Standard bottom button
    private var bottomView: some View {
        Button(action: { gameLogic.newGame() }) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.counterclockwise")
                Text("Restart")
            }
            .font(.system(size: 16, weight: .bold))
            .foregroundColor(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
        }
        .buttonStyle(.glass)
    }
}
```

### 4. Game Over Modal Template
```swift
struct [GameName]GameOverView: View {
    let score: Int
    let highScore: Int
    let onRestart: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.6)
                .edgesIgnoringSafeArea(.all)

            VStack(spacing: 20) {
                Text("Game Over")
                    .font(Font.system(size: 36).weight(.black))
                    .foregroundColor(.white)

                // Score display
                VStack(spacing: 6) {
                    Text("SCORE")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
                    Text("\(score)")
                        .font(Font.system(size: 56).weight(.black))
                        .foregroundColor(.white)
                }

                // High score indicator
                if score >= highScore && score > 0 {
                    Text("NEW HIGH SCORE!")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.yellow)
                }

                Button(action: onRestart) {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.counterclockwise")
                        Text("PLAY AGAIN")
                    }
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                }
                .buttonStyle(.glass)
            }
            .padding(.horizontal, 32)
            .padding(.vertical, 28)
            .frame(width: 280)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(LinearGradient(
                        colors: [Color(red: 0.15, green: 0.17, blue: 0.22),
                                 Color(red: 0.12, green: 0.14, blue: 0.18)],
                        startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.1), lineWidth: 1))
            .shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)
        }
    }
}
```

### 5. Integration Checklist

**MainTabView.swift** - Add a case to the `Game` enum and fill in `title`, `tagline`, `icon`, `accent`, and `destination`. The library grid and navigation pick it up automatically:
```swift
enum Game: String, CaseIterable, Identifiable {
    // ...
    case [gameName]
}
```

**ScoreboardView.swift** - Add score card:
```swift
private var [gameName]Card: some View {
    let highScore = UserDefaults.standard.integer(forKey: "[GameName]HighScore")
    let gamesPlayed = [GameName]GameLogic.gamesPlayed

    return GameScoreCard(
        title: "[GameName]",
        icon: "icon.name",
        accentColor: Color.[gameName]Accent,
        stats: [
            ("High Score", "\(highScore)"),
            ("Games Played", "\(gamesPlayed)")
        ]
    )
}
```

**project.pbxproj** - Add file references (use unique IDs like `XX00000000000000000001`):
1. PBXBuildFile section - iOS and macOS entries
2. PBXFileReference section - file paths
3. PBXGroup section - folder structure
4. PBXSourcesBuildPhase - both iOS and macOS

### 6. Design System

**Colors:**
- Background gradient: `(0.10, 0.12, 0.16)` to `(0.15, 0.17, 0.22)`
- Card/surface: `Color.white.opacity(0.05)`
- Border: `Color.white.opacity(0.1)`
- Text primary: `.white`
- Text secondary: `.white.opacity(0.5)` or `.white.opacity(0.6)`

**Typography:**
- Title: `.system(size: 32).weight(.black)`
- Score large: `.system(size: 28).weight(.black)` or `.system(size: 56).weight(.black)`
- Label: `.system(size: 10-12, weight: .bold)`
- Button: `.system(size: 16, weight: .bold)`

**Components:**
- Buttons: `.buttonStyle(.glass)`
- Cards: RoundedRectangle with 12-20pt corner radius
- Shadows: `.shadow(color: .black.opacity(0.4), radius: 20, x: 0, y: 10)`

### 7. Persistence Keys Convention
- High score: `[GameName]HighScore`
- Games played: `[GameName]GamesPlayed`
- Other stats: `[GameName][StatName]`

Most games expose stats as `static var gamesPlayed` because their logic is
view-owned. 2048 is the exception: its `GameLogic` is the shared
`environmentObject`, so it publishes `gamesPlayed` as an instance property —
the scoreboard reads `gameLogic.gamesPlayed` and updates live.

### 8. project.pbxproj ID Prefixes (used)
- `CL` - Core/Main views
- `WL` - Wordle
- `FB` - FlappyBird
- `TT` - TicTacToe
- `DW` - DataWars
- `CF` - ConnectFour, `RV` - Reversi, `MM` - Mastermind, `MC` - Mancala
- `NM` - NineMensMorris, `QR` - Quoridor, `RR` - RicochetRobots, `LB` - Labyrinth
- `SH` - Shared, `SN` - Snake, `MW` - Minesweeper, `SR` - Salt and Rust, `TS` - Tests
- `TM` - Tilemap engine, `PK` - Thalassa, `GS` - Sunstone, `CP` - Compass tokens
- Available: any unused two-letter prefix (check the list above and project.pbxproj first)

## Salt and Rust (the RPG)

Unlike the other games, Salt and Rust is **content-driven**: all of its writing,
quests, items, enemies and endings live in
`SwiftUI2048/Resources/salt_and_rust_content.json`, not in Swift. Editing a line
of dialogue must never require a recompile.

Two rules hold throughout it:

- **No randomness anywhere.** Skill checks are `skill >= threshold`, combat damage
  is arithmetic, and enemy moves are a fixed rule. The whole game is a pure
  function of (save state, content), which is what makes it unit-testable.
- **Full state lives in `SRSaveState`.** The runtime holds no hidden state, so
  autosave is just writing what we have, and a save round-trip is lossless.

Design doc: `docs/salt-and-rust.md`.

## Thalassa (the Voyage)

Thalassa does NOT use the tilemap engine or the isometric renderer — it had
both and was redone. It is played on a procedurally drawn nautical chart
(`PKChartView`, one Canvas) over content in `thalassa_content.json` whose
`chart` section holds islands and routes. Crossings roll one seeded encounter;
beaten captains unlock routes ("their chart"). It still shares `TMDialogue`,
`TMRandomSource` and `TMImageLoader`. Canon: the lighthouse lamp has NEVER
gone out; nothing may show it dark. Design doc: `docs/thalassa-voyage.md`.

## Sunstone (the Golden Sun homage)

Sunstone renders as **GBA three-quarter top-down on square tiles**, not
isometric — `TilemapCanvasView` with `Art/tiles/sunstone_tiles.png`. Its four
abilities are Psynergy by another name, which is why the homage fits. The
tileset is index-addressed and **its order is a contract** with `LEGEND` +
`DECOR_LEGEND` in `Tools/maps/build_maps.py`; `Tools/art/pack_sunstone_gs.sh`
holds the list. Two art-pipeline rules learned here, both in
`docs/sunstone-golden-sun.md`: pixel tiles quantise to `--palette tileset`
(the Compass palette is a UI palette with no brown in it), and every tile
prompt carries the mosaic rule, because a model asked for pixel art at 1K
draws 1024px detail that becomes noise at 32px.

## The tilemap engine

`Models/Tilemap/` + `Views/Tilemap/` is used by Sunstone and is the thing to
reuse for any future game you walk around in.

- **Maps are JSON** in `Resources/Maps/<Game>/`, authored as ASCII pictures in
  `Tools/maps/<game>/*.map` and compiled with `python3 Tools/maps/build_maps.py
  <game>`. Edit the `.map`, never the JSON. The compiler checks warp targets,
  warps on solid tiles, spawns inside walls and warps with no return.
- **No timers.** `TMWorld.advance(by:)` is called from `TimelineView(.animation)`,
  so nothing on the run loop retains the world.
- **Randomness is injected.** Everything takes a `TMRandomSource`; tests use
  `TMSeededRandom`. Never call `Int.random` or `shuffled()` in game logic.
- Tilesets are index-addressed grids and need no manifest; sprite atlases are
  packed and carry the JSON manifest `art_postprocess.py --pack` writes.

## The art pipeline

`docs/art-bible.md` is the source of truth. In short:

```bash
python3 Tools/art_build.py Tools/art/<game>.json      # generate, resumable
./Tools/art/pack_sprites.sh                           # tileset grid + atlases
python3 Tools/test_art_postprocess.py                 # 15 tests
```

Three things that cost a regeneration to learn, all recorded in the art bible:
a **reference image beats the words next to it** (chain like with like — an
interior anchored on an exterior comes back an exterior); the palette line
**silently eats the magenta** unless the prompt exempts the background; and the
API **refuses prompts containing a character's proper name**.

## Notes

- iOS 26.0+ deployment target
- Navigation stays at 2 tabs (Games library + Scores) per Compass rule of 3-5 tabs max — never add per-game tabs
- Use `@StateObject` for view-owned `ObservableObject` game logic, `@State` for `@Observable` game logic
- Use `@ObservedObject` for passed-in game logic
- Prefer the `@Observable` macro for new games
- Game logic that runs a Timer/CADisplayLink must expose a pause method and the view must call it in `.onDisappear` (the run loop retains the target otherwise)
