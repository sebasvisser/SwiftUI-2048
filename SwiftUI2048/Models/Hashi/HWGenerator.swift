//
//  HWGenerator.swift
//  SwiftUI2048
//
//  Hashi — growing a puzzle backwards.
//
//  Building a solvable Hashi by scattering numbers and hoping is futile. So the
//  answer is built first: start with one island and repeatedly reach out from an
//  island already placed, in a straight line, to open ground — laying one or two
//  bridges as we go and refusing any reach that would cross a bridge already
//  laid. What comes out is, by construction, a legal and fully connected
//  arrangement of bridges.
//
//  Only then are the numbers taken: each island's tally is simply how many
//  bridge-ends it ended up with. The bridges are rubbed out, and the puzzle is
//  handed to `HWSolver`. If deduction alone cannot get back to the arrangement
//  we started from, the puzzle is thrown away — which is what makes "no
//  guessing" a property of the game rather than a hope.
//
//  Every puzzle is a pure function of its seed, so "Puzzle 7" is the same puzzle
//  on every device and needs no content file at all.
//

import Foundation

enum HWGenerator {

    struct Shape {
        let width: Int
        let height: Int
        let islands: Int
    }

    static func shape(for difficulty: HWDifficulty) -> Shape {
        switch difficulty {
        case .easy:   return Shape(width: 7, height: 7, islands: 8)
        case .medium: return Shape(width: 9, height: 9, islands: 14)
        case .hard:   return Shape(width: 11, height: 11, islands: 20)
        }
    }

    /// A fair puzzle for this difficulty and index, or nil if this seed will not
    /// yield one. Deterministic: same index, same puzzle, always.
    static func puzzle(difficulty: HWDifficulty, index: Int) -> HWPuzzle? {
        let shape = shape(for: difficulty)
        // A draw costs a fraction of a millisecond and most are rejected — a
        // grown arrangement is often one deduction alone cannot recover. So try
        // a lot of them rather than lowering the bar: the bar is the game.
        for attempt in 0..<600 {
            let random = TMSeededRandom(seed: UInt64(index &* 1_000 &+ attempt &+ 1))
            guard let built = grow(shape: shape, random: random) else { continue }
            let puzzle = assemble(built, difficulty: difficulty, index: index,
                                  width: shape.width, height: shape.height)
            guard let puzzle, HWSolver.isFair(puzzle) else { continue }
            return puzzle
        }
        return nil
    }

    // MARK: - Growing the answer

    private struct Built {
        var positions: [HWPoint]
        /// (island index, island index, bridge count)
        var links: [(a: Int, b: Int, count: Int)]
    }

    private static func grow(shape: Shape, random: TMRandomSource) -> Built? {
        var positions: [HWPoint] = [HWPoint(x: random.int(in: 1...(shape.width - 2)),
                                            y: random.int(in: 1...(shape.height - 2)))]
        var links: [(a: Int, b: Int, count: Int)] = []
        // Cells a bridge already runs through. A new bridge may use none of them,
        // which is exactly the no-crossing rule.
        var bridgeCells = Set<HWPoint>()

        // Enumerating every legal reach and picking among them beats drawing at
        // random and hoping: once the grid fills up, a random draw is far more
        // often illegal than not, and growth stalls long before the island count
        // is met.
        while positions.count < shape.islands {
            var options: [(from: Int, target: HWPoint, between: [HWPoint])] = []

            for (fromIndex, origin) in positions.enumerated() {
                for direction in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                    for span in 2...4 {
                        let target = HWPoint(x: origin.x + direction.0 * span,
                                             y: origin.y + direction.1 * span)
                        guard target.x >= 0, target.y >= 0,
                              target.x < shape.width, target.y < shape.height,
                              !positions.contains(target) else { continue }

                        var between: [HWPoint] = []
                        for step in 1..<span {
                            between.append(HWPoint(x: origin.x + direction.0 * step,
                                                   y: origin.y + direction.1 * step))
                        }
                        guard between.allSatisfy({ !positions.contains($0) && !bridgeCells.contains($0) })
                        else { continue }
                        // Nothing directly beyond the new island in line with it,
                        // or two islands end up facing with an ambiguous span.
                        guard !positions.contains(HWPoint(x: target.x + direction.0,
                                                          y: target.y + direction.1)) else { continue }
                        options.append((fromIndex, target, between))
                    }
                }
            }
            guard !options.isEmpty else { return nil }

            let choice = options[random.int(in: 0...(options.count - 1))]
            let count = random.chance(38) ? 2 : 1
            positions.append(choice.target)
            links.append((choice.from, positions.count - 1, count))
            bridgeCells.formUnion(choice.between)
        }

