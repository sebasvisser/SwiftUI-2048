//
//  NLGenerator.swift
//  SwiftUI2048
//
//  Numberlink — carving a board into paths.
//
//  The answer is drawn first. Walk a path through unused cells until it can go
//  no further, call it a colour, and start another somewhere else, until the
//  board is used up. Each path's two ends become that colour's terminals, the
//  paths are rubbed out, and the player is asked to find them again.
//
//  The walk is not a plain random one. At every step it prefers the neighbour
//  with the fewest free neighbours of its own — the same instinct that gets a
//  knight round a chessboard. Wandering at random strands single cells almost
//  every time, and a stranded cell is a colour with one end, which is not a
//  puzzle at all.
//
//  What comes out is a legal answer but not necessarily the *only* one, so every
//  candidate goes to `NLSolver` to be counted. Anything with a second answer is
//  thrown away. That rejection is the expensive part and the reason the whole
//  thing is worth doing.
//

import Foundation

enum NLGenerator {

    /// How dense a carve to start from. Short paths mean a crowded board, which
    /// is both far more likely to have one answer and far quicker to prove it —
    /// so that is where generation starts. The board is then improved by
    /// splicing flows together; see `reduce`.
    static let startingStopChance = 65

    /// The best board this size and number can produce, within a budget.
    ///
    /// A single dense board spliced down lands in a local dead end — grinding on
    /// it five times longer barely helps. Drawing a fresh board and splicing
    /// that helps a great deal, so the budget is spent on restarts and the
    /// fewest-flow result wins.
    static func best(size: Int,
                     index: Int,
                     restarts: Int,
                     spliceBudget: TimeInterval,
                     floor: Int = 3) -> NLPuzzle? {
        var winner: NLPuzzle?

        for attempt in 0..<restarts {
            let seed = UInt64(abs(index &* 1_000_003 &+ attempt &* 97 &+ 1))
            let random = TMSeededRandom(seed: seed)
            guard let carved = carve(size: size, random: random,
                                     stopChance: startingStopChance),
                  let dense = NLPuzzle(id: "gen", name: "gen", size: size,
                                       solutionPaths: carved),
                  NLSolver.isWellPosed(dense) else { continue }

            let improved = reduce(dense,
                                  random: TMSeededRandom(seed: seed &+ 7),
                                  budget: spliceBudget,
                                  floor: floor)
            if winner == nil || improved.colours < winner!.colours {
                winner = improved
            }
        }

        guard let winner else { return nil }
        let difficulty = NLDifficulty.forSize(size)
        return NLPuzzle(id: "\(difficulty.rawValue)-\(size)-\(index)",
                        name: "No. \(index)",
                        size: size,
                        solutionPaths: winner.solutionPaths)
    }

    // MARK: - Improving a board

    /// Joins flows together for as long as the board still has one answer.
    ///
    /// Carving alone cannot make a good big board. Long snaking paths are what
    /// gives a board few flows and real difficulty, but a randomly carved board
    /// of long paths almost never has a single answer, so yield collapses to
    /// nothing: at 10x10 with long paths, fifteen seconds of searching produced
    /// none at all.
    ///
    /// So start where yield is high — a dense board of short paths — and improve
    /// it. Two flows whose ends touch can be spliced into one, which covers the
    /// same squares with one fewer colour and one longer path. Keep the splice
    /// only if the board still has exactly one answer; otherwise put it back.
    /// Each accepted splice is a strict improvement, and the board can be walked
    /// down from forty flows to something worth playing.
    ///
    /// Uniqueness gets dearer to prove as flows disappear, so the whole thing is
    /// bounded by a wall-clock budget rather than a count.
    static func reduce(_ puzzle: NLPuzzle,
                       random: TMRandomSource,
                       budget: TimeInterval,
                       floor: Int) -> NLPuzzle {
        var best = puzzle
        let deadline = Date().addingTimeInterval(budget)

        while best.colours > floor, Date() < deadline {
            var improved = false
            for (i, j) in random.shuffled(pairs(of: best.colours)) {
                guard Date() < deadline else { break }
                guard let spliced = splice(best.solutionPaths, i, j) else { continue }
                guard let candidate = NLPuzzle(id: best.id, name: best.name,
                                               size: best.size,
                                               solutionPaths: spliced) else { continue }
                guard NLSolver.isWellPosed(candidate) else { continue }
                best = candidate
                improved = true
                break
            }
            if !improved { break }
        }
        return best
    }

    private static func pairs(of count: Int) -> [(Int, Int)] {
        var out: [(Int, Int)] = []
        for i in 0..<count {
            for j in (i + 1)..<count { out.append((i, j)) }
        }
        return out
    }

