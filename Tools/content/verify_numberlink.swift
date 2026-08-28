//
//  verify_numberlink.swift
//
//  Proves every board in Resources/numberlink_puzzles.json has exactly one
//  answer, loading the file exactly as the app does.
//
//  This is the real gate on Numberlink content, and it is deliberately not a
//  unit test. Proving uniqueness means exhausting the search; it costs seconds
//  on a small board, minutes on an awkward large one, and varies wildly between
//  two boards of the same size. A test suite cannot be held hostage to that, but
//  a file that ships can and should be.
//
//  It also catches what the tests structurally cannot: this is the pass that
//  found the shipped file failing to decode at all, because the model still
//  demanded a field the generator had stopped writing — which would have crashed
//  the app on launch.
//
//  Run from the repository root:
//
//    xcrun swiftc -O -parse-as-library -o /tmp/nlverify \
//      SwiftUI2048/Models/Numberlink/NLModels.swift \
//      SwiftUI2048/Models/Numberlink/NLSolver.swift \
//      SwiftUI2048/Models/Numberlink/NLGenerator.swift \
//      SwiftUI2048/Models/Tilemap/TMRandom.swift \
//      Tools/content/verify_numberlink.swift && /tmp/nlverify
//

import Foundation

@main
enum VerifyNumberlink {

    static func main() throws {
        let file = ProcessInfo.processInfo.environment["NL_FILE"]
            ?? "SwiftUI2048/Resources/numberlink_puzzles.json"
        let data = try Data(contentsOf: URL(fileURLWithPath: file))
        let document = try JSONDecoder().decode(NLPuzzleFile.self, from: data)

        let started = Date()
        let lock = NSLock()
        var failures: [String] = []
        var done = 0
        var bySize: [Int: (count: Int, seconds: Double)] = [:]

        FileHandle.standardError.write(
            "verifying \(document.puzzles.count) boards on "
                .appending("\(ProcessInfo.processInfo.activeProcessorCount) cores\n")
                .data(using: .utf8)!)

        DispatchQueue.concurrentPerform(iterations: document.puzzles.count) { index in
            let entry = document.puzzles[index]
            let paths = entry.paths.map { $0.map { NLPoint(x: $0[0], y: $0[1]) } }

            var problem: String?
            var seconds = 0.0
            if let puzzle = NLPuzzle(id: entry.id, name: entry.name,
                                     size: entry.size, solutionPaths: paths) {
                let clock = Date()
                if !NLSolver.isWellPosed(puzzle) { problem = "\(entry.id): more than one answer" }
                seconds = Date().timeIntervalSince(clock)
            } else {
                problem = "\(entry.id): not a well-formed board"
            }

            lock.lock()
            done += 1
            if let problem { failures.append(problem) }
            var slot = bySize[entry.size] ?? (0, 0)
            slot.count += 1
            slot.seconds += seconds
            bySize[entry.size] = slot
            if done % 50 == 0 {
                FileHandle.standardError.write(
                    String(format: "  %d/%d  %d bad  %.0fm elapsed\n",
                           done, document.puzzles.count, failures.count,
                           Date().timeIntervalSince(started) / 60).data(using: .utf8)!)
            }
            lock.unlock()
        }

        print("size  boards   avg seconds")
        for size in bySize.keys.sorted() {
            let slot = bySize[size]!
            print(String(format: "%4d %7d %13.2f", size, slot.count,
                         slot.seconds / Double(slot.count)))
        }
        if failures.isEmpty {
            print("\nALL \(document.puzzles.count) BOARDS VERIFIED — exactly one answer each")
        } else {
            print("\n\(failures.count) FAILURES:")
            failures.prefix(20).forEach { print("  \($0)") }
            exit(1)
        }
    }
}
