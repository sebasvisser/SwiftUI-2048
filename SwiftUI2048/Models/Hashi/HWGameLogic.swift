//
//  HWGameLogic.swift
//  SwiftUI2048
//
//  Hashi — playing it.
//
//  Bridges are laid by naming their two ends: tap an island, then tap one it
//  faces. Tapping the same pair again adds the second bridge, and once more
//  takes them both away. Naming both ends rather than dragging along a line
//  means the target is always a whole island rather than a hairline, which is
//  the difference between a puzzle you can play on a phone and one you cannot.
//
//  Illegal states are simply unreachable: a bridge that would cross another is
//  never laid, so the board is always a legal position and there is nothing to
//  scold the player about.
//

import Foundation
import Observation

@Observable
final class HWGameLogic {

    private(set) var puzzle: HWPuzzle
    private(set) var board: HWBoard

    /// The island waiting for a partner, if the player has tapped one.
    private(set) var selectedIsland: Int?
    private(set) var isSolved = false
    private(set) var hintsUsed = 0
    /// The bridge a hint just laid, so the view can draw attention to it.
    private(set) var hintedConnection: Int?
    /// Set when a tap could not become a bridge, so the view can say why.
    private(set) var refusal: String?

    // MARK: Persistence

    static let highScoreKey = "HashiHighScore"
    static let gamesPlayedKey = "HashiGamesPlayed"
    private static let solvedKey = "HashiSolvedPuzzles"

    static var highScore: Int { UserDefaults.standard.integer(forKey: highScoreKey) }
    static var gamesPlayed: Int { UserDefaults.standard.integer(forKey: gamesPlayedKey) }
    static var solvedIDs: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: solvedKey) ?? [])
    }

    private static func recordSolved(_ id: String) {
        var solved = solvedIDs
        guard solved.insert(id).inserted else { return }
        UserDefaults.standard.set(Array(solved), forKey: solvedKey)
        UserDefaults.standard.set(solved.count, forKey: highScoreKey)
    }

    // MARK: Init

    init(puzzle: HWPuzzle) {
        self.puzzle = puzzle
        self.board = HWBoard(connectionCount: puzzle.connections.count)
        UserDefaults.standard.set(Self.gamesPlayed + 1, forKey: Self.gamesPlayedKey)
    }

    // MARK: Reading

    func degree(of island: HWIsland) -> Int { board.degree(of: island.id, in: puzzle) }
    func isSatisfied(_ island: HWIsland) -> Bool { board.isSatisfied(island, in: puzzle) }
    func isOverloaded(_ island: HWIsland) -> Bool { board.isOverloaded(island, in: puzzle) }

    /// Islands the selected one faces and could still be joined to.
    var candidatePartners: Set<Int> {
        guard let selectedIsland else { return [] }
        return Set((puzzle.connectionsByIsland[selectedIsland] ?? []).compactMap { id in
            guard let connection = puzzle.connections.first(where: { $0.id == id }) else { return nil }
            // A pair already carrying two bridges is still a target — tapping it
            // takes them away again.
            if board[id] == 0, board.wouldCross(id, in: puzzle) { return nil }
            return connection.other(than: selectedIsland)
        })
    }

    var bridgesLaid: Int { puzzle.connections.reduce(0) { $0 + board[$1.id] } }
    var bridgesRequired: Int { puzzle.solution.reduce(0, +) }

    // MARK: Playing

    func tapIsland(_ id: Int) {
        guard !isSolved else { return }
        refusal = nil
        hintedConnection = nil

        guard let selected = selectedIsland else {
            selectedIsland = id
            return
        }
        if selected == id {
            selectedIsland = nil
            return
        }
        guard let connection = puzzle.connection(between: selected, and: id) else {
            // Not facing each other — treat the tap as choosing a new start
            // rather than as an error, which is almost always what was meant.
            selectedIsland = id
            return
        }
        cycle(connection.id)
        selectedIsland = nil
    }

    /// 0 → 1 → 2 → 0. The only way bridges change.
    func cycle(_ connectionID: Int) {
        guard !isSolved else { return }
        let current = board[connectionID]
        if current == 0, board.wouldCross(connectionID, in: puzzle) {
            refusal = "A bridge already crosses there."
            return
        }
        board[connectionID] = (current + 1) % 3
        refusal = nil
        checkForCompletion()
    }

    func clearSelection() {
        selectedIsland = nil
        refusal = nil
    }

    func clear() {
        board = HWBoard(connectionCount: puzzle.connections.count)
        selectedIsland = nil
        hintedConnection = nil
        refusal = nil
        isSolved = false
    }

    // MARK: Help

    /// Lays one bridge the answer requires. Taken from the answer rather than
    /// from the board, so it is still right when the player has gone wrong.
    func hint() {
        guard !isSolved,
              let next = HWSolver.nextHint(for: puzzle, board: board) else { return }
        hintsUsed += 1
        board[next.connection] = next.count
        hintedConnection = next.connection
        selectedIsland = nil
        refusal = nil
        checkForCompletion()
    }

    private func checkForCompletion() {
        guard !isSolved, board.isSolved(puzzle) else { return }
        isSolved = true
        selectedIsland = nil
        Self.recordSolved(puzzle.id)
    }

    // MARK: Moving on

    func load(_ next: HWPuzzle) {
        puzzle = next
        board = HWBoard(connectionCount: next.connections.count)
        selectedIsland = nil
        hintedConnection = nil
        refusal = nil
        isSolved = false
        hintsUsed = 0
        UserDefaults.standard.set(Self.gamesPlayed + 1, forKey: Self.gamesPlayedKey)
    }
}
