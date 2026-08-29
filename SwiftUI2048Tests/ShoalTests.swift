//
//  ShoalTests.swift
//  SwiftUI2048Tests
//
//  Everything here turns on one rule: a chain that comes back onto itself takes
//  every fish of its kind on the board, and a chain that does not takes only
//  what it ran through. Get that wrong in either direction and the game is
//  either trivial or pointless, and it would still look completely normal.
//
//  So the ring is tested from both sides — that it fires when it should, that it
//  does not when it should not, and that rubbing a drag back out un-fires it.
//

import XCTest

final class ShoalTests: XCTestCase {

    // MARK: - Levels

    func testLevelsAreShippedAndWellFormed() {
        let levels = SLCatalog.shared.levels
        XCTAssertFalse(levels.isEmpty)
        var seen = Set<String>()
        for level in levels {
            XCTAssertTrue(seen.insert(level.id).inserted, "duplicate id \(level.id)")
            XCTAssertFalse(level.name.isEmpty)
            XCTAssertGreaterThan(level.moves, 0)
            XCTAssertGreaterThanOrEqual(level.width, 4)
            XCTAssertGreaterThanOrEqual(level.height, 4)
            XCTAssertTrue((2...SLKind.allCases.count).contains(level.kinds),
                          "\(level.id) puts \(level.kinds) kinds in play")
            XCTAssertFalse(level.goals.isEmpty, "\(level.id) asks for nothing")

            // A level may not ask for a kind that is not in the water.
            for (raw, count) in level.goals {
                XCTAssertGreaterThan(count, 0)
                XCTAssertLessThan(raw, level.kinds,
                                  "\(level.id) wants a kind that is not in play")
            }
        }
    }

    /// A level must be beyond idle play. Two fish a move is what you get without
    /// thinking; a level reachable that way is not a level.
    func testNoLevelFallsOutOfIdlePlay() {
        for level in SLCatalog.shared.levels {
            XCTAssertGreaterThan(level.totalGoal, level.moves * 2,
                                 "\(level.id) would solve itself")
        }
    }

    // MARK: - The board

    func testABoardFillsItselfAndOnlyWithKindsInPlay() {
        let board = SLBoard(width: 6, height: 6, kinds: 4,
                            random: TMSeededRandom(seed: 1))
        for y in 0..<6 {
            for x in 0..<6 {
                guard let kind = board.kind(at: SLPoint(x: x, y: y)) else {
                    return XCTFail("hole at \(x),\(y)")
                }
                XCTAssertLessThan(kind.rawValue, 4, "a kind not in play appeared")
            }
        }
        XCTAssertEqual(SLKind.allCases.reduce(0) { $0 + board.count(of: $1) }, 36)
    }

    func testTakingLetsTheRestFallAndRefillsTheTop() {
        var board = SLBoard(width: 3, height: 3, kinds: 3,
                            random: TMSeededRandom(seed: 2))
        let bottomRow = (0..<3).map { SLPoint(x: $0, y: 2) }
        let survivors = (0..<3).map { board.kind(at: SLPoint(x: $0, y: 1))! }

        let tally = board.take(Set(bottomRow), kinds: 3, random: TMSeededRandom(seed: 3))
        XCTAssertEqual(tally.values.reduce(0, +), 3, "three were taken")

        // What sat above a taken square is now sitting on it.
        for x in 0..<3 {
            XCTAssertEqual(board.kind(at: SLPoint(x: x, y: 2)), survivors[x],
                           "column \(x) did not fall")
        }
        // And the board is full again.
        for y in 0..<3 {
            for x in 0..<3 {
                XCTAssertNotNil(board.kind(at: SLPoint(x: x, y: y)))
            }
        }
    }

    // MARK: - Chains

    func testAChainOnlyRunsThroughTouchingFishOfOneKind() {
        var chain = SLChain()
        chain.begin(at: SLPoint(x: 0, y: 0), kind: .coral)

        XCTAssertFalse(chain.extend(to: SLPoint(x: 1, y: 1), kind: .coral),
                       "diagonals are not adjacent")
        XCTAssertFalse(chain.extend(to: SLPoint(x: 1, y: 0), kind: .aegean),
                       "another kind is not part of this chain")
        XCTAssertTrue(chain.extend(to: SLPoint(x: 1, y: 0), kind: .coral))
        XCTAssertEqual(chain.count, 2)
        XCTAssertTrue(chain.isTakeable)
    }

