//
//  NLModels.swift
//  SwiftUI2048
//
//  Numberlink — pairs of terminals, and the paths that join them.
//
//  Each colour appears twice on the board. Join the pair with a path of
//  neighbouring cells; paths may not cross or overlap; and — the rule that makes
//  the puzzle rather than a doodle — every cell must end up used. Full coverage
//  is what turns a board with countless sloppy answers into one with a single
//  tight one.
//
//  A board is stored as an ordered list of cells per colour, with a grid of
//  owners kept alongside for lookups. The list is what the player is drawing;
//  the grid is what the rules ask about.
//

import Foundation

// MARK: - Geometry

struct NLPoint: Hashable, Codable, Sendable {
    var x: Int
    var y: Int

    var neighbours: [NLPoint] {
        [NLPoint(x: x + 1, y: y), NLPoint(x: x - 1, y: y),
         NLPoint(x: x, y: y + 1), NLPoint(x: x, y: y - 1)]
    }

    func isAdjacent(to other: NLPoint) -> Bool {
        abs(x - other.x) + abs(y - other.y) == 1
    }
}

// MARK: - Difficulty

enum NLDifficulty: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case easy, medium, hard, expert

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .easy:   return "Easy"
        case .medium: return "Medium"
        case .hard:   return "Hard"
        case .expert: return "Expert"
        }
    }

    var icon: String {
        switch self {
        case .easy:   return "circle"
        case .medium: return "circle.lefthalf.filled"
        case .hard:   return "circle.fill"
        case .expert: return "circle.hexagongrid.fill"
        }
    }

    /// Two board sizes to a tier, so a tier is a run of boards that grow rather
    /// than a single size repeated.
    var sizes: [Int] {
        switch self {
        case .easy:   return [5, 6]
        case .medium: return [7, 8]
        case .hard:   return [9, 10]
        case .expert: return [11, 12]
        }
    }

    static func forSize(_ size: Int) -> NLDifficulty {
        allCases.first { $0.sizes.contains(size) } ?? .expert
    }
}

// MARK: - The puzzle

struct NLPuzzle: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let size: Int
    /// The answer, as an ordered run of cells per colour. Stored rather than
    /// inferred: a flow is allowed to run alongside itself, so "the ends are the
    /// cells with one same-coloured neighbour" is not true in general, and
    /// reconstructing a route by walking the grid can take the wrong turn where
    /// a flow touches itself.
    let solutionPaths: [[NLPoint]]
    /// `solution[y][x]` — which colour owns each cell.
    let solution: [[Int]]
    /// The two ends of each colour's run.
    let terminals: [(a: NLPoint, b: NLPoint)]

    var colours: Int { solutionPaths.count }

    init?(id: String, name: String, size: Int, solutionPaths: [[NLPoint]]) {
        guard solutionPaths.allSatisfy({ $0.count >= 2 }) else { return nil }
        self.id = id
        self.name = name
        self.size = size
        self.solutionPaths = solutionPaths
        self.terminals = solutionPaths.map { (a: $0[0], b: $0[$0.count - 1]) }

        var grid = Array(repeating: Array(repeating: -1, count: size), count: size)
        for (colour, path) in solutionPaths.enumerated() {
            for point in path {
                guard point.x >= 0, point.y >= 0, point.x < size, point.y < size,
                      grid[point.y][point.x] == -1 else { return nil }
                grid[point.y][point.x] = colour
            }
        }
        guard !grid.contains(where: { $0.contains(-1) }) else { return nil }
        self.solution = grid
    }

    static func == (lhs: NLPuzzle, rhs: NLPuzzle) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    func contains(_ point: NLPoint) -> Bool {
        point.x >= 0 && point.y >= 0 && point.x < size && point.y < size
    }

    /// Which colour has a terminal here, if any.
    func terminal(at point: NLPoint) -> Int? {
        terminals.firstIndex { $0.a == point || $0.b == point }
    }

    func isTerminal(_ point: NLPoint, of colour: Int) -> Bool {
        guard terminals.indices.contains(colour) else { return false }
        return terminals[colour].a == point || terminals[colour].b == point
    }

    func otherTerminal(of colour: Int, from point: NLPoint) -> NLPoint? {
        guard terminals.indices.contains(colour) else { return nil }
        if terminals[colour].a == point { return terminals[colour].b }
        if terminals[colour].b == point { return terminals[colour].a }
        return nil
    }
}

