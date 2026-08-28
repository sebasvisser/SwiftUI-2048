//
//  generate_numberlink.swift
//
//  Writes SwiftUI2048/Resources/numberlink_puzzles.json.
//
//  Numberlink is the one puzzle here whose content cannot be made on a phone.
//  Carving a board takes a tenth of a millisecond; proving it has exactly one
//  answer is a search, and most carvings fail it. Worse, the boards that are
//  cheap to verify are the crowded ones — forty flows on a 12x12 is barely a
//  puzzle — so a good board costs a great deal more than a valid one.
//
//  So generation runs here, at a desk, and the boards are shipped.
//
//  The method, in three steps:
//    1. Carve a dense board of short paths. Yield is high and proving
//       uniqueness is quick.
//    2. Splice flows together for as long as the board keeps its single
//       answer. Each splice removes a flow and lengthens a path.
//    3. Do that many times over from fresh carves and keep the fewest-flow
//       result, because any one board hits a dead end long before it is good.
//
//  Run from the repository root:
//
//    xcrun swiftc -O -parse-as-library -o /tmp/nlgen \
//      SwiftUI2048/Models/Numberlink/NLModels.swift \
//      SwiftUI2048/Models/Numberlink/NLSolver.swift \
//      SwiftUI2048/Models/Numberlink/NLGenerator.swift \
//      SwiftUI2048/Models/Tilemap/TMRandom.swift \
//      Tools/content/generate_numberlink.swift && /tmp/nlgen
//
//  Deterministic and parallel: each board is a pure function of its size and
//  number, so the workers never interact and a rerun reproduces the file.
//

import Foundation

@main
enum GenerateNumberlink {

    private static func setting(_ name: String, _ fallback: Int) -> Int {
        ProcessInfo.processInfo.environment[name].flatMap(Int.init) ?? fallback
    }

    /// Per-size plan: how many boards, and how many fresh carves to try for
    /// each. Restarts are the lever on quality and cost far more on a big board,
    /// so they are spent where they are still buying something. At 5x5 through
    /// 9x9 sixteen restarts already lands in the density a good Flow board has;
    /// 10x10 upward is still coming down, so those get many more and there are
    /// correspondingly fewer of them.
    struct Plan {
        let size: Int
        let boards: Int
        let restarts: Int
    }

    static let plans: [Plan] = [
        Plan(size: 5,  boards: 150, restarts: 8),
        Plan(size: 6,  boards: 150, restarts: 8),
        Plan(size: 7,  boards: 120, restarts: 8),
        Plan(size: 8,  boards: 120, restarts: 16),
        Plan(size: 9,  boards: 100, restarts: 24),
        Plan(size: 10, boards: 80,  restarts: 32),
        Plan(size: 11, boards: 60,  restarts: 48),
        Plan(size: 12, boards: 60,  restarts: 48),
    ]

    /// Wall-clock allowed for splicing one carve down.
    static var spliceBudget: TimeInterval { TimeInterval(setting("NL_BUDGET", 5)) }

    /// A hard stop, so the run always ends and always writes what it has. A
    /// long job that produces nothing because it overran its welcome is worse
    /// than a short one that produces most of the boards.
    static var deadline: Date {
        Date().addingTimeInterval(TimeInterval(setting("NL_MAX_MINUTES", 195) * 60))
    }

    /// Scales the whole plan down, for smoke tests: NL_SCALE=20 runs a twentieth.
    static var scale: Int { max(1, setting("NL_SCALE", 1)) }

