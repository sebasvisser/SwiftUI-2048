//
//  TEGameLogic.swift
//  SwiftUI2048
//
//  Tessera — the game around the puzzle.
//
//  Deliberately unhurried: no clock, no lives, no penalty for being wrong for a
//  while. Being wrong for a while is most of the game. Nothing tells the player
//  they have made a mistake unless they ask, which is the same bargain
//  Minesweeper makes and the reason it is still played.
//
//  There is no Timer here and nothing to pause — the whole game is a value the
//  view reads.
//

import Foundation
import Observation

@Observable
final class TEGameLogic {

    // MARK: What the player is doing

    /// Whether a tap fills a tile or marks it as background.
    enum Mode: String, CaseIterable, Identifiable {
        case fill, mark

        var id: String { rawValue }

        var displayName: String { self == .fill ? "Fill" : "Mark" }
        var icon: String { self == .fill ? "square.fill" : "xmark" }
    }

    private(set) var puzzle: TEPuzzle
    private(set) var board: TEBoard
    var mode: Mode = .fill

    private(set) var isSolved = false
    private(set) var hintsUsed = 0
    /// Set by Check, cleared by the next edit.
    private(set) var flaggedMistakes: Set<Int> = []
    /// The tile a hint just pointed at, so the view can draw attention to it.
    private(set) var hintedCell: (row: Int, column: Int)?

    private let random: TMRandomSource
    /// Counter for endless puzzles, so each is a fresh seed but reproducible.
    private var endlessIndex: Int

    // MARK: Persistence

    static let highScoreKey = "TesseraHighScore"
    static let gamesPlayedKey = "TesseraGamesPlayed"
    private static let solvedKey = "TesseraSolvedPuzzles"

    /// Pictures completed, which is the number worth showing on a scoreboard.
    static var highScore: Int { UserDefaults.standard.integer(forKey: highScoreKey) }
    static var gamesPlayed: Int { UserDefaults.standard.integer(forKey: gamesPlayedKey) }

    static var solvedIDs: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: solvedKey) ?? [])
    }

    private static func recordSolved(_ id: String) {
        var solved = solvedIDs
        guard solved.insert(id).inserted else { return }
        UserDefaults.standard.set(Array(solved), forKey: solvedKey)
        // Endless fragments are endless; only the authored pictures are a score.
        let authored = solved.filter { !$0.hasPrefix("endless-") }
        UserDefaults.standard.set(authored.count, forKey: highScoreKey)
    }

    // MARK: Init

    init(puzzle: TEPuzzle, random: TMRandomSource = TMSystemRandom()) {
        self.puzzle = puzzle
        self.board = TEBoard(width: puzzle.width, height: puzzle.height)
        self.random = random
        self.endlessIndex = Self.gamesPlayed
        UserDefaults.standard.set(Self.gamesPlayed + 1, forKey: Self.gamesPlayedKey)
    }

    // MARK: Editing

    /// What a tap on this tile should turn it into, given the current mode.
    /// Tapping a tile that already says what you are saying clears it, so one
    /// finger can both write and rub out.
    func valueAfterTapping(row: Int, column: Int) -> TECell {
        let current = board[row, column]
        switch mode {
        case .fill: return current == .filled ? .unknown : .filled
        case .mark: return current == .marked ? .unknown : .marked
        }
    }

    func set(row: Int, column: Int, to value: TECell) {
        guard !isSolved, board.contains(row: row, column: column) else { return }
        guard board[row, column] != value else { return }
        board[row, column] = value
        flaggedMistakes.removeAll()
        hintedCell = nil
        checkForCompletion()
    }

    func tap(row: Int, column: Int) {
        set(row: row, column: column, to: valueAfterTapping(row: row, column: column))
    }

    func clear() {
        board = TEBoard(width: puzzle.width, height: puzzle.height)
        flaggedMistakes.removeAll()
        hintedCell = nil
        isSolved = false
    }

    // MARK: Help

    /// Fills in the easiest tile the player has not settled. Costs nothing but
    /// pride — the count is shown, and that is the whole penalty.
    func hint() {
        guard !isSolved,
              let next = TESolver.nextHint(for: puzzle, board: board) else { return }
        hintsUsed += 1
        board[next.row, next.column] = next.filled ? .filled : .marked
        hintedCell = (next.row, next.column)
        flaggedMistakes.removeAll()
        checkForCompletion()
    }

    /// Points at tiles filled in that are not part of the picture. Only ever run
    /// when asked for.
    func check() {
        let wrong = board.mistakes(against: puzzle)
        flaggedMistakes = Set(wrong.map { $0.row * puzzle.width + $0.column })
    }

    var hasFlaggedMistakes: Bool { !flaggedMistakes.isEmpty }

    func isFlagged(row: Int, column: Int) -> Bool {
        flaggedMistakes.contains(row * puzzle.width + column)
    }

    // MARK: Line completion

    /// A line whose filled tiles already read as its clue. Dimming these is the
    /// single biggest quality-of-life win in a nonogram, and it is only a
    /// presentation of what the player has written — never a hint.
    func isRowSatisfied(_ row: Int) -> Bool {
        guard row >= 0, row < puzzle.height else { return false }
        return TEPuzzle.clues(for: board.row(row).map(\.isFilled)) == puzzle.rowClues[row]
    }

    func isColumnSatisfied(_ column: Int) -> Bool {
        guard column >= 0, column < puzzle.width else { return false }
        return TEPuzzle.clues(for: board.column(column).map(\.isFilled)) == puzzle.colClues[column]
    }

    // MARK: Progress

    var filledCount: Int { board.filledCount }
    var targetCount: Int { puzzle.filledCount }

    private func checkForCompletion() {
        guard !isSolved, board.matches(puzzle) else { return }
        isSolved = true
        Self.recordSolved(puzzle.id)
    }

    // MARK: Moving on

    func load(_ next: TEPuzzle) {
        puzzle = next
        board = TEBoard(width: next.width, height: next.height)
        isSolved = false
        hintsUsed = 0
        flaggedMistakes.removeAll()
        hintedCell = nil
        UserDefaults.standard.set(Self.gamesPlayed + 1, forKey: Self.gamesPlayedKey)
    }

    /// A fresh generated picture at the current puzzle's size.
    func loadEndless() {
        endlessIndex += 1
        let side = puzzle.width
        let difficulty = puzzle.difficulty
        if let next = TEGenerator.puzzle(width: side, height: side,
                                         difficulty: difficulty,
                                         index: endlessIndex,
                                         random: random) {
            load(next)
        }
    }
}