// MARK: - The board the player is drawing

struct NLBoard: Sendable {
    let size: Int
    /// Cells of each colour's path, in the order they were drawn.
    private(set) var paths: [[NLPoint]]
    /// Which colour owns each cell, or -1. Kept alongside `paths` so the rules
    /// never have to search a list.
    private(set) var owner: [Int]

    init(puzzle: NLPuzzle) {
        size = puzzle.size
        paths = Array(repeating: [], count: puzzle.colours)
        owner = Array(repeating: -1, count: puzzle.size * puzzle.size)
    }

    private func index(_ point: NLPoint) -> Int { point.y * size + point.x }

    func contains(_ point: NLPoint) -> Bool {
        point.x >= 0 && point.y >= 0 && point.x < size && point.y < size
    }

    func ownerOf(_ point: NLPoint) -> Int {
        contains(point) ? owner[index(point)] : -1
    }

    func isFree(_ point: NLPoint) -> Bool { ownerOf(point) == -1 }

    var filledCount: Int { owner.filter { $0 >= 0 }.count }

    var isFull: Bool { !owner.contains(-1) }

    // MARK: Drawing

    /// Starts a colour's path afresh at one of its terminals.
    mutating func begin(colour: Int, at point: NLPoint) {
        clear(colour: colour)
        paths[colour] = [point]
        owner[index(point)] = colour
    }

    /// Extends a path by one neighbouring cell. Cells belonging to other colours
    /// are taken over — drawing through someone else's path shortens theirs,
    /// which is what makes the board feel like something you can rearrange.
    mutating func extend(colour: Int, to point: NLPoint) {
        guard contains(point), let head = paths[colour].last, head.isAdjacent(to: point) else { return }

        // Doubling back along your own path rubs it out instead.
        if paths[colour].count >= 2, paths[colour][paths[colour].count - 2] == point {
            let dropped = paths[colour].removeLast()
            owner[index(dropped)] = -1
            return
        }
        guard !paths[colour].contains(point) else { return }

        let existing = ownerOf(point)
        if existing >= 0, existing != colour {
            truncate(colour: existing, atAndAfter: point)
        }
        paths[colour].append(point)
        owner[index(point)] = colour
    }

    /// Cuts another colour's path back to just before the cell being taken.
    private mutating func truncate(colour: Int, atAndAfter point: NLPoint) {
        guard let cut = paths[colour].firstIndex(of: point) else { return }
        for dropped in paths[colour][cut...] {
            if owner[index(dropped)] == colour { owner[index(dropped)] = -1 }
        }
        paths[colour].removeSubrange(cut...)
    }

    /// Turns a path round, so a drag picked up at the far end draws onward
    /// rather than having to be rubbed out first.
    mutating func reverse(colour: Int) {
        paths[colour].reverse()
    }

    mutating func clear(colour: Int) {
        for point in paths[colour] where owner[index(point)] == colour {
            owner[index(point)] = -1
        }
        paths[colour] = []
    }

    mutating func clearAll() {
        for colour in paths.indices { clear(colour: colour) }
    }

    // MARK: Reading

    func path(_ colour: Int) -> [NLPoint] {
        paths.indices.contains(colour) ? paths[colour] : []
    }

    /// A colour whose path runs from one of its terminals to the other.
    func isJoined(_ colour: Int, in puzzle: NLPuzzle) -> Bool {
        let path = self.path(colour)
        guard let first = path.first, let last = path.last, path.count >= 2 else { return false }
        return puzzle.isTerminal(first, of: colour) && puzzle.isTerminal(last, of: colour)
            && first != last
    }

    func joinedCount(in puzzle: NLPuzzle) -> Int {
        (0..<puzzle.colours).count { isJoined($0, in: puzzle) }
    }

    /// Solved when every colour is joined and no cell is left over.
    func isSolved(_ puzzle: NLPuzzle) -> Bool {
        isFull && (0..<puzzle.colours).allSatisfy { isJoined($0, in: puzzle) }
    }
}

