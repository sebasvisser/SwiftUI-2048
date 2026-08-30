//
//  TEModels.swift
//  SwiftUI2048
//
//  Tessera — the puzzle.
//
//  A nonogram: numbers beside each row and column give the lengths of the runs
//  of filled tiles in it, and the picture falls out of the arithmetic. The one
//  rule that matters is that a puzzle must be reachable by deduction alone —
//  a nonogram you have to guess at is a broken nonogram — and that is enforced
//  by `TESolver`, at authoring time in Python and again in the tests here.
//
//  Clues are derived from the picture rather than stored beside it. Two copies
//  of the same fact drift apart eventually; one cannot.
//

import Foundation

// MARK: - Cells

/// What the player has said about a tile. `marked` is a note to themselves —
/// "this one is definitely background" — and never affects whether they win.
enum TECell: UInt8, Codable, Hashable, Sendable {
    case unknown = 0
    case filled
    case marked

    var isFilled: Bool { self == .filled }
}

// MARK: - Difficulty

enum TEDifficulty: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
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

// MARK: - The puzzle

struct TEPuzzle: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let width: Int
    let height: Int
    let difficulty: TEDifficulty
    /// `solution[row][column]`.
    let solution: [[Bool]]

    let rowClues: [[Int]]
    let colClues: [[Int]]

    init(id: String, name: String, difficulty: TEDifficulty, solution: [[Bool]]) {
        self.id = id
        self.name = name
        self.height = solution.count
        self.width = solution.first?.count ?? 0
        self.difficulty = difficulty
        self.solution = solution
        self.rowClues = solution.map { Self.clues(for: $0) }
        self.colClues = (0..<(solution.first?.count ?? 0)).map { column in
            Self.clues(for: solution.map { $0[column] })
        }
    }

    /// The run lengths printed beside a line. An empty line reads as a single
    /// zero, which is what a player expects to see rather than a blank.
    static func clues(for line: [Bool]) -> [Int] {
        var out: [Int] = []
        var run = 0
        for cell in line {
            if cell { run += 1 }
            else if run > 0 { out.append(run); run = 0 }
        }
        if run > 0 { out.append(run) }
        return out.isEmpty ? [0] : out
    }

    /// How many tiles the finished picture has, for progress display.
    var filledCount: Int {
        solution.reduce(0) { $0 + $1.filter { $0 }.count }
    }

    func isFilled(row: Int, column: Int) -> Bool {
        guard solution.indices.contains(row),
              solution[row].indices.contains(column) else { return false }
        return solution[row][column]
    }

    /// The longest clue list on each side, which sets how much room the gutters
    /// need before the grid can be laid out.
    var rowClueDepth: Int { rowClues.map(\.count).max() ?? 1 }
    var colClueDepth: Int { colClues.map(\.count).max() ?? 1 }
}

// MARK: - The board the player is working on

struct TEBoard: Hashable, Sendable {
    let width: Int
    let height: Int
    private(set) var cells: [TECell]

    init(width: Int, height: Int) {
        self.width = width
        self.height = height
        self.cells = Array(repeating: .unknown, count: width * height)
    }

    private func index(row: Int, column: Int) -> Int { row * width + column }

    func contains(row: Int, column: Int) -> Bool {
        row >= 0 && column >= 0 && row < height && column < width
    }

    subscript(row: Int, column: Int) -> TECell {
        get {
            guard contains(row: row, column: column) else { return .unknown }
            return cells[index(row: row, column: column)]
        }
        set {
            guard contains(row: row, column: column) else { return }
            cells[index(row: row, column: column)] = newValue
        }
    }

    func row(_ r: Int) -> [TECell] {
        guard r >= 0, r < height else { return [] }
        return (0..<width).map { self[r, $0] }
    }

    func column(_ c: Int) -> [TECell] {
        guard c >= 0, c < width else { return [] }
        return (0..<height).map { self[$0, c] }
    }

    /// Winning is about the filled tiles only — a player who never marks a
    /// single background tile has still solved the picture.
    func matches(_ puzzle: TEPuzzle) -> Bool {
        for row in 0..<height {
            for column in 0..<width {
                if (self[row, column] == .filled) != puzzle.isFilled(row: row, column: column) {
                    return false
                }
            }
        }
        return true
    }

    var filledCount: Int { cells.filter { $0 == .filled }.count }

    /// Tiles filled in that are not part of the picture. Used by Check, never
    /// shown unasked — being wrong for a while is most of the game.
    func mistakes(against puzzle: TEPuzzle) -> [(row: Int, column: Int)] {
        var out: [(Int, Int)] = []
        for row in 0..<height {
            for column in 0..<width
            where self[row, column] == .filled && !puzzle.isFilled(row: row, column: column) {
                out.append((row, column))
            }
        }
        return out
    }
}

// MARK: - Content

extension TEPuzzleFile {
    /// What the app falls back to when the content file cannot be read. The
    /// game then shows an empty list rather than taking the app down with it.
    static let empty = TEPuzzleFile(schema: 0, note: "", puzzles: [])
}

struct TEPuzzleFile: Codable, Sendable {
    let schema: Int
    let note: String
    let puzzles: [Entry]

    struct Entry: Codable, Sendable {
        let id: String
        let name: String
        let width: Int
        let height: Int
        let difficulty: String
        let rounds: Int
        /// Rows of `#` and `.`, exactly as drawn in the authoring script.
        let solution: [String]
    }
}

/// The shipped puzzles, decoded once.
final class TECatalog: @unchecked Sendable {

    static let shared = TECatalog()

    let puzzles: [TEPuzzle]

    private init() {
        let file = Self.load()
        puzzles = file.puzzles.map { entry in
            TEPuzzle(
                id: entry.id,
                name: entry.name,
                difficulty: TEDifficulty(rawValue: entry.difficulty) ?? .medium,
                solution: entry.solution.map { row in row.map { $0 == "#" } })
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
    private static func load() -> TEPuzzleFile {
        let candidates = [Bundle.main, Bundle(for: BundleToken.self)]
        guard let url = candidates.compactMap({
            $0.url(forResource: "tessera_puzzles", withExtension: "json")
        }).first, let data = try? Data(contentsOf: url) else {
            assertionFailure("tessera_puzzles.json is missing from the bundle")
            return .empty
        }
        do {
            return try JSONDecoder().decode(TEPuzzleFile.self, from: data)
        } catch {
            // Loud in development, survivable in the wild.
            assertionFailure("tessera_puzzles.json failed to decode: \(error)")
            return .empty
        }
    }

    func puzzles(_ difficulty: TEDifficulty) -> [TEPuzzle] {
        puzzles.filter { $0.difficulty == difficulty }
    }

    func puzzle(_ id: String) -> TEPuzzle? {
        puzzles.first { $0.id == id }
    }
}