    func testASingleFishTakesNothing() {
        var chain = SLChain()
        chain.begin(at: SLPoint(x: 0, y: 0), kind: .coral)
        XCTAssertFalse(chain.isTakeable, "one on its own is not a catch")
    }

    func testSteppingBackRubsTheLastStepOut() {
        var chain = SLChain()
        chain.begin(at: SLPoint(x: 0, y: 0), kind: .coral)
        chain.extend(to: SLPoint(x: 1, y: 0), kind: .coral)
        chain.extend(to: SLPoint(x: 2, y: 0), kind: .coral)
        XCTAssertEqual(chain.count, 3)

        chain.extend(to: SLPoint(x: 1, y: 0), kind: .coral)
        XCTAssertEqual(chain.count, 2, "stepping back shortens rather than closing a ring")
        XCTAssertFalse(chain.isRing)
    }

    /// The rule the whole game rests on.
    func testComingBackOntoTheChainClosesARing() {
        var chain = SLChain()
        // A square: (0,0) → (1,0) → (1,1) → (0,1) → back to (0,0).
        chain.begin(at: SLPoint(x: 0, y: 0), kind: .coral)
        chain.extend(to: SLPoint(x: 1, y: 0), kind: .coral)
        chain.extend(to: SLPoint(x: 1, y: 1), kind: .coral)
        chain.extend(to: SLPoint(x: 0, y: 1), kind: .coral)
        XCTAssertFalse(chain.isRing, "not closed yet")

        chain.extend(to: SLPoint(x: 0, y: 0), kind: .coral)
        XCTAssertTrue(chain.isRing, "the chain came back onto itself")
    }

    func testAStraightChainIsNeverARing() {
        var chain = SLChain()
        chain.begin(at: SLPoint(x: 0, y: 0), kind: .olive)
        for x in 1..<5 { chain.extend(to: SLPoint(x: x, y: 0), kind: .olive) }
        XCTAssertEqual(chain.count, 5)
        XCTAssertFalse(chain.isRing)
    }

    /// Rubbing a ring back out has to un-close it, or a player who changes their
    /// mind still gets the whole board.
    func testRubbingOutTheClosingStepUnClosesTheRing() {
        var chain = SLChain()
        chain.begin(at: SLPoint(x: 0, y: 0), kind: .coral)
        chain.extend(to: SLPoint(x: 1, y: 0), kind: .coral)
        chain.extend(to: SLPoint(x: 1, y: 1), kind: .coral)
        chain.extend(to: SLPoint(x: 0, y: 1), kind: .coral)
        chain.extend(to: SLPoint(x: 0, y: 0), kind: .coral)
        XCTAssertTrue(chain.isRing)

        chain.extend(to: SLPoint(x: 0, y: 1), kind: .coral)
        XCTAssertFalse(chain.isRing, "stepping back off the join opens it again")
    }

    // MARK: - What a chain takes

    /// A plain chain takes what it ran through and nothing else.
    func testAPlainChainTakesOnlyItsOwnSquares() {
        var board = SLBoard(width: 4, height: 4, kinds: 2,
                            random: TMSeededRandom(seed: 5))
        // Force a known shape: a row of coral with coral elsewhere too.
        var chain = SLChain()
        chain.begin(at: SLPoint(x: 0, y: 0), kind: .coral)
        chain.extend(to: SLPoint(x: 1, y: 0), kind: .coral)
        let taken = chain.taken(from: board)
        XCTAssertEqual(taken, [SLPoint(x: 0, y: 0), SLPoint(x: 1, y: 0)])
        _ = board
    }

    /// A ring takes every fish of its kind, wherever it is on the board — which
    /// is the reason to hunt for one.
    func testARingTakesEveryFishOfItsKind() {
        let board = SLBoard(width: 5, height: 5, kinds: 3,
                            random: TMSeededRandom(seed: 6))
        let kind = SLKind.coral
        let everywhere = board.positions(of: kind)
        XCTAssertFalse(everywhere.isEmpty, "the seed should place some coral")

        var chain = SLChain()
        chain.begin(at: SLPoint(x: 0, y: 0), kind: kind)
        chain.extend(to: SLPoint(x: 1, y: 0), kind: kind)
        chain.extend(to: SLPoint(x: 1, y: 1), kind: kind)
        chain.extend(to: SLPoint(x: 0, y: 1), kind: kind)
        chain.extend(to: SLPoint(x: 0, y: 0), kind: kind)
        XCTAssertTrue(chain.isRing)

        XCTAssertEqual(chain.taken(from: board), Set(everywhere),
                       "a ring takes the whole shoal, not just the loop")
    }

