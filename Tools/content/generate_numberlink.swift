//
//  generate_numberlink.swift
//
//  Writes SwiftUI2048/Resources/numberlink_puzzles.json.
//
//  Numberlink is the one puzzle here whose content cannot be made on a phone.
//  Carving a board is trivial, but proving it has exactly one answer is a search,
//  and most carvings have several — so a single good board costs dozens of
//  rejected ones. That is fine to pay once at a desk and unthinkable to pay in a
//  tap. So the boards are generated here and shipped.
//
//  Run from the repository root:
//
//    xcrun swiftc -O -o /tmp/nlgen \
//      SwiftUI2048/Models/Numberlink/NLModels.swift \
//      SwiftUI2048/Models/Numberlink/NLSolver.swift \
//      SwiftUI2048/Models/Numberlink/NLGenerator.swift \
//      SwiftUI2048/Models/Tilemap/TMRandom.swift \
//      Tools/content/generate_numberlink.swift && /tmp/nlgen
//
//  Deterministic: the same numbers give the same boards every time, so a rerun
//  reproduces the shipped file exactly.
//

import Foundation

@main
enum GenerateNumberlink {
    static func main() throws {
        let perDifficulty = 24
        var out: [[String: Any]] = []

        for difficulty in NLDifficulty.allCases {
            let recipe = NLGenerator.recipe(for: difficulty)
            var made = 0
            var seed = 1
            let clock = Date()
            // Keep drawing until the set is full rather than accepting gaps: at
            // size 9 roughly a third of numbers yield nothing, and a picker with
            // holes in it looks broken. The seed that produced each board is kept
            // so a rerun reproduces the file exactly.
            while made < perDifficulty, seed < 400 {
                defer { seed += 1 }
                guard let puzzle = NLGenerator.puzzle(difficulty: difficulty, index: seed)
                else { continue }
                made += 1
                let paths = puzzle.solutionPaths.map { path in
                    path.map { [$0.x, $0.y] }
                }
                out.append([
                    "id": "\(difficulty.rawValue)-\(made)",
                    "name": "No. \(made)",
                    "difficulty": difficulty.rawValue,
                    "seed": seed,
                    "size": puzzle.size,
                    "colours": puzzle.colours,
                    "paths": paths,
                ])
            }
            let seconds = Date().timeIntervalSince(clock)
            print("\(difficulty.rawValue) (\(recipe.size)x\(recipe.size), \(recipe.colours) colours): "
                  + "\(made)/\(perDifficulty) from \(seed - 1) draws in \(String(format: "%.1f", seconds))s")
        }

        let doc: [String: Any] = [
            "schema": 1,
            "note": "Generated and uniqueness-checked by Tools/content/generate_numberlink.swift. "
                  + "Each board has exactly one solution. Rows spell the answer, one letter per colour.",
            "puzzles": out,
        ]
        let data = try JSONSerialization.data(withJSONObject: doc,
                                              options: [.prettyPrinted, .sortedKeys])
        let path = URL(fileURLWithPath: "SwiftUI2048/Resources/numberlink_puzzles.json")
        try data.write(to: path)
        print("\nwrote \(path.path) — \(out.count) puzzles")
    }
}
