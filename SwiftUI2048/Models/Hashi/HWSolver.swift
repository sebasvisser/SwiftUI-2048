//
//  HWSolver.swift
//  SwiftUI2048
//
//  Hashi — the solver, and the guarantee it buys.
//
//  It reasons the way a person does. Every possible bridge has a range of counts
//  it could still take, 0 to 2. An island with a tally of 6 and three possible
//  bridges must use all three at two apiece; an island already carrying its
//  whole tally forces its remaining bridges to nothing; a bridge that has been
//  laid kills anything that would cross it. Narrow the ranges, go round again.
//
//  Two rules do the work, and a third catches what they miss:
//
//  1. Tally. A bridge cannot be so low that the island can no longer reach its
//     number, nor so high that it must overshoot.
//  2. Crossing. A laid bridge forces every bridge across it to zero.
//  3. No early closing. A bridge that would seal off a group of islands whose
//     tallies are all satisfied — while other islands remain outside — cannot be
//     laid, because the finished puzzle has to be one connected whole.
//
//  It never guesses and never backtracks, so a puzzle it cannot finish is a
//  puzzle no honest player can finish, and the generator throws it away.
//

import Foundation

enum HWSolver {

    struct Range {
        var low: Int
        var high: Int
        var settled: Bool { low == high }
    }

    struct Solution {
        var bridges: [Int]
        var rounds: Int
    }

    /// Solves without guessing, from an optionally part-built board. Returns nil
    /// when deduction cannot finish, or when the puzzle is contradictory.
    static func solve(_ puzzle: HWPuzzle,
                      startingFrom board: HWBoard? = nil) -> Solution? {

        var ranges = puzzle.connections.map { _ in Range(low: 0, high: 2) }
        if let board {
            for connection in puzzle.connections where board[connection.id] > 0 {
                ranges[connection.id].low = board[connection.id]
            }
        }

        var rounds = 0
        while true {
            rounds += 1
            if rounds > 200 { return nil }
            guard propagate(puzzle, &ranges) else { return nil }
            if ranges.allSatisfy(\.settled) { break }
            guard eliminate(puzzle, &ranges) else { return nil }
        }

        let bridges = ranges.map(\.low)
        var settled = HWBoard(connectionCount: puzzle.connections.count)
        for connection in puzzle.connections { settled[connection.id] = bridges[connection.id] }
        guard settled.isSolved(puzzle) else { return nil }

        return Solution(bridges: bridges, rounds: rounds)
    }

    /// The three rules, run to a standstill. False means contradictory.
    private static func propagate(_ puzzle: HWPuzzle, _ ranges: inout [Range]) -> Bool {
        var rounds = 0
        while true {
            rounds += 1
            if rounds > 400 { return false }
            var changed = false

            // 1 — tally
            for island in puzzle.islands {
                let ids = puzzle.connectionsByIsland[island.id] ?? []
                let totalLow = ids.reduce(0) { $0 + ranges[$1].low }
                let totalHigh = ids.reduce(0) { $0 + ranges[$1].high }
                if totalLow > island.required || totalHigh < island.required { return false }

                for id in ids {
                    let low = max(ranges[id].low, island.required - (totalHigh - ranges[id].high))
                    let high = min(ranges[id].high, island.required - (totalLow - ranges[id].low))
                    if low > high { return false }
                    if low != ranges[id].low || high != ranges[id].high {
                        ranges[id].low = low
                        ranges[id].high = high
                        changed = true
                    }
                }
            }

            // 2 — crossing
            for connection in puzzle.connections where ranges[connection.id].low > 0 {
                for crossed in puzzle.crossings[connection.id] ?? [] {
                    if ranges[crossed].low > 0 { return false }
                    if ranges[crossed].high != 0 {
                        ranges[crossed].high = 0
                        changed = true
                    }
                }
            }

            // 3 — connectivity
            guard let progressed = applyConnectivity(puzzle, &ranges) else { return false }
            if progressed { changed = true }

            if !changed { return true }
        }
    }