    /// Two paths joined end to end, if any of their four end pairings touch.
    private static func splice(_ paths: [[NLPoint]], _ i: Int, _ j: Int) -> [[NLPoint]]? {
        let a = paths[i], b = paths[j]
        var joined: [NLPoint]?

        if a[a.count - 1].isAdjacent(to: b[0]) {
            joined = a + b
        } else if a[a.count - 1].isAdjacent(to: b[b.count - 1]) {
            joined = a + b.reversed()
        } else if a[0].isAdjacent(to: b[0]) {
            joined = a.reversed() + b
        } else if a[0].isAdjacent(to: b[b.count - 1]) {
            joined = a.reversed() + b.reversed()
        }
        guard let joined else { return nil }

        // A spliced flow must not touch itself at the join in a way that makes
        // it double back — the run has to stay a simple path.
        guard Set(joined).count == joined.count else { return nil }

        var out = paths
        out[i] = joined
        out.remove(at: j)
        return out
    }

    /// Splicing alone stops at a dead end: a board where no two flows can be
    /// joined without a second answer appearing. A fresh carve escapes it but
    /// throws away all the progress, and on a big board that progress is most of
    /// the work.
    ///
    /// So instead, disturb the board and carry on. Cut one flow in two — which
    /// can only ever *add* information, so the board still has exactly one
    /// answer — and splice again from there. The joins are tried in a different
    /// order each time, so the second pass can take a route the first could not,
    /// and any arrangement that ends with fewer flows is kept.
    ///
    /// This is what gets a 12x12 down from the mid-twenties, where splicing
    /// alone leaves it, into a board with paths long enough to be worth drawing.
    static func polish(_ puzzle: NLPuzzle,
                       random: TMRandomSource,
                       budget: TimeInterval,
                       floor: Int) -> NLPuzzle {
        let deadline = Date().addingTimeInterval(budget)
        var best = reduce(puzzle, random: random,
                          budget: max(1, budget / 6), floor: floor)

        while Date() < deadline, best.colours > floor {
            guard let cut = split(best.solutionPaths, random: random),
                  let disturbed = NLPuzzle(id: best.id, name: best.name,
                                           size: best.size, solutionPaths: cut)
            else { break }

            let remaining = deadline.timeIntervalSinceNow
            guard remaining > 0.5 else { break }
            let candidate = reduce(disturbed, random: random,
                                   budget: min(remaining, max(1, budget / 6)),
                                   floor: floor)
            if candidate.colours < best.colours { best = candidate }
        }
        return best
    }

    /// Cuts one flow into two, leaving at least two cells on each side.
    private static func split(_ paths: [[NLPoint]], random: TMRandomSource) -> [[NLPoint]]? {
        let longEnough = paths.indices.filter { paths[$0].count >= 4 }
        guard !longEnough.isEmpty else { return nil }
        let index = longEnough[random.int(in: 0...(longEnough.count - 1))]
        let path = paths[index]
        let cut = random.int(in: 2...(path.count - 2))

        var out = paths
        out[index] = Array(path[0..<cut])
        out.append(Array(path[cut...]))
        return out
    }

    // MARK: - Carving

    /// Fills the grid with self-avoiding paths of two cells or more. Returns nil
    /// if a walk stranded a cell on its own.
    private static func carve(size: Int, random: TMRandomSource,
                              stopChance: Int = 16) -> [[NLPoint]]? {
        var owner = Array(repeating: -1, count: size * size)
        func index(_ p: NLPoint) -> Int { p.y * size + p.x }
        func inside(_ p: NLPoint) -> Bool { p.x >= 0 && p.y >= 0 && p.x < size && p.y < size }
        func freeNeighbours(_ p: NLPoint) -> [NLPoint] {
            p.neighbours.filter { inside($0) && owner[index($0)] == -1 }
        }

        var paths: [[NLPoint]] = []

        while let startIndex = owner.firstIndex(of: -1) {
            // Start where the board is most cramped, so the awkward corners are
            // consumed early rather than left behind as singletons.
            let free = (0..<owner.count)
                .filter { owner[$0] == -1 }
                .map { NLPoint(x: $0 % size, y: $0 / size) }
            let fewest = free.map { freeNeighbours($0).count }.min() ?? 0
            let candidates = free.filter { freeNeighbours($0).count == fewest }
            var head = candidates[random.int(in: 0...(candidates.count - 1))]
            _ = startIndex

            var path = [head]
            owner[index(head)] = paths.count

            while true {
                let options = freeNeighbours(head)
                guard !options.isEmpty else { break }
                // Prefer the most hemmed-in neighbour; among equals, pick at
                // random so boards still differ from one another.
                let tightest = options.map { freeNeighbours($0).count }.min() ?? 0
                let best = options.filter { freeNeighbours($0).count == tightest }
                let next = best[random.int(in: 0...(best.count - 1))]

                // Stop sometimes even when we could go on, or every board turns
                // into two enormous snakes.
                if path.count >= 3, random.chance(stopChance) { break }

                owner[index(next)] = paths.count
                path.append(next)
                head = next
            }

            // A colour with one cell has only one terminal, which is no colour.
            guard path.count >= 2 else { return nil }
            paths.append(path)
            if paths.count > size * size / 2 { return nil }
        }
        return paths
    }
}
