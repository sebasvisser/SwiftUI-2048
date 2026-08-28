//
//  polish_numberlink.swift
//
//  Improves boards already in Resources/numberlink_puzzles.json, in place.
//
//  Generation gets a board to the point where no two flows can be joined without
//  a second answer appearing. That is a dead end, not a floor: cutting one flow
//  in two and splicing again in a different order often gets past it. This tool
//  does that for as long as it is given, keeping only arrangements with fewer
//  flows than before — so it can be run again later and only ever improves the
//  file.
//
//  Every board it writes has been through the same uniqueness check as
//  generation, because a splice is only ever accepted after passing it.
//
//  Run from the repository root:
//
//    xcrun swiftc -O -parse-as-library -o /tmp/nlpolish \
//      SwiftUI2048/Models/Numberlink/NLModels.swift \
//      SwiftUI2048/Models/Numberlink/NLSolver.swift \
//      SwiftUI2048/Models/Numberlink/NLGenerator.swift \
//      SwiftUI2048/Models/Tilemap/TMRandom.swift \
//      Tools/content/polish_numberlink.swift && \
//    NL_FILE=<path> NL_SIZES=10,11,12 NL_SECONDS=90 /tmp/nlpolish
//

import Foundation

@main
enum PolishNumberlink {

    static func env(_ name: String) -> String? {
        ProcessInfo.processInfo.environment[name]
    }

    static func main() throws {
        let file = env("NL_FILE") ?? "SwiftUI2048/Resources/numberlink_puzzles.json"
        let sizes = Set((env("NL_SIZES") ?? "10,11,12").split(separator: ",").compactMap { Int($0) })
        let seconds = TimeInterval(Int(env("NL_SECONDS") ?? "90") ?? 90)
        let url = URL(fileURLWithPath: file)

        var document = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
            as! [String: Any]
        var boards = document["puzzles"] as! [[String: Any]]

        // Only the sizes asked for; everything else is copied through untouched.
        let targets = boards.indices.filter { sizes.contains(boards[$0]["size"] as! Int) }
        let started = Date()
        FileHandle.standardError.write(
            "polishing \(targets.count) boards at \(seconds)s each on "
                .appending("\(ProcessInfo.processInfo.activeProcessorCount) cores\n")
                .data(using: .utf8)!)

        let lock = NSLock()
        var improved = 0, done = 0, saved = 0

        DispatchQueue.concurrentPerform(iterations: targets.count) { slot in
            let index = targets[slot]
            lock.lock()
            let entry = boards[index]
            lock.unlock()

            let size = entry["size"] as! Int
            let raw = entry["paths"] as! [[[Int]]]
            let paths = raw.map { $0.map { NLPoint(x: $0[0], y: $0[1]) } }
            guard let puzzle = NLPuzzle(id: entry["id"] as! String,
                                        name: entry["name"] as! String,
                                        size: size, solutionPaths: paths) else { return }

            let better = NLGenerator.polish(puzzle,
                                            random: TMSeededRandom(seed: UInt64(index + 1)),
                                            budget: seconds, floor: 3)

            lock.lock()
            done += 1
            if better.colours < puzzle.colours {
                improved += 1
                boards[index]["colours"] = better.colours
                boards[index]["paths"] = better.solutionPaths.map { $0.map { [$0.x, $0.y] } }
            }
            // Checkpoint, so a stopped run keeps everything it has earned.
            if done % 10 == 0 {
                document["puzzles"] = boards
                if let data = try? JSONSerialization.data(withJSONObject: document,
                                                          options: [.prettyPrinted, .sortedKeys]) {
                    let temporary = url.appendingPathExtension("partial")
                    try? data.write(to: temporary)
                    _ = try? FileManager.default.removeItem(at: url)
                    try? FileManager.default.moveItem(at: temporary, to: url)
                    saved = done
                }
                let elapsed = Date().timeIntervalSince(started)
                let left = Double(targets.count - done) * elapsed / Double(done)
                FileHandle.standardError.write(
                    String(format: "  %d/%d  %d improved, %.0fm elapsed, ~%.0fm left (%d saved)\n",
                           done, targets.count, improved, elapsed / 60, left / 60, saved)
                        .data(using: .utf8)!)
            }
            lock.unlock()
        }

        document["puzzles"] = boards
        let data = try JSONSerialization.data(withJSONObject: document,
                                              options: [.prettyPrinted, .sortedKeys])
        try data.write(to: url)
        print(String(format: "polished %d of %d boards in %.0f minutes",
                     improved, targets.count, Date().timeIntervalSince(started) / 60))
    }
}
