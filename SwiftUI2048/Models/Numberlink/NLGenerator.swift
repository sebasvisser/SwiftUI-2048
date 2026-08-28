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

    /// Per-size tuning, arrived at by measurement rather than taste.
    ///
    /// The knob is how eagerly a walk stops. Long walks make few, snaking
    /// colours; short ones make many. Two things move together as colours go up:
    /// far more boards turn out to have a single answer, and the uniqueness
    /// search gets faster by orders of magnitude, because a crowded board prunes
    /// almost immediately. At size 9 with long walks, checking sixty candidates
    /// took four minutes and produced nothing; with these numbers it is seconds.
    ///
    /// The colour range is the other half — it stops the tuning running away
    /// into boards that are all two-cell pairs, which would be well-posed and
    /// entirely pointless.
    struct Recipe {
        let size: Int
        let stopChance: Int
        let colours: ClosedRange<Int>
    }

    static func recipe(for difficulty: NLDifficulty) -> Recipe {
        switch difficulty {
        case .easy:   return Recipe(size: 5, stopChance: 40, colours: 4...6)
        case .medium: return Recipe(size: 7, stopChance: 35, colours: 7...10)
        case .hard:   return Recipe(size: 9, stopChance: 35, colours: 11...16)
        }
    }

    /// A well-posed puzzle for this difficulty and number, or nil if this seed
    /// will not give one. Deterministic: same number, same board, always.
    ///
    /// Used by `Tools/content/generate_numberlink.swift` to write the shipped
    /// JSON; the app reads that rather than running this on a phone.
    static func puzzle(difficulty: NLDifficulty, index: Int) -> NLPuzzle? {
        let recipe = recipe(for: difficulty)
        for attempt in 0..<600 {
            let random = TMSeededRandom(seed: UInt64(index &* 10_007 &+ attempt &+ 1))
            guard let carved = carve(size: recipe.size, random: random,
                                     stopChance: recipe.stopChance) else { continue }
            guard recipe.colours.contains(carved.count) else { continue }

            // A board that is mostly two-cell colours is busywork.
            let trivial = carved.filter { $0.count == 2 }.count
            guard trivial <= max(1, carved.count / 4) else { continue }

            guard let puzzle = NLPuzzle(id: "\(difficulty.rawValue)-\(index)",
                                        name: "No. \(index)",
                                        size: recipe.size,
                                        solutionPaths: carved) else { continue }
            guard NLSolver.isWellPosed(puzzle) else { continue }
            return puzzle
        }
        return nil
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
