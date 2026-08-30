//
//  SLModels.swift
//  SwiftUI2048
//
//  Shoal — the board, and the one rule that makes it a game.
//
//  Drag through touching fish of the same kind to take them. That much is a
//  pleasant way to pass the time and nothing more. The rule that turns it into a
//  game is the ring: bring the chain back round onto itself and you take *every*
//  fish of that kind on the board, wherever it is.
//
//  Which means the obvious move — the long greedy chain — is usually the wrong
//  one, because it spends the very fish you needed to close a ring with. Almost
//  every interesting decision here comes from that tension.
//
//  Kinds are told apart by shape as well as colour. Six colours alone would
//  exclude anyone who cannot separate two of them, and the shapes cost nothing.
//

import Foundation

// MARK: - Geometry

struct SLPoint: Hashable, Codable, Sendable {
    var x: Int
    var y: Int

    /// Orthogonal neighbours only — a chain never runs diagonally.
    var neighbours: [SLPoint] {
        [SLPoint(x: x + 1, y: y), SLPoint(x: x - 1, y: y),
         SLPoint(x: x, y: y + 1), SLPoint(x: x, y: y - 1)]
    }

    func isAdjacent(to other: SLPoint) -> Bool {
        abs(x - other.x) + abs(y - other.y) == 1
    }
}

// MARK: - Kinds

/// What swims in the shoal. Each kind has a colour *and* a shape.
enum SLKind: Int, CaseIterable, Codable, Hashable, Sendable, Identifiable {
    case coral, aegean, olive, gold, plum, navy

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .coral:  return "coral"
        case .aegean: return "blue"
        case .olive:  return "green"
        case .gold:   return "gold"
        case .plum:   return "plum"
        case .navy:   return "navy"
        }
    }

    /// The shape drawn for this kind. Colour alone would leave the board
    /// unreadable for anyone who cannot separate two of these hues.
    var shape: SLShape {
        switch self {
        case .coral:  return .circle
        case .aegean: return .square
        case .olive:  return .triangle
        case .gold:   return .diamond
        case .plum:   return .hexagon
        case .navy:   return .star
        }
    }

    /// Spoken form, for VoiceOver: "green triangle" is unambiguous where
    /// "green" alone might not be.
    var spoken: String { "\(displayName) \(shape.spoken)" }
}

enum SLShape: Hashable, Sendable {
    case circle, square, triangle, diamond, hexagon, star

    var spoken: String {
        switch self {
        case .circle:   return "circle"
        case .square:   return "square"
        case .triangle: return "triangle"
        case .diamond:  return "diamond"
        case .hexagon:  return "hexagon"
        case .star:     return "star"
        }
    }
}

// MARK: - Dots

/// One fish. The identity is kept across falls so the view can animate a dot
/// moving down rather than one vanishing and another appearing.
struct SLDot: Identifiable, Hashable, Sendable {
    let id: Int
    var kind: SLKind
}

// MARK: - The board

struct SLBoard: Hashable, Sendable {
    let width: Int
    let height: Int
    /// Row-major, `y == 0` at the top. Never holds nil once settled.
    private(set) var dots: [SLDot]

    private var nextID: Int

    init(width: Int, height: Int, kinds: Int, random: TMRandomSource) {
        self.width = width
        self.height = height
        self.dots = []
        self.nextID = 0
        for _ in 0..<(width * height) {
            dots.append(SLDot(id: nextID, kind: Self.draw(kinds: kinds, random: random)))
            nextID += 1
        }
    }

    private static func draw(kinds: Int, random: TMRandomSource) -> SLKind {
        SLKind(rawValue: random.int(in: 0...(max(1, kinds) - 1))) ?? .coral
    }

    func contains(_ point: SLPoint) -> Bool {
        point.x >= 0 && point.y >= 0 && point.x < width && point.y < height
    }

    private func index(_ point: SLPoint) -> Int { point.y * width + point.x }

    subscript(point: SLPoint) -> SLDot? {
        guard contains(point) else { return nil }
        return dots[index(point)]
    }

    func kind(at point: SLPoint) -> SLKind? { self[point]?.kind }

    /// Every square holding a given kind — what a closed ring takes.
    func positions(of kind: SLKind) -> [SLPoint] {
        (0..<height).flatMap { y in
            (0..<width).compactMap { x in
                let point = SLPoint(x: x, y: y)
                return self[point]?.kind == kind ? point : nil
            }
        }
    }

    func count(of kind: SLKind) -> Int { positions(of: kind).count }