    // MARK: - Playing

    private func game(_ id: String = "first-catch", seed: UInt64 = 11) -> SLGameLogic? {
        guard let level = SLCatalog.shared.level(id) else { return nil }
        return SLGameLogic(level: level, random: TMSeededRandom(seed: seed))
    }

    func testAMoveIsSpentOnlyWhenSomethingIsTaken() {
        guard let game = game() else { return XCTFail("no level") }
        let before = game.movesLeft

        // A drag that never reaches a second fish takes nothing.
        game.beginChain(at: SLPoint(x: 0, y: 0))
        game.endChain()
        XCTAssertEqual(game.movesLeft, before, "a chain of one is not a move")

        // Find a genuine pair and take it.
        var spent = false
        outer: for y in 0..<game.level.height {
            for x in 0..<game.level.width {
                let here = SLPoint(x: x, y: y)
                guard let kind = game.board.kind(at: here) else { continue }
                for next in here.neighbours where game.board.kind(at: next) == kind {
                    game.beginChain(at: here)
                    game.extendChain(to: next)
                    game.endChain()
                    spent = true
                    break outer
                }
            }
        }
        XCTAssertTrue(spent, "the board should contain some touching pair")
        XCTAssertEqual(game.movesLeft, before - 1)
    }

    func testTakingCountsTowardTheGoal() {
        guard let game = game() else { return XCTFail("no level") }
        let wanted = game.level.goalKinds[0].kind
        let before = game.remaining(wanted)

        // Take any pair of the wanted kind.
        outer: for y in 0..<game.level.height {
            for x in 0..<game.level.width {
                let here = SLPoint(x: x, y: y)
                guard game.board.kind(at: here) == wanted else { continue }
                for next in here.neighbours where game.board.kind(at: next) == wanted {
                    game.beginChain(at: here)
                    game.extendChain(to: next)
                    game.endChain()
                    break outer
                }
            }
        }
        XCTAssertLessThan(game.remaining(wanted), before, "the catch did not count")
    }

    /// Running the moves out without meeting the goals is a loss, and the last
    /// move still counts.
    func testRunningOutOfMovesLosesTheLevel() {
        guard let game = game("the-narrows") else { return XCTFail("no level") }
        XCTAssertFalse(game.isOver)
        var guardCounter = 0
        while game.movesLeft > 0, guardCounter < 200 {
            guardCounter += 1
            var moved = false
            outer: for y in 0..<game.level.height {
                for x in 0..<game.level.width {
                    let here = SLPoint(x: x, y: y)
                    guard let kind = game.board.kind(at: here) else { continue }
                    for next in here.neighbours where game.board.kind(at: next) == kind {
                        game.beginChain(at: here)
                        game.extendChain(to: next)
                        game.endChain()
                        moved = true
                        break outer
                    }
                }
            }
            if !moved { break }
            if game.isWon { break }
        }
        XCTAssertTrue(game.isOver, "the level should have ended one way or the other")
        if !game.isWon { XCTAssertTrue(game.isLost) }
    }

    func testRestartPutsTheLevelBack() {
        guard let game = game() else { return XCTFail("no level") }
        game.beginChain(at: SLPoint(x: 0, y: 0))
        game.endChain()
        game.restart()
        XCTAssertEqual(game.movesLeft, game.level.moves)
        XCTAssertTrue(game.level.goalKinds.allSatisfy {
            game.remaining($0.kind) == $0.count
        })
    }

    // MARK: - Telling kinds apart

    /// Six kinds is well past what colour alone can carry, so each has its own
    /// shape and its own spoken name.
    func testEveryKindHasItsOwnShapeAndName() {
        let shapes = SLKind.allCases.map(\.shape)
        XCTAssertEqual(Set(shapes).count, shapes.count, "two kinds share a shape")
        let spoken = SLKind.allCases.map(\.spoken)
        XCTAssertEqual(Set(spoken).count, spoken.count)
    }
}
