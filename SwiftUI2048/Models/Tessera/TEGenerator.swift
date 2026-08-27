//
//  TEGenerator.swift
//  SwiftUI2048
//
//  Tessera — endless puzzles, and why they are not random noise.
//
//  A grid filled by coin flips almost never makes a fair nonogram: the clues
//  come out as long strings of ones and twos with too much slack, and the solver
//  stalls. So shapes are grown as blobs instead — a few seeds spreading into
//  their neighbours — which produces the long runs that make a line deducible.
//
//  Every candidate is then put through `TESolver` and thrown away unless it can
//  be solved by pure deduction. Generation is seeded, so "puzzle 41" is the same
//  puzzle on every device and a test can pin it exactly.
//

import Foundation

enum TEGenerator {

    /// How many candidates to draw before giving up on a size.
    private static let attempts = 40

    /// A fair puzzle of the given size, or nil if this seed refuses to yield one.
    static func puzzle(width: Int,
                       height: Int,
                       difficulty: TEDifficulty,
                       index: Int,
                       random: TMRandomSource) -> TEPuzzle? {

        for attempt in 0..<attempts {
            var grid = blobs(width: width, height: height, random: random)

            // A wholly empty row or column is legal but reads as a mistake, and
            // an entirely full grid is not a picture. Nudge both away.
            if grid.allSatisfy({ $0.allSatisfy { $0 } }) { continue }
            if grid.allSatisfy({ $0.allSatisfy { !$0 } }) { continue }

            // Later attempts thin the picture out; a grid that is too dense has
            // too few edges for the clues to bite on.
            if attempt > attempts / 2 {
                for r in 0..<height {
                    for c in 0..<width where grid[r][c] && random.chance(18) {
                        grid[r][c] = false
                    }
                }
            }

            let candidate = TEPuzzle(id: "endless-\(index)",
                                     name: "Fragment \(index)",
                                     difficulty: difficulty,
                                     solution: grid)
            if TESolver.isFair(candidate) { return candidate }
        }
        return nil
    }

    /// Seeds that spread into their neighbours, giving runs rather than static.
    private static func blobs(width: Int, height: Int, random: TMRandomSource) -> [[Bool]] {
        var grid = Array(repeating: Array(repeating: false, count: width), count: height)
        let seeds = max(2, (width * height) / 18)

        for _ in 0..<seeds {
            var row = random.int(in: 0...(height - 1))
            var column = random.int(in: 0...(width - 1))
            let length = random.int(in: 3...max(4, (width * height) / 10))
            for _ in 0..<length {
                grid[row][column] = true
                // Step to a neighbour, staying inside the picture.
                let dr = random.int(in: -1...1)
                let dc = random.int(in: -1...1)
                row = min(max(row + dr, 0), height - 1)
                column = min(max(column + dc, 0), width - 1)
            }
        }
        return grid
    }

    /// The size a difficulty plays at.
    static func size(for difficulty: TEDifficulty) -> Int {
        switch difficulty {
        case .easy:   return 5
        case .medium: return 10
        case .hard:   return 15
        }
    }
}