    /// Takes the given squares out and lets the rest fall, refilling the gaps at
    /// the top. Returns how many of each kind were taken, which is what the
    /// level's goals are counted against.
    mutating func take(_ taken: Set<SLPoint>,
                       kinds: Int,
                       random: TMRandomSource) -> [SLKind: Int] {
        var tally: [SLKind: Int] = [:]
        for point in taken {
            guard let dot = self[point] else { continue }
            tally[dot.kind, default: 0] += 1
        }

        // Column by column: keep what survived, in order, then top up above it.
        for x in 0..<width {
            var column: [SLDot] = []
            for y in 0..<height {
                let point = SLPoint(x: x, y: y)
                guard !taken.contains(point), let dot = self[point] else { continue }
                column.append(dot)
            }
            let missing = height - column.count
            var fresh: [SLDot] = []
            for _ in 0..<missing {
                fresh.append(SLDot(id: nextID, kind: Self.draw(kinds: kinds, random: random)))
                nextID += 1
            }
            let rebuilt = fresh + column
            for y in 0..<height {
                dots[index(SLPoint(x: x, y: y))] = rebuilt[y]
            }
        }
        return tally
    }
}

// MARK: - Chains

/// The path being dragged. Knows whether it has closed on itself, which is the
/// only thing about it that really matters.
struct SLChain: Hashable, Sendable {
    private(set) var points: [SLPoint] = []
    private(set) var kind: SLKind?
    /// True once the chain has come back round onto a square it already held.
    private(set) var isRing = false

    var isEmpty: Bool { points.isEmpty }
    var count: Int { points.count }
    /// A chain of one takes nothing; two touching fish are the smallest catch.
    var isTakeable: Bool { points.count >= 2 }

    var head: SLPoint? { points.last }

    mutating func begin(at point: SLPoint, kind: SLKind) {
        points = [point]
        self.kind = kind
        isRing = false
    }

    /// What happens when the finger reaches `point`.
    ///
    /// Stepping back onto the previous square rubs the last step out, which is
    /// how a misdrag is undone without lifting off. Stepping onto any *other*
    /// square already in the chain closes the ring.
    @discardableResult
    mutating func extend(to point: SLPoint, kind dotKind: SLKind) -> Bool {
        guard let head, let kind, dotKind == kind, head.isAdjacent(to: point) else { return false }

        if points.count >= 2, points[points.count - 2] == point {
            points.removeLast()
            // Rubbing out cannot un-close a ring that a later square made; the
            // ring is recomputed from what is left.
            isRing = Self.closes(points)
            return true
        }
        if points.contains(point) {
            points.append(point)
            isRing = true
            return true
        }
        points.append(point)
        return true
    }

    /// Whether a sequence revisits any square — the definition of a ring here.
    private static func closes(_ points: [SLPoint]) -> Bool {
        Set(points).count != points.count
    }

    mutating func clear() {
        points = []
        kind = nil
        isRing = false
    }

    /// The squares this chain takes from the board. A ring takes every square of
    /// its kind; anything else takes only what it ran through.
    func taken(from board: SLBoard) -> Set<SLPoint> {
        guard let kind, isTakeable else { return [] }
        return isRing ? Set(board.positions(of: kind)) : Set(points)
    }
}

// MARK: - Levels

struct SLLevel: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let blurb: String
    let width: Int
    let height: Int
    /// How many of the six kinds are in play. Fewer kinds means denser boards
    /// and easier rings.
    let kinds: Int
    let moves: Int
    /// How many of each kind must be taken, by raw kind value.
    let goals: [Int: Int]

    var goalKinds: [(kind: SLKind, count: Int)] {
        goals.keys.sorted().compactMap { raw in
            guard let kind = SLKind(rawValue: raw), let count = goals[raw] else { return nil }
            return (kind, count)
        }
    }

    var totalGoal: Int { goals.values.reduce(0, +) }
}

// MARK: - Content

extension SLLevelFile {
    /// What the app falls back to when the content file cannot be read.
    static let empty = SLLevelFile(schema: 0, note: "", levels: [])
}

struct SLLevelFile: Codable, Sendable {
    let schema: Int
    let note: String
    let levels: [Entry]

    struct Entry: Codable, Sendable {
        let id: String
        let name: String
        let blurb: String
        let width: Int
        let height: Int
        let kinds: Int
        let moves: Int
        /// Kind value to how many must be taken.
        let goals: [String: Int]
    }
}

final class SLCatalog: @unchecked Sendable {

    static let shared = SLCatalog()

    let levels: [SLLevel]

    private init() {
        levels = Self.load().levels.map { entry in
            var goals: [Int: Int] = [:]
            for (key, value) in entry.goals {
                if let raw = Int(key) { goals[raw] = value }
            }
            return SLLevel(id: entry.id, name: entry.name, blurb: entry.blurb,
                           width: entry.width, height: entry.height,
                           kinds: entry.kinds, moves: entry.moves, goals: goals)
        }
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
    private static func load() -> SLLevelFile {
        let candidates = [Bundle.main, Bundle(for: BundleToken.self)]
        guard let url = candidates.compactMap({
            $0.url(forResource: "shoal_levels", withExtension: "json")
        }).first, let data = try? Data(contentsOf: url) else {
            assertionFailure("shoal_levels.json is missing from the bundle")
            return .empty
        }
        do {
            return try JSONDecoder().decode(SLLevelFile.self, from: data)
        } catch {
            // Loud in development, survivable in the wild.
            assertionFailure("shoal_levels.json failed to decode: \(error)")
            return .empty
        }
    }

    func level(_ id: String) -> SLLevel? { levels.first { $0.id == id } }
}
