//
//  TESolver.swift
//  SwiftUI2048
//
//  Tessera — the solver, and the reason the puzzles are fair.
//
//  It reasons the way a person does: take one line, work out everything that is
//  true of *every* valid arrangement of that line, write those cells down, and
//  go round again until nothing new appears. It never guesses and never
//  backtracks. That is the point — if this cannot finish a puzzle, no honest
//  player can either, and the puzzle does not ship.
//
//  Two jobs come out of that. The tests use it to prove every shipped picture is
//  reachable by deduction. The game uses it for hints, offering the cell that
//  became knowable *earliest* — the easiest step available, not a random reveal.
//
//  The line routine is a reachability walk over (cell, run) states rather than
//  an enumeration of arrangements: a 15-wide line with four runs has hundreds of
//  arrangements but only a few dozen states.
//

import Foundation

enum TESolver {

    /// What is known about one cell going in.
    enum Knowledge: UInt8 {
        case unknown, filled, empty
    }

    // MARK: - One line

    /// For each cell, whether it can be filled and whether it can be empty
    /// across every arrangement consistent with `runs` and what is already
    /// known. `nil` means the line is contradictory.
    ///
    /// A cell that can only be filled must be filled; one that can only be empty
    /// must be empty; one that can be neither means we have gone wrong.
    static func possibilities(cells: [Knowledge],
                              runs: [Int]) -> (filled: [Bool], empty: [Bool])? {

        let n = cells.count
        let runs = runs.filter { $0 > 0 }
        let canFill = cells.map { $0 != .empty }
        let canEmpty = cells.map { $0 != .filled }

        // feasible[i][j] — can the tail from cell i place runs from j onward?
        var memo = [Int: Bool]()
        func key(_ i: Int, _ j: Int) -> Int { i * (runs.count + 1) + j }

        func feasible(_ i: Int, _ j: Int) -> Bool {
            if let cached = memo[key(i, j)] { return cached }
            var result: Bool
            if j == runs.count {
                result = (i..<n).allSatisfy { canEmpty[$0] }
            } else if i >= n {
                result = false
            } else {
                result = false
                if canEmpty[i], feasible(i + 1, j) { result = true }
                if !result {
                    let length = runs[j]
                    if i + length <= n, (i..<(i + length)).allSatisfy({ canFill[$0] }) {
                        let after = i + length
                        if after == n {
                            result = feasible(after, j + 1)
                        } else if canEmpty[after] {
                            result = feasible(after + 1, j + 1)
                        }
                    }
                }
            }
            memo[key(i, j)] = result
            return result
        }

        guard feasible(0, 0) else { return nil }

        var possibleFilled = [Bool](repeating: false, count: n)
        var possibleEmpty = [Bool](repeating: false, count: n)
        var seen = Set<Int>()

        // Walk every reachable state once, marking what each transition implies.
        // Transitions out of a state do not depend on how we got there, so
        // visiting each state a single time still marks every possibility.
        func walk(_ i: Int, _ j: Int) {
            guard seen.insert(key(i, j)).inserted else { return }
            if j == runs.count {
                for t in i..<n { possibleEmpty[t] = true }
                return
            }
            if i < n, canEmpty[i], feasible(i + 1, j) {
                possibleEmpty[i] = true
                walk(i + 1, j)
            }
            let length = runs[j]
            guard i + length <= n, (i..<(i + length)).allSatisfy({ canFill[$0] }) else { return }
            let after = i + length
            if after == n {
                if feasible(after, j + 1) {
                    for t in i..<after { possibleFilled[t] = true }
                    walk(after, j + 1)
                }
            } else if canEmpty[after], feasible(after + 1, j + 1) {
                for t in i..<after { possibleFilled[t] = true }
                possibleEmpty[after] = true
                walk(after + 1, j + 1)
            }
        }
        walk(0, 0)

        return (possibleFilled, possibleEmpty)
    }

    // MARK: - A whole puzzle

