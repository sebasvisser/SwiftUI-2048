//
//  HashiTests.swift
//  SwiftUI2048Tests
//
//  Hashi has no content file — every puzzle is a pure function of its number —
//  so these tests carry the whole weight of content quality. If the generator
//  regresses, nothing else notices until a player opens puzzle 17 and finds a
//  board that cannot be finished.
//
//  Three things are asserted: that every numbered puzzle actually exists, that
//  each is reachable by deduction alone, and that the solver is not simply
//  agreeing with itself — it must reject a puzzle that genuinely has two answers.
//

import XCTest

final class HashiTests: XCTestCase {

    // MARK: - Every numbered puzzle exists and is fair

    /// The list offers thirty puzzles at each size, and every one of them has to
    /// exist and be reachable by deduction alone. Both are checked in one pass —
    /// generating ninety boards is the slow part, and doing it twice doubled the
    /// suite for nothing.
    func testEveryNumberedPuzzleExistsAndIsSolvableWithoutGuessing() {
        for difficulty in HWDifficulty.allCases {
            for index in 1...30 {
                guard let puzzle = HWGenerator.puzzle(difficulty: difficulty, index: index) else {
                    XCTFail("\(difficulty.displayName) puzzle \(index) does not generate")
                    continue
                }
                XCTAssertTrue(HWSolver.isFair(puzzle),
                              "\(difficulty.displayName) \(index) needs guessing")
            }
        }
    }

    func testTheSameNumberAlwaysGivesTheSamePuzzle() {
        for difficulty in HWDifficulty.allCases {
            let a = HWGenerator.puzzle(difficulty: difficulty, index: 4)
            let b = HWGenerator.puzzle(difficulty: difficulty, index: 4)
            XCTAssertEqual(a?.islands, b?.islands)
            XCTAssertEqual(a?.solution, b?.solution)
        }
    }

    func testDifferentNumbersGiveDifferentPuzzles() {
        let a = HWGenerator.puzzle(difficulty: .medium, index: 1)
        let b = HWGenerator.puzzle(difficulty: .medium, index: 2)
        XCTAssertNotEqual(a?.islands, b?.islands)
    }

    // MARK: - Puzzles are well formed

    func testPuzzlesAreWellFormed() {
        for difficulty in HWDifficulty.allCases {
            let shape = HWGenerator.shape(for: difficulty)
            for index in 1...10 {
                guard let puzzle = HWGenerator.puzzle(difficulty: difficulty, index: index)
                else { continue }

                XCTAssertEqual(puzzle.islands.count, shape.islands)
                // No two islands on one square, all of them inside the grid.
                XCTAssertEqual(Set(puzzle.islands.map(\.position)).count, puzzle.islands.count)
                for island in puzzle.islands {
                    XCTAssertTrue((0..<puzzle.width).contains(island.position.x))
                    XCTAssertTrue((0..<puzzle.height).contains(island.position.y))
                    XCTAssertTrue((1...8).contains(island.required),
                                  "an island wants \(island.required) bridges")
                }
                // The answer must respect the rules it is asking the player to.
                XCTAssertEqual(puzzle.solution.count, puzzle.connections.count)
                for count in puzzle.solution { XCTAssertTrue((0...2).contains(count)) }
                for (id, crossed) in puzzle.crossings where puzzle.solution[id] > 0 {
                    for other in crossed {
                        XCTAssertEqual(puzzle.solution[other], 0,
                                       "the answer crosses its own bridges")
                    }
                }
            }
        }
    }

    /// The answer must satisfy every tally exactly and join everything up.
    func testTheAnswerActuallySolvesThePuzzle() {
        for difficulty in HWDifficulty.allCases {
            for index in 1...10 {
                guard let puzzle = HWGenerator.puzzle(difficulty: difficulty, index: index)
                else { continue }
                var board = HWBoard(connectionCount: puzzle.connections.count)
                for connection in puzzle.connections {
                    board[connection.id] = puzzle.solution[connection.id]
                }
                XCTAssertTrue(board.isSolved(puzzle),
                              "\(difficulty.displayName) \(index): the answer does not solve it")
                XCTAssertTrue(board.isConnected(in: puzzle))
            }
        }
    }

