//
//  TMRandom.swift
//  SwiftUI2048
//
//  Randomness for the tilemap games, supplied rather than reached for.
//
//  Salt and Rust has no randomness at all, which is what makes it exhaustively
//  testable. Thalassa and Sunstone need it — damage variance, capture rolls,
//  encounter selection — so the next best thing is randomness that a test can
//  pin down. Every consumer takes a `TMRandomSource`; nothing in game logic
//  calls `Int.random` or `shuffled()` directly.
//

import Foundation

protocol TMRandomSource: AnyObject {
    /// Inclusive on both ends.
    func int(in range: ClosedRange<Int>) -> Int
}

extension TMRandomSource {

    /// A percentage roll: true `chance` times in a hundred.
    func chance(_ percent: Int) -> Bool {
        percent > 0 && int(in: 1...100) <= percent
    }

    func element<T>(from collection: [T]) -> T? {
        collection.isEmpty ? nil : collection[int(in: 0...(collection.count - 1))]
    }

    /// Fisher-Yates, so a shuffle is reproducible under a seeded source.
    func shuffled<T>(_ collection: [T]) -> [T] {
        var items = collection
        guard items.count > 1 else { return items }
        for index in stride(from: items.count - 1, to: 0, by: -1) {
            items.swapAt(index, int(in: 0...index))
        }
        return items
    }
}

// MARK: - Play

final class TMSystemRandom: TMRandomSource {
    func int(in range: ClosedRange<Int>) -> Int {
        Int.random(in: range)
    }
}

// MARK: - Tests

/// SplitMix64. Chosen because it is short enough to read, has no warm-up, and
/// gives the same stream on every platform and Swift version — a test that
/// asserts an exact damage number is only meaningful if the sequence cannot
/// drift underneath it.
final class TMSeededRandom: TMRandomSource {

    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed
    }

    private func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    func int(in range: ClosedRange<Int>) -> Int {
        let span = UInt64(range.upperBound - range.lowerBound) &+ 1
        guard span > 1 else { return range.lowerBound }
        // Rejection sampling. Plain modulo biases the low end of the range, which
        // would quietly skew every damage roll in the game toward its minimum.
        let limit = UInt64.max - (UInt64.max % span)
        var draw = next()
        while draw >= limit {
            draw = next()
        }
        return range.lowerBound + Int(draw % span)
    }
}