        // Extra bridges between islands that already face each other, so a
        // puzzle is not always a bare tree — a tree gives the solver very little
        // to work with.
        var extraOptions: [(a: Int, b: Int, between: [HWPoint])] = []
        for a in positions.indices {
            for b in positions.indices where b > a {
                guard !links.contains(where: { ($0.a == a && $0.b == b) || ($0.a == b && $0.b == a) })
                else { continue }
                let pa = positions[a], pb = positions[b]
                guard pa.x == pb.x || pa.y == pb.y else { continue }
                var between: [HWPoint] = []
                if pa.x == pb.x {
                    for y in (min(pa.y, pb.y) + 1)..<max(pa.y, pb.y) { between.append(HWPoint(x: pa.x, y: y)) }
                } else {
                    for x in (min(pa.x, pb.x) + 1)..<max(pa.x, pb.x) { between.append(HWPoint(x: x, y: pa.y)) }
                }
                guard !between.isEmpty,
                      between.allSatisfy({ !positions.contains($0) && !bridgeCells.contains($0) })
                else { continue }
                extraOptions.append((a, b, between))
            }
        }
        for option in random.shuffled(extraOptions).prefix(shape.islands / 3) {
            guard option.between.allSatisfy({ !bridgeCells.contains($0) }) else { continue }
            links.append((option.a, option.b, random.chance(30) ? 2 : 1))
            bridgeCells.formUnion(option.between)
        }

        return Built(positions: positions, links: links)
    }

    // MARK: - Turning the answer into a puzzle

    /// Builds the puzzle the player sees: every connection the geometry allows,
    /// the tallies the grown arrangement produced, and the arrangement itself
    /// kept aside as the answer.
    private static func assemble(_ built: Built,
                                 difficulty: HWDifficulty,
                                 index: Int,
                                 width: Int,
                                 height: Int) -> HWPuzzle? {

        let islandCount = built.positions.count
        var degree = Array(repeating: 0, count: islandCount)
        for link in built.links {
            degree[link.a] += link.count
            degree[link.b] += link.count
        }
        // An island nothing reaches is not part of the puzzle.
        guard degree.allSatisfy({ $0 > 0 && $0 <= 8 }) else { return nil }

        let islands = built.positions.enumerated().map { index, position in
            HWIsland(id: index, position: position, required: degree[index])
        }

        // Every pair of islands that face each other with nothing between is a
        // connection the player may use — including ones the answer leaves empty.
        let connections = possibleConnections(islands: islands)
        guard !connections.isEmpty else { return nil }

        var solution = Array(repeating: 0, count: connections.count)
        for link in built.links {
            guard let connection = connections.first(where: {
                ($0.a == link.a && $0.b == link.b) || ($0.a == link.b && $0.b == link.a)
            }) else { return nil }   // the answer used a span the geometry forbids
            solution[connection.id] = link.count
        }

        return HWPuzzle(id: "\(difficulty.rawValue)-\(index)",
                        name: "No. \(index)",
                        width: width, height: height,
                        islands: islands,
                        connections: connections,
                        solution: solution)
    }

    /// Islands facing each other down a row or column with no island between.
    static func possibleConnections(islands: [HWIsland]) -> [HWConnection] {
        var out: [HWConnection] = []
        var nextID = 0

        for island in islands {
            // Look right, then down; each pair is found exactly once this way.
            for horizontal in [true, false] {
                let candidates = islands.filter { other in
                    guard other.id != island.id else { return false }
                    return horizontal
                        ? other.position.y == island.position.y && other.position.x > island.position.x
                        : other.position.x == island.position.x && other.position.y > island.position.y
                }
                let nearest = candidates.min {
                    horizontal ? $0.position.x < $1.position.x : $0.position.y < $1.position.y
                }
                guard let nearest else { continue }
                out.append(HWConnection(id: nextID, a: island.id, b: nearest.id,
                                        horizontal: horizontal,
                                        from: island.position, to: nearest.position))
                nextID += 1
            }
        }
        return out
    }
}