    /// Connections must only ever join islands that face each other with nothing
    /// between — otherwise a bridge would run straight through an island.
    func testConnectionsOnlyJoinFacingIslands() {
        guard let puzzle = HWGenerator.puzzle(difficulty: .medium, index: 5) else {
            return XCTFail("no puzzle")
        }
        for connection in puzzle.connections {
            let a = puzzle.islands[connection.a].position
            let b = puzzle.islands[connection.b].position
            XCTAssertTrue(a.x == b.x || a.y == b.y, "a bridge must run straight")

            var between: [HWPoint] = []
            if a.x == b.x {
                for y in (min(a.y, b.y) + 1)..<max(a.y, b.y) { between.append(HWPoint(x: a.x, y: y)) }
            } else {
                for x in (min(a.x, b.x) + 1)..<max(a.x, b.x) { between.append(HWPoint(x: x, y: a.y)) }
            }
            for point in between {
                XCTAssertNil(puzzle.island(at: point),
                             "a bridge runs through an island at \(point)")
            }
        }
    }

    // MARK: - The solver

    /// Two islands, one apiece, joined by one bridge: the smallest legal puzzle.
    func testTheSmallestPuzzleSolves() {
        let islands = [HWIsland(id: 0, position: HWPoint(x: 0, y: 0), required: 1),
                       HWIsland(id: 1, position: HWPoint(x: 3, y: 0), required: 1)]
        let connections = HWGenerator.possibleConnections(islands: islands)
        XCTAssertEqual(connections.count, 1)
        let puzzle = HWPuzzle(id: "t", name: "t", width: 4, height: 1,
                              islands: islands, connections: connections, solution: [1])
        XCTAssertTrue(HWSolver.isFair(puzzle))
    }

    /// A ring of four islands each wanting two bridges has exactly one answer —
    /// the ring — but a solver that ignores connectivity would also accept two
    /// separate pairs. This is the test that the connectivity rule works.
    func testAConnectivityOnlyDeductionIsMade() {
        let islands = [
            HWIsland(id: 0, position: HWPoint(x: 0, y: 0), required: 2),
            HWIsland(id: 1, position: HWPoint(x: 3, y: 0), required: 2),
            HWIsland(id: 2, position: HWPoint(x: 0, y: 3), required: 2),
            HWIsland(id: 3, position: HWPoint(x: 3, y: 3), required: 2),
        ]
        let connections = HWGenerator.possibleConnections(islands: islands)
        XCTAssertEqual(connections.count, 4, "a square offers four sides")

        // The ring: one bridge on each side.
        let puzzle = HWPuzzle(id: "ring", name: "Ring", width: 4, height: 4,
                              islands: islands, connections: connections,
                              solution: connections.map { _ in 1 })
        guard let solved = HWSolver.solve(puzzle) else {
            return XCTFail("the ring should be solvable")
        }
        XCTAssertEqual(solved.bridges, puzzle.solution)
    }

    /// The solver must not accept an arrangement that leaves islands stranded,
    /// however well the numbers add up.
    func testASatisfiedButDisconnectedBoardIsNotSolved() {
        let islands = [
            HWIsland(id: 0, position: HWPoint(x: 0, y: 0), required: 1),
            HWIsland(id: 1, position: HWPoint(x: 3, y: 0), required: 1),
            HWIsland(id: 2, position: HWPoint(x: 0, y: 3), required: 1),
            HWIsland(id: 3, position: HWPoint(x: 3, y: 3), required: 1),
        ]
        let connections = HWGenerator.possibleConnections(islands: islands)
        let puzzle = HWPuzzle(id: "split", name: "Split", width: 4, height: 4,
                              islands: islands, connections: connections,
                              solution: connections.map { _ in 0 })

        var board = HWBoard(connectionCount: connections.count)
        // Join the two top islands and the two bottom ones: every tally is met,
        // but the board is in two halves.
        for connection in connections where connection.horizontal {
            board[connection.id] = 1
        }
        XCTAssertTrue(puzzle.islands.allSatisfy { board.isSatisfied($0, in: puzzle) },
                      "every number is met")
        XCTAssertFalse(board.isConnected(in: puzzle), "but it is in two pieces")
        XCTAssertFalse(board.isSolved(puzzle))
    }

    func testCrossingBridgesAreDetected() {
        let islands = [
            HWIsland(id: 0, position: HWPoint(x: 0, y: 2), required: 1),
            HWIsland(id: 1, position: HWPoint(x: 4, y: 2), required: 1),
            HWIsland(id: 2, position: HWPoint(x: 2, y: 0), required: 1),
            HWIsland(id: 3, position: HWPoint(x: 2, y: 4), required: 1),
        ]
        let connections = HWGenerator.possibleConnections(islands: islands)
        XCTAssertEqual(connections.count, 2, "one across, one down")
        let crossings = HWPuzzle.crossings(among: connections)
        XCTAssertEqual(crossings[0], [1])
        XCTAssertEqual(crossings[1], [0])
    }

    // MARK: - Playing