    /// When the three rules stall, prove a value impossible rather than guess at
    /// one: fix a single bridge at a count, run the rules, and if that ends in a
    /// contradiction the count is ruled out for good.
    ///
    /// This is still deduction — every step is a proof, and nothing is ever
    /// tried and taken back. It is also what a person does at exactly this
    /// point: "if I put two here, those four close off on their own, so I
    /// cannot." Without it a plain ring of four islands is unsolvable.
    ///
    /// Counts are held as a low-to-high span, so only a value at one end can be
    /// ruled out; a hole in the middle has nowhere to be recorded.
    private static func eliminate(_ puzzle: HWPuzzle, _ ranges: inout [Range]) -> Bool {
        for id in puzzle.connections.indices where !ranges[id].settled {
            for value in [ranges[id].low, ranges[id].high] {
                var trial = ranges
                trial[id].low = value
                trial[id].high = value
                guard !propagate(puzzle, &trial) else { continue }
                if value == ranges[id].low { ranges[id].low += 1 } else { ranges[id].high -= 1 }
                return ranges[id].low <= ranges[id].high
            }
        }
        return false
    }

    /// Rule 3, in two parts, both about the puzzle having to end up as one
    /// connected whole.
    ///
    /// Work out the groups the bridges laid so far have already formed. Then:
    ///
    /// - a group whose every island is satisfied, with islands still outside it,
    ///   is a dead end — the puzzle can never be joined up from there;
    /// - a group that still needs bridges but has exactly one way out must use
    ///   that way out.
    ///
    /// The second is the forcing rule, and it is what lets bigger boards be
    /// finished without ever guessing.
    private static func applyConnectivity(_ puzzle: HWPuzzle,
                                          _ ranges: inout [Range]) -> Bool? {
        let groups = components(puzzle, ranges)
        guard groups.count > 1 else { return false }

        // Any forcing below changes the groups, so the first change returns
        // immediately and the next round recomputes them. Judging a later group
        // against a stale picture is how this rule invents contradictions.
        for group in groups {
            let remaining = group.reduce(0) { total, island in
                let carried = (puzzle.connectionsByIsland[island] ?? [])
                    .reduce(0) { $0 + ranges[$1].low }
                return total + (puzzle.islands[island].required - carried)
            }

            // Every possible bridge out of this group.
            let exits = group.flatMap { island in
                (puzzle.connectionsByIsland[island] ?? []).filter { id in
                    guard ranges[id].high > ranges[id].low else { return false }
                    guard let connection = puzzle.connections.first(where: { $0.id == id })
                    else { return false }
                    return !group.contains(connection.other(than: island))
                }
            }

            if remaining == 0 {
                // Satisfied and sealed, with islands left outside.
                return nil
            }
            if exits.isEmpty {
                // Still hungry but walled in.
                return nil
            }
            if exits.count == 1, ranges[exits[0]].low == 0 {
                ranges[exits[0]].low = 1
                return true
            }
        }
        return false
    }

    /// Groups of islands already joined by bridges that are certain.
    private static func components(_ puzzle: HWPuzzle, _ ranges: [Range]) -> [Set<Int>] {
        var unvisited = Set(puzzle.islands.map(\.id))
        var out: [Set<Int>] = []
        while let seed = unvisited.first {
            var group: Set<Int> = [seed]
            var frontier = [seed]
            while let island = frontier.popLast() {
                for id in puzzle.connectionsByIsland[island] ?? [] where ranges[id].low > 0 {
                    guard let connection = puzzle.connections.first(where: { $0.id == id })
                    else { continue }
                    let neighbour = connection.other(than: island)
                    if group.insert(neighbour).inserted { frontier.append(neighbour) }
                }
            }
            unvisited.subtract(group)
            out.append(group)
        }
        return out
    }

    /// Whether a puzzle is reachable by deduction and matches what it was built
    /// from. The gate every generated puzzle has to pass.
    static func isFair(_ puzzle: HWPuzzle) -> Bool {
        guard let solved = solve(puzzle) else { return false }
        return solved.bridges == puzzle.solution
    }

    // MARK: - Hints

    /// A bridge the player has not laid that the puzzle requires. Taken from the
    /// known solution rather than from the player's board, so it is still right
    /// when they have gone wrong somewhere.
    static func nextHint(for puzzle: HWPuzzle, board: HWBoard) -> (connection: Int, count: Int)? {
        // Prefer a connection where the player has too few bridges; a wrong extra
        // one elsewhere should not stop a hint being useful.
        for connection in puzzle.connections
        where board[connection.id] < puzzle.solution[connection.id] {
            return (connection.id, puzzle.solution[connection.id])
        }
        for connection in puzzle.connections
        where board[connection.id] > puzzle.solution[connection.id] {
            return (connection.id, puzzle.solution[connection.id])
        }
        return nil
    }
}
