//
//  SKModels.swift
//  SwiftUI2048
//
//  Sokoban — a warehouse, some crates, and no way to pull.
//
//  Push crates onto the marked squares. You can only push, never pull, and never
//  two at once, which is what turns a shed full of boxes into a puzzle: almost
//  every move is reversible right up until it isn't.
//
//  The level is fixed geometry — walls and goals — and the state is just where
//  the player stands and where the crates are. Keeping those apart is what makes
//  undo a matter of remembering a very small value.
//

import Foundation

// MARK: - Geometry

struct SKPoint: Hashable, Codable, Sendable {
    var x: Int
    var y: Int

    func offset(by direction: SKDirection) -> SKPoint {
        SKPoint(x: x + direction.dx, y: y + direction.dy)
    }
}

enum SKDirection: String, CaseIterable, Hashable, Sendable, Identifiable {
    case up, down, left, right

    var id: String { rawValue }

    var dx: Int {
        switch self {
        case .left:  return -1
        case .right: return 1
        case .up, .down: return 0
        }
    }

    var dy: Int {
        switch self {
        case .up:   return -1
        case .down: return 1
        case .left, .right: return 0
        }
    }

    var displayName: String { rawValue.capitalized }

    var icon: String {
        switch self {
        case .up:    return "arrow.up"
        case .down:  return "arrow.down"
        case .left:  return "arrow.left"
        case .right: return "arrow.right"
        }
    }
}

// MARK: - Tiles

enum SKTile: UInt8, Codable, Hashable, Sendable {
    case wall, floor, goal

    var isWalkable: Bool { self != .wall }
}

// MARK: - Difficulty

enum SKDifficulty: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case easy, medium, hard

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .easy:   return "Easy"
        case .medium: return "Medium"
        case .hard:   return "Hard"
        }
    }

    var icon: String {
        switch self {
        case .easy:   return "circle"
        case .medium: return "circle.lefthalf.filled"
        case .hard:   return "circle.fill"
        }
    }
}

// MARK: - The level

struct SKLevel: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let width: Int
    let height: Int
    let difficulty: SKDifficulty
    /// The shortest solution the build-time solver found, shown as a target.
    let minimumPushes: Int

    /// Fixed geometry: `tiles[y][x]`.
    let tiles: [[SKTile]]
    let goals: Set<SKPoint>
    /// Where everything starts.
    let startCrates: Set<SKPoint>
    let startPlayer: SKPoint

    var crateCount: Int { startCrates.count }

    func contains(_ point: SKPoint) -> Bool {
        point.x >= 0 && point.y >= 0 && point.x < width && point.y < height
    }

    func tile(at point: SKPoint) -> SKTile {
        contains(point) ? tiles[point.y][point.x] : .wall
    }

    func isWalkable(_ point: SKPoint) -> Bool { tile(at: point).isWalkable }
}

// MARK: - What changes

/// Everything a move alters. Small enough that undo is a stack of these.
struct SKState: Hashable, Sendable {
    var player: SKPoint
    var crates: Set<SKPoint>

    func isSolved(_ level: SKLevel) -> Bool { crates == level.goals }

    func crateCountOnGoals(_ level: SKLevel) -> Int {
        crates.filter { level.goals.contains($0) }.count
    }
}

// MARK: - Rules

enum SKRules {

    /// What one step in a direction does. Returns nil when the move is blocked —
    /// into a wall, into a crate that has a wall or another crate behind it.
    ///
    /// This is the whole game: a crate is pushed only if the square beyond it is
    /// clear, and nothing is ever pulled.
    static func apply(_ direction: SKDirection,
                      to state: SKState,
                      in level: SKLevel) -> (state: SKState, pushed: Bool)? {

        let destination = state.player.offset(by: direction)
        guard level.isWalkable(destination) else { return nil }

        guard state.crates.contains(destination) else {
            var moved = state
            moved.player = destination
            return (moved, false)
        }

        // There is a crate in the way; it moves only if the square past it is free.
        let beyond = destination.offset(by: direction)
        guard level.isWalkable(beyond), !state.crates.contains(beyond) else { return nil }

        var moved = state
        moved.crates.remove(destination)
        moved.crates.insert(beyond)
        moved.player = destination
        return (moved, true)
    }

    /// A crate that can never be moved again: wedged into a corner of walls,
    /// and not already home. Used only to warn the player, never to forbid a
    /// move — being stuck is a thing you are allowed to do to yourself.
    static func isStuck(_ crate: SKPoint, in level: SKLevel, crates: Set<SKPoint>) -> Bool {
        guard !level.goals.contains(crate) else { return false }
        let blockedUp = !level.isWalkable(crate.offset(by: .up))
        let blockedDown = !level.isWalkable(crate.offset(by: .down))
        let blockedLeft = !level.isWalkable(crate.offset(by: .left))
        let blockedRight = !level.isWalkable(crate.offset(by: .right))
        return (blockedUp || blockedDown) && (blockedLeft || blockedRight)
    }