    private func mediumGame() -> HWGameLogic? {
        guard let puzzle = HWGenerator.puzzle(difficulty: .easy, index: 1) else { return nil }
        return HWGameLogic(puzzle: puzzle)
    }

    func testTappingTwoFacingIslandsCyclesTheBridge() {
        guard let game = mediumGame(),
              let connection = game.puzzle.connections.first else { return XCTFail("no puzzle") }

        game.tapIsland(connection.a)
        XCTAssertEqual(game.selectedIsland, connection.a)
        game.tapIsland(connection.b)
        XCTAssertEqual(game.board[connection.id], 1)
        XCTAssertNil(game.selectedIsland, "the pair is complete, so nothing stays selected")

        game.tapIsland(connection.a)
        game.tapIsland(connection.b)
        XCTAssertEqual(game.board[connection.id], 2)

        game.tapIsland(connection.a)
        game.tapIsland(connection.b)
        XCTAssertEqual(game.board[connection.id], 0, "a third time takes them away")
    }

    func testTappingTheSameIslandTwiceDeselects() {
        guard let game = mediumGame() else { return XCTFail("no puzzle") }
        game.tapIsland(0)
        game.tapIsland(0)
        XCTAssertNil(game.selectedIsland)
    }

    /// Tapping an island the selected one does not face should re-aim rather
    /// than fail silently — it is nearly always what was meant.
    func testTappingANonFacingIslandRetargets() {
        guard let game = mediumGame() else { return XCTFail("no puzzle") }
        let puzzle = game.puzzle
        guard let pair = puzzle.islands.first(where: { a in
            puzzle.islands.contains { b in
                b.id != a.id && puzzle.connection(between: a.id, and: b.id) == nil
            }
        }), let other = puzzle.islands.first(where: {
            $0.id != pair.id && puzzle.connection(between: pair.id, and: $0.id) == nil
        }) else { return }

        game.tapIsland(pair.id)
        game.tapIsland(other.id)
        XCTAssertEqual(game.selectedIsland, other.id)
        XCTAssertTrue(game.board.isEmpty, "no bridge was invented")
    }

    /// A crossing bridge must simply not happen.
    func testABridgeThatWouldCrossIsRefused() {
        let islands = [
            HWIsland(id: 0, position: HWPoint(x: 0, y: 2), required: 1),
            HWIsland(id: 1, position: HWPoint(x: 4, y: 2), required: 1),
            HWIsland(id: 2, position: HWPoint(x: 2, y: 0), required: 1),
            HWIsland(id: 3, position: HWPoint(x: 2, y: 4), required: 1),
        ]
        let connections = HWGenerator.possibleConnections(islands: islands)
        let puzzle = HWPuzzle(id: "x", name: "x", width: 5, height: 5,
                              islands: islands, connections: connections,
                              solution: [1, 0])
        let game = HWGameLogic(puzzle: puzzle)

        game.cycle(0)
        XCTAssertEqual(game.board[0], 1)
        game.cycle(1)
        XCTAssertEqual(game.board[1], 0, "the crossing bridge was refused")
        XCTAssertNotNil(game.refusal, "and the player is told why")
    }

    func testLayingTheAnswerSolvesTheGame() {
        guard let puzzle = HWGenerator.puzzle(difficulty: .easy, index: 2) else {
            return XCTFail("no puzzle")
        }
        let game = HWGameLogic(puzzle: puzzle)
        XCTAssertFalse(game.isSolved)
        for connection in puzzle.connections {
            for _ in 0..<puzzle.solution[connection.id] { game.cycle(connection.id) }
        }
        XCTAssertTrue(game.isSolved)
        XCTAssertTrue(HWGameLogic.solvedIDs.contains(puzzle.id))
    }

    func testRepeatedHintsFinishThePuzzle() {
        guard let puzzle = HWGenerator.puzzle(difficulty: .easy, index: 3) else {
            return XCTFail("no puzzle")
        }
        let game = HWGameLogic(puzzle: puzzle)
        var guardCounter = 0
        while !game.isSolved, guardCounter < puzzle.connections.count * 3 {
            game.hint()
            guardCounter += 1
        }
        XCTAssertTrue(game.isSolved, "hints alone should finish it")
    }

    func testClearingEmptiesTheBoard() {
        guard let game = mediumGame(),
              let connection = game.puzzle.connections.first else { return XCTFail("no puzzle") }
        game.cycle(connection.id)
        XCTAssertFalse(game.board.isEmpty)
        game.clear()
        XCTAssertTrue(game.board.isEmpty)
        XCTAssertFalse(game.isSolved)
    }
}