// MARK: - Content

extension NLPuzzleFile {
    /// What the app falls back to when the content file cannot be read.
    static let empty = NLPuzzleFile(schema: 0, note: "", puzzles: [])
}

struct NLPuzzleFile: Codable, Sendable {
    let schema: Int
    let note: String
    let puzzles: [Entry]

    struct Entry: Codable, Sendable {
        let id: String
        let name: String
        let difficulty: String
        let size: Int
        /// One entry per colour: the cells of its run, in order, as [x, y].
        let paths: [[[Int]]]
    }
}

/// The shipped puzzles, decoded once.
final class NLCatalog: @unchecked Sendable {

    static let shared = NLCatalog()

    let puzzles: [NLPuzzle]

    private init() {
        puzzles = Self.load().puzzles.compactMap(Self.build)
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
    private static func load() -> NLPuzzleFile {
        let candidates = [Bundle.main, Bundle(for: BundleToken.self)]
        guard let url = candidates.compactMap({
            $0.url(forResource: "numberlink_puzzles", withExtension: "json")
        }).first, let data = try? Data(contentsOf: url) else {
            assertionFailure("numberlink_puzzles.json is missing from the bundle")
            return .empty
        }
        do {
            return try JSONDecoder().decode(NLPuzzleFile.self, from: data)
        } catch {
            // Loud in development, survivable in the wild.
            assertionFailure("numberlink_puzzles.json failed to decode: \(error)")
            return .empty
        }
    }

    private static func build(_ entry: NLPuzzleFile.Entry) -> NLPuzzle? {
        let paths = entry.paths.map { path in
            path.compactMap { pair -> NLPoint? in
                pair.count == 2 ? NLPoint(x: pair[0], y: pair[1]) : nil
            }
        }
        guard paths.allSatisfy({ $0.count >= 2 }) else { return nil }
        return NLPuzzle(id: entry.id, name: entry.name, size: entry.size,
                        solutionPaths: paths)
    }

    func puzzles(_ difficulty: NLDifficulty) -> [NLPuzzle] {
        puzzles.filter { $0.id.hasPrefix(difficulty.rawValue + "-") }
    }

    func puzzle(_ id: String) -> NLPuzzle? { puzzles.first { $0.id == id } }
}

// MARK: - Telling the colours apart

/// Each flow gets a colour *and* a glyph, and the pair has to be unique.
///
/// This started at sixteen and was caught by a validation pass, not by a test: a
/// generated 11x11 carries twenty flows, and `symbol(colour)` wrapped round with
/// `% 16`, so flows 0 and 16 came out identically drawn *and* identically
/// coloured. Two indistinguishable flows is not a hard puzzle, it is a broken
/// one. Twenty-four glyphs now, over twelve colours, so a colour repeats only
/// against a different shape — and `NLPalette.count` is asserted against every
/// shipped board.
enum NLPalette {

    static let symbols = [
        "circle.fill", "square.fill", "triangle.fill", "diamond.fill",
        "star.fill", "heart.fill", "hexagon.fill", "seal.fill",
        "drop.fill", "leaf.fill", "flame.fill", "moon.fill",
        "sun.max.fill", "bolt.fill", "cloud.fill", "shield.fill",
        "pentagon.fill", "octagon.fill", "capsule.fill", "rhombus.fill",
        "snowflake", "sparkle", "key.fill", "crown.fill",
    ]

    static let names = [
        "circle", "square", "triangle", "diamond",
        "star", "heart", "hexagon", "seal",
        "drop", "leaf", "flame", "moon",
        "sun", "bolt", "cloud", "shield",
        "pentagon", "octagon", "capsule", "rhombus",
        "snowflake", "sparkle", "key", "crown",
    ]

    /// The most flows a board may carry and still have every one of them
    /// tellable from every other.
    static var count: Int { symbols.count }

    static func symbol(_ colour: Int) -> String { symbols[colour % symbols.count] }

    /// A spoken name, for VoiceOver — "the star flow" beats "flow 5".
    static func name(_ colour: Int) -> String { names[colour % names.count] }
}