    struct Solution {
        /// `grid[row][column]` — true where the picture is filled.
        var grid: [[Bool]]
        /// The propagation round each cell became knowable, for hint ordering.
        var round: [[Int]]
        /// How many rounds the whole picture took.
        var rounds: Int
    }

    /// Solves by propagation alone. Returns nil when the puzzle would need a
    /// guess, which is the signal that it must not ship.
    static func solve(rowClues: [[Int]],
                      colClues: [[Int]],
                      width: Int,
                      height: Int,
                      startingFrom known: [[Knowledge]]? = nil) -> Solution? {

        var cells = known ?? Array(repeating: Array(repeating: Knowledge.unknown, count: width),
                                   count: height)
        guard cells.count == height, cells.allSatisfy({ $0.count == width }) else { return nil }

        var round = Array(repeating: Array(repeating: 0, count: width), count: height)
        var currentRound = 0

        while true {
            currentRound += 1
            var changed = false

            for r in 0..<height {
                guard let (filled, empty) = possibilities(cells: cells[r], runs: rowClues[r])
                else { return nil }
                for c in 0..<width {
                    if filled[c] && !empty[c] {
                        if cells[r][c] != .filled { cells[r][c] = .filled; round[r][c] = currentRound; changed = true }
                    } else if empty[c] && !filled[c] {
                        if cells[r][c] != .empty { cells[r][c] = .empty; round[r][c] = currentRound; changed = true }
                    } else if !filled[c] && !empty[c] {
                        return nil
                    }
                }
            }

            for c in 0..<width {
                let column = (0..<height).map { cells[$0][c] }
                guard let (filled, empty) = possibilities(cells: column, runs: colClues[c])
                else { return nil }
                for r in 0..<height {
                    if filled[r] && !empty[r] {
                        if cells[r][c] != .filled { cells[r][c] = .filled; round[r][c] = currentRound; changed = true }
                    } else if empty[r] && !filled[r] {
                        if cells[r][c] != .empty { cells[r][c] = .empty; round[r][c] = currentRound; changed = true }
                    } else if !filled[r] && !empty[r] {
                        return nil
                    }
                }
            }

            if !changed { break }
            // A picture this size cannot honestly need anywhere near this many
            // passes; the bound is a backstop, not a rule.
            if currentRound > 200 { return nil }
        }

        guard cells.allSatisfy({ $0.allSatisfy { $0 != .unknown } }) else { return nil }
        return Solution(grid: cells.map { $0.map { $0 == .filled } },
                        round: round,
                        rounds: currentRound)
    }

    /// Whether a picture is reachable by deduction, and agrees with itself.
    static func isFair(_ puzzle: TEPuzzle) -> Bool {
        guard let solved = solve(rowClues: puzzle.rowClues,
                                 colClues: puzzle.colClues,
                                 width: puzzle.width,
                                 height: puzzle.height) else { return false }
        return solved.grid == puzzle.solution
    }

    // MARK: - Hints

    /// The easiest step the player has not taken: among the tiles they have not
    /// settled, the one a solver could have known soonest.
    ///
    /// Deliberately computed from the puzzle rather than from the player's
    /// board, so a hint still works when they have filled something in wrongly.
    static func nextHint(for puzzle: TEPuzzle, board: TEBoard) -> (row: Int, column: Int, filled: Bool)? {
        guard let solved = solve(rowClues: puzzle.rowClues,
                                 colClues: puzzle.colClues,
                                 width: puzzle.width,
                                 height: puzzle.height) else { return nil }

        var best: (row: Int, column: Int, filled: Bool, round: Int)?
        for r in 0..<puzzle.height {
            for c in 0..<puzzle.width {
                let truth = puzzle.isFilled(row: r, column: c)
                let stated = board[r, c]
                // Worth pointing at if unsettled, or settled wrongly.
                let settledCorrectly = truth ? stated == .filled : stated == .marked
                guard !settledCorrectly else { continue }
                let round = solved.round[r][c]
                if best == nil || round < best!.round {
                    best = (r, c, truth, round)
                }
            }
        }
        guard let best else { return nil }
        return (best.row, best.column, best.filled)
    }
}