    static func main() throws {
        let started = Date()
        let lock = NSLock()
        var byKey: [String: [String: Any]] = [:]
        var done = 0

        // Every board is independent, so the work is simply spread over the
        // cores. Results are keyed and sorted afterwards, so the file does not
        // depend on the order they happen to finish in.
        var jobs: [(size: Int, index: Int, restarts: Int)] = []
        for plan in plans {
            for index in 1...max(1, plan.boards / scale) {
                jobs.append((plan.size, index, max(1, plan.restarts / scale)))
            }
        }
        // Biggest boards first: they are far the slowest, and starting them last
        // would leave one core grinding a 12x12 while seven sit idle.
        jobs.sort { $0.size > $1.size }

        let total = jobs.count
        let stopBy = deadline
        FileHandle.standardError.write(
            "generating \(total) boards on \(ProcessInfo.processInfo.activeProcessorCount) cores, "
                .appending("stopping by \(stopBy)\n").data(using: .utf8)!)

        DispatchQueue.concurrentPerform(iterations: jobs.count) { job in
            let (size, index, restarts) = jobs[job]
            // Past the deadline every remaining job returns at once, so the run
            // winds down rather than being killed part-way through a write.
            guard Date() < stopBy else { return }

            let puzzle = NLGenerator.best(size: size, index: index,
                                          restarts: restarts,
                                          spliceBudget: spliceBudget)
            lock.lock()
            done += 1
            if done % 20 == 0 {
                let elapsed = Date().timeIntervalSince(started)
                let rate = Double(done) / elapsed
                let left = Double(total - done) / max(rate, 0.0001)
                // Checkpoint alongside the progress line, so being stopped
                // costs at most the last twenty boards.
                let saved = (try? write(byKey, started: started, note: "checkpoint")) ?? 0
                FileHandle.standardError.write(
                    String(format: "  %d/%d  %.0fm elapsed, ~%.0fm left  (%d saved)\n",
                           done, total, elapsed / 60, left / 60, saved).data(using: .utf8)!)
            }
            if let puzzle {
                byKey["\(size)-\(index)"] = [
                    "id": puzzle.id,
                    "name": puzzle.name,
                    "difficulty": NLDifficulty.forSize(size).rawValue,
                    "size": size,
                    "colours": puzzle.colours,
                    "paths": puzzle.solutionPaths.map { $0.map { [$0.x, $0.y] } },
                ]
            }
            lock.unlock()
        }

        try write(byKey, started: started, note: "finished")
    }

    /// Collects what has been made so far and writes the file.
    ///
    /// Called periodically as well as at the end: a run this long will not
    /// always be allowed to finish, and a job that loses three hours of work
    /// because it was stopped a minute early is a badly built job. Boards are
    /// keyed by size and number, so a checkpoint is simply the current state
    /// and re-running with the same settings reproduces it.
    @discardableResult
    static func write(_ byKey: [String: [String: Any]],
                      started: Date,
                      note: String) throws -> Int {
        var out: [[String: Any]] = []
        var summary: [String] = []

        for plan in plans {
            var made = 0
            var flows = 0
            for index in 1...max(1, plan.boards / scale) {
                guard var entry = byKey["\(plan.size)-\(index)"] else { continue }
                made += 1
                flows += (entry["colours"] as? Int) ?? 0
                // Renumber so the picker has no gaps.
                let difficulty = NLDifficulty.forSize(plan.size).rawValue
                entry["id"] = "\(difficulty)-\(plan.size)-\(made)"
                entry["name"] = "No. \(made)"
                out.append(entry)
            }
            summary.append(String(format: "size %2d: %3d boards, average %.1f flows",
                                  plan.size, made, made > 0 ? Double(flows) / Double(made) : 0))
        }

        let doc: [String: Any] = [
            "schema": 2,
            "note": "Generated by Tools/content/generate_numberlink.swift: carve dense, "
                  + "splice flows together while the board keeps its single answer, repeat "
                  + "from fresh carves and keep the fewest-flow result. Every board has "
                  + "exactly one solution. Each colour carries its run of cells in order, as [x, y].",
            "puzzles": out,
        ]
        let data = try JSONSerialization.data(withJSONObject: doc,
                                              options: [.prettyPrinted, .sortedKeys])
        let destination = ProcessInfo.processInfo.environment["NL_OUT"]
            ?? "SwiftUI2048/Resources/numberlink_puzzles.json"
        // Write beside the target and move into place, so a checkpoint can never
        // be caught half-written.
        let path = URL(fileURLWithPath: destination)
        let temporary = URL(fileURLWithPath: destination + ".partial")
        try data.write(to: temporary)
        _ = try? FileManager.default.removeItem(at: path)
        try FileManager.default.moveItem(at: temporary, to: path)

        if note == "finished" {
            summary.forEach { print($0) }
            print(String(format: "\nwrote %@ — %d boards in %.0f minutes",
                         path.path, out.count, Date().timeIntervalSince(started) / 60))
        }
        return out.count
    }
}