    /// A walking route to a square that pushes nothing, or nil if there is none.
    /// Tapping a distant floor tile is far kinder than twenty taps on a pad.
    static func walk(from start: SKPoint,
                     to goal: SKPoint,
                     in level: SKLevel,
                     crates: Set<SKPoint>) -> [SKDirection]? {
        guard start != goal, level.isWalkable(goal), !crates.contains(goal) else { return nil }

        var cameFrom: [SKPoint: (SKPoint, SKDirection)] = [:]
        var seen: Set<SKPoint> = [start]
        var frontier = [start]

        while !frontier.isEmpty {
            var next: [SKPoint] = []
            for point in frontier {
                for direction in SKDirection.allCases {
                    let step = point.offset(by: direction)
                    guard level.isWalkable(step), !crates.contains(step),
                          seen.insert(step).inserted else { continue }
                    cameFrom[step] = (point, direction)
                    if step == goal {
                        var route: [SKDirection] = []
                        var cursor = goal
                        while let (previous, direction) = cameFrom[cursor] {
                            route.append(direction)
                            cursor = previous
                        }
                        return route.reversed()
                    }
                    next.append(step)
                }
            }
            frontier = next
        }
        return nil
    }
}

// MARK: - Content

extension SKLevelFile {
    /// What the app falls back to when the content file cannot be read.
    static let empty = SKLevelFile(schema: 0, note: "", levels: [])
}

struct SKLevelFile: Codable, Sendable {
    let schema: Int
    let note: String
    let levels: [Entry]

    struct Entry: Codable, Sendable {
        let id: String
        let name: String
        let width: Int
        let height: Int
        let crates: Int
        let minimumPushes: Int
        let difficulty: String
        /// The level as drawn: `#` wall, `$` crate, `.` goal, `*` crate on goal,
        /// `@` player, `+` player on goal, space floor.
        let rows: [String]
    }
}

/// The shipped levels, decoded once.
final class SKCatalog: @unchecked Sendable {

    static let shared = SKCatalog()

    let levels: [SKLevel]

    private init() {
        levels = Self.load().levels.compactMap(Self.build)
    }

    private final class BundleToken {}

    /// Loads the shipped content, or returns an empty set if it cannot.
    ///
    /// This used to `fatalError`, which meant a missing or unreadable resource
    /// took the whole app down on launch — and it very nearly shipped that way:
    /// removing one field from the generator made this file stop decoding, and
    /// no test caught it because tests run against whatever file is present.
    ///
    /// A game with no content is a disappointment. A game that crashes the app
    /// is a rejection, and it takes the other twenty-three down with it.
    private static func load() -> SKLevelFile {
        let candidates = [Bundle.main, Bundle(for: BundleToken.self)]
        guard let url = candidates.compactMap({
            $0.url(forResource: "sokoban_levels", withExtension: "json")
        }).first, let data = try? Data(contentsOf: url) else {
            assertionFailure("sokoban_levels.json is missing from the bundle")
            return .empty
        }
        do {
            return try JSONDecoder().decode(SKLevelFile.self, from: data)
        } catch {
            // Loud in development, survivable in the wild.
            assertionFailure("sokoban_levels.json failed to decode: \(error)")
            return .empty
        }
    }

    private static func build(_ entry: SKLevelFile.Entry) -> SKLevel? {
        var tiles: [[SKTile]] = []
        var goals = Set<SKPoint>()
        var crates = Set<SKPoint>()
        var player: SKPoint?

        for (y, row) in entry.rows.enumerated() {
            var line: [SKTile] = []
            for (x, character) in row.enumerated() {
                let point = SKPoint(x: x, y: y)
                switch character {
                case "#": line.append(.wall)
                case ".", "*", "+":
                    line.append(.goal)
                    goals.insert(point)
                default: line.append(.floor)
                }
                if character == "$" || character == "*" { crates.insert(point) }
                if character == "@" || character == "+" { player = point }
            }
            // Rows are padded so a ragged drawing still makes a rectangle.
            while line.count < entry.width { line.append(.wall) }
            tiles.append(line)
        }

        guard let player, crates.count == goals.count, !crates.isEmpty else { return nil }
        return SKLevel(id: entry.id,
                       name: entry.name,
                       width: entry.width,
                       height: entry.height,
                       difficulty: SKDifficulty(rawValue: entry.difficulty) ?? .medium,
                       minimumPushes: entry.minimumPushes,
                       tiles: tiles,
                       goals: goals,
                       startCrates: crates,
                       startPlayer: player)
    }

    func levels(_ difficulty: SKDifficulty) -> [SKLevel] {
        levels.filter { $0.difficulty == difficulty }
    }

    func level(_ id: String) -> SKLevel? { levels.first { $0.id == id } }
}
