//
//  NLSolver.swift
//  SwiftUI2048
//
//  Numberlink — counting the answers.
//
//  Unlike the other puzzles here, this solver's job is not to reason like a
//  person. It searches, exhaustively, and its only question is: how many ways
//  are there? A puzzle with two answers is not a puzzle, and the generator
//  throws it away — which is the whole reason this file exists.
//
//  Numberlink is NP-complete in general, so a plain search would be hopeless.
//  Two cuts make it tractable at the sizes played here:
//
//  1. The head of the colour being drawn must still be able to reach its own
//     far terminal through unused cells. If it cannot, nothing below this point
//     can work.
//  2. Every unused cell must still be reachable by *something* — a head still
//     drawing, or a terminal not yet started. Full coverage is required, so a
//     cell nothing can get to is already a dead board.
//
//  The second cut is the powerful one, and it is only available because the
//  puzzle demands every cell be used.
//

import Foundation

enum NLSolver {

    /// How many distinct ways the board can be completed, counted up to `limit`.
    /// Two is enough to know a puzzle is spoiled.
    static func solutionCount(_ puzzle: NLPuzzle, limit: Int = 2) -> Int {
        var search = Search(puzzle: puzzle, limit: limit)
        search.run()
        return search.found
    }

    /// Whether the puzzle has exactly one answer, and it is the intended one.
    static func isWellPosed(_ puzzle: NLPuzzle) -> Bool {
        solutionCount(puzzle, limit: 2) == 1
    }

    // MARK: - The search

    /// Everything below works on flat cell indices with preallocated buffers.
    /// The first version used `NLPoint` and a fresh `Set` at every node, which
    /// read beautifully and made a 7x7 uniqueness check take just under half a
    /// second — far too slow to reject the ninety-odd candidates a single good
    /// puzzle costs.
    private struct Search {
        let puzzle: NLPuzzle
        let size: Int
        let cells: Int
        let limit: Int
        /// Neighbouring cell indices, worked out once.
        let neighbours: [[Int]]
        /// The two terminals of each colour, as indices.
        let startOf: [Int]
        let endOf: [Int]

        var owner: [Int]
        var freeCount: Int
        /// Flood-fill scratch, stamped with a generation rather than cleared.
        var mark: [Int]
        var stamp = 0
        var queue: [Int]

        var found = 0
        var steps = 0

        init(puzzle: NLPuzzle, limit: Int) {
            self.puzzle = puzzle
            self.size = puzzle.size
            self.cells = puzzle.size * puzzle.size
            self.limit = limit

            var table = [[Int]](repeating: [], count: cells)
            for y in 0..<size {
                for x in 0..<size {
                    var list: [Int] = []
                    if x > 0 { list.append(y * size + x - 1) }
                    if x < size - 1 { list.append(y * size + x + 1) }
                    if y > 0 { list.append((y - 1) * size + x) }
                    if y < size - 1 { list.append((y + 1) * size + x) }
                    table[y * size + x] = list
                }
            }
            neighbours = table

            startOf = puzzle.terminals.map { $0.a.y * puzzle.size + $0.a.x }
            endOf = puzzle.terminals.map { $0.b.y * puzzle.size + $0.b.x }

            owner = Array(repeating: -1, count: cells)
            for colour in puzzle.terminals.indices {
                owner[startOf[colour]] = colour
                owner[endOf[colour]] = colour
            }
            freeCount = owner.reduce(0) { $0 + ($1 == -1 ? 1 : 0) }
            mark = Array(repeating: 0, count: cells)
            queue = []
            queue.reserveCapacity(cells)
        }

        mutating func run() {
            guard !puzzle.terminals.isEmpty else { return }
            extend(colour: 0, head: startOf[0])
        }

        mutating func extend(colour: Int, head: Int) {
            guard found < limit else { return }
            steps += 1
            if steps > 20_000_000 { found = limit; return }   // treat as spoiled

            let target = endOf[colour]

            for next in neighbours[head] {
                if next == target {
                    if colour + 1 == puzzle.colours {
                        if freeCount == 0 { found += 1 }
                    } else if viable(from: colour + 1) {
                        extend(colour: colour + 1, head: startOf[colour + 1])
                    }
                    if found >= limit { return }
                    continue
                }
                guard owner[next] == -1 else { continue }

                owner[next] = colour
                freeCount -= 1
                if reachable(from: next, to: target) && nothingStranded(from: colour) {
                    extend(colour: colour, head: next)
                }
                owner[next] = -1
                freeCount += 1
                if found >= limit { return }
            }
        }

        mutating func viable(from colour: Int) -> Bool {
            reachable(from: startOf[colour], to: endOf[colour]) && nothingStranded(from: colour)
        }

        /// Cut 1 — can this head still get home through unused cells?
        mutating func reachable(from start: Int, to goal: Int) -> Bool {
            for neighbour in neighbours[start] where neighbour == goal { return true }
            stamp += 1
            queue.removeAll(keepingCapacity: true)
            mark[start] = stamp
            queue.append(start)
            while let cell = queue.popLast() {
                for next in neighbours[cell] {
                    if next == goal { return true }
                    guard owner[next] == -1, mark[next] != stamp else { continue }
                    mark[next] = stamp
                    queue.append(next)
                }
            }
            return false
        }

        /// Cut 2 — every unused cell must still be reachable by a colour still in
        /// play. Sound only because the puzzle insists every cell is used, and by
        /// far the most valuable of the two.
        mutating func nothingStranded(from colour: Int) -> Bool {
            stamp += 1
            queue.removeAll(keepingCapacity: true)
            var seen = 0

            func seed(_ cell: Int) {
                for next in neighbours[cell] where owner[next] == -1 && mark[next] != stamp {
                    mark[next] = stamp
                    seen += 1
                    queue.append(next)
                }
            }
            for later in colour..<puzzle.colours {
                seed(startOf[later])
                seed(endOf[later])
            }
            for cell in 0..<cells where owner[cell] == colour { seed(cell) }

            while let cell = queue.popLast() {
                for next in neighbours[cell] where owner[next] == -1 && mark[next] != stamp {
                    mark[next] = stamp
                    seen += 1
                    queue.append(next)
                }
            }
            return seen == freeCount
        }
    }
}
