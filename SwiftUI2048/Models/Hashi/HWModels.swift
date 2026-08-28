//
//  HWModels.swift
//  SwiftUI2048
//
//  Hashi — islands, and the bridges that could join them.
//
//  Numbered islands sit on a grid. Join them with bridges running only
//  horizontally or vertically, at most two between any pair, never crossing
//  another bridge, until every island carries exactly as many bridge-ends as its
//  number says — and every island is reachable from every other.
//
//  The board is stored as a count per *possible* connection rather than as a
//  picture of drawn lines. Everything the rules care about — an island's tally,
//  whether two bridges would cross, whether the whole thing hangs together — is
//  then a question about that small array, and the drawing is a consequence
//  rather than the source of truth.
//

import Foundation

// MARK: - Geometry

struct HWPoint: Hashable, Codable, Sendable {
    var x: Int
    var y: Int
}

// MARK: - Difficulty

enum HWDifficulty: String, CaseIterable, Hashable, Sendable, Identifiable {
    case easy, medium, hard

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .easy:   return "Easy"
        case .medium: return "Medium"
        case .hard:   return "Hard"
        }
    }

    /// A glyph as well as a word, so difficulty never rides on colour alone.
    var icon: String {
        switch self {
        case .easy:   return "circle"
        case .medium: return "circle.lefthalf.filled"
        case .hard:   return "circle.fill"
        }
    }
}

// MARK: - Islands and connections

struct HWIsland: Identifiable, Hashable, Sendable {
    let id: Int
    let position: HWPoint
    /// How many bridge-ends this island must finish with.
    let required: Int
}

/// A place a bridge could run: between two islands facing each other down a row
/// or column with nothing in between. Generated once per puzzle.
struct HWConnection: Identifiable, Hashable, Sendable {
    let id: Int
    let a: Int
    let b: Int
    let horizontal: Bool
    /// The islands' positions, kept alongside so drawing and crossing tests do
    /// not have to go back to the island table.
    let from: HWPoint
    let to: HWPoint

    func touches(_ island: Int) -> Bool { a == island || b == island }

    func other(than island: Int) -> Int { a == island ? b : a }
}

// MARK: - The puzzle

struct HWPuzzle: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let width: Int
    let height: Int
    let islands: [HWIsland]
    let connections: [HWConnection]
    /// Pairs of connection ids that would cross each other.
    let crossings: [Int: [Int]]
    /// The bridge counts the puzzle was built from, for verification and hints.
    let solution: [Int]

    /// Connection ids touching each island.
    let connectionsByIsland: [Int: [Int]]

    init(id: String,
         name: String,
         width: Int,
         height: Int,
         islands: [HWIsland],
         connections: [HWConnection],
         solution: [Int]) {
        self.id = id
        self.name = name
        self.width = width
        self.height = height
        self.islands = islands
        self.connections = connections
        self.solution = solution

        var byIsland: [Int: [Int]] = [:]
        for connection in connections {
            byIsland[connection.a, default: []].append(connection.id)
            byIsland[connection.b, default: []].append(connection.id)
        }
        self.connectionsByIsland = byIsland
        self.crossings = Self.crossings(among: connections)
    }

    /// Two bridges cross when one runs across the other's span. Islands never
    /// sit mid-span — a connection is only made between islands that face each
    /// other with nothing between — so this is a plain segment intersection.
    static func crossings(among connections: [HWConnection]) -> [Int: [Int]] {
        var out: [Int: [Int]] = [:]
        for first in connections where first.horizontal {
            for second in connections where !second.horizontal {
                let y = first.from.y
                let x = second.from.x
                let spansX = min(first.from.x, first.to.x) < x && x < max(first.from.x, first.to.x)
                let spansY = min(second.from.y, second.to.y) < y && y < max(second.from.y, second.to.y)
                guard spansX && spansY else { continue }
                out[first.id, default: []].append(second.id)
                out[second.id, default: []].append(first.id)
            }
        }
        return out
    }

    func island(_ id: Int) -> HWIsland? {
        islands.indices.contains(id) ? islands[id] : nil
    }

    func island(at point: HWPoint) -> HWIsland? {
        islands.first { $0.position == point }
    }

    /// The connection joining two islands, if they face each other at all.
    func connection(between a: Int, and b: Int) -> HWConnection? {
        connections.first { ($0.a == a && $0.b == b) || ($0.a == b && $0.b == a) }
    }
}

// MARK: - The board the player is building

struct HWBoard: Hashable, Sendable {
    /// Bridges laid on each connection, 0 to 2, indexed by connection id.
    private(set) var bridges: [Int]

    init(connectionCount: Int) {
        bridges = Array(repeating: 0, count: connectionCount)
    }

    subscript(connection: Int) -> Int {
        get { bridges.indices.contains(connection) ? bridges[connection] : 0 }
        set {
            guard bridges.indices.contains(connection) else { return }
            bridges[connection] = min(max(newValue, 0), 2)
        }
    }

    var isEmpty: Bool { bridges.allSatisfy { $0 == 0 } }

    /// Bridge-ends currently landing on an island.
    func degree(of island: Int, in puzzle: HWPuzzle) -> Int {
        (puzzle.connectionsByIsland[island] ?? []).reduce(0) { $0 + self[$1] }
    }

    /// An island that has exactly as many bridges as it asked for. Shown dimmed,
    /// which is the single biggest aid to reading a part-finished board.
    func isSatisfied(_ island: HWIsland, in puzzle: HWPuzzle) -> Bool {
        degree(of: island.id, in: puzzle) == island.required
    }

    func isOverloaded(_ island: HWIsland, in puzzle: HWPuzzle) -> Bool {
        degree(of: island.id, in: puzzle) > island.required
    }

    /// Whether a bridge here would run through one already crossing it. The rule
    /// is enforced when laying a bridge rather than reported afterwards — an
    /// illegal board is never a state the player can get into.
    func wouldCross(_ connection: Int, in puzzle: HWPuzzle) -> Bool {
        (puzzle.crossings[connection] ?? []).contains { self[$0] > 0 }
    }

    /// Every island joined to every other. The rule players forget, and the
    /// reason a board with all its sums right can still be unfinished.
    func isConnected(in puzzle: HWPuzzle) -> Bool {
        guard let first = puzzle.islands.first else { return true }
        var seen: Set<Int> = [first.id]
        var frontier = [first.id]
        while let island = frontier.popLast() {
            for connectionID in puzzle.connectionsByIsland[island] ?? []
            where self[connectionID] > 0 {
                guard let connection = puzzle.connections.first(where: { $0.id == connectionID })
                else { continue }
                let neighbour = connection.other(than: island)
                if seen.insert(neighbour).inserted { frontier.append(neighbour) }
            }
        }
        return seen.count == puzzle.islands.count
    }

    func isSolved(_ puzzle: HWPuzzle) -> Bool {
        puzzle.islands.allSatisfy { isSatisfied($0, in: puzzle) } && isConnected(in: puzzle)
    }
}
