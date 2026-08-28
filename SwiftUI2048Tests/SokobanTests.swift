//
//  SokobanTests.swift
//  SwiftUI2048Tests
//
//  Two things can quietly ruin a Sokoban: a level that cannot be finished at
//  all, and a push rule that is subtly too generous. The first is caught at
//  authoring time by the solver in build_sokoban.py — it rejected three of the
//  levels first drawn, including one whose four crates sat in a 2x2 block and so
//  could never be separated. These tests hold the line on both from the app's
//  side: the shipped levels are well formed, and the rules refuse what they
//  should.
//

import XCTest

final class SokobanTests: XCTestCase {

    private var catalog: SKCatalog { SKCatalog.shared }

    // MARK: - The shipped levels

    func testLevelsAreShippedAndWellFormed() {
        XCTAssertFalse(catalog.levels.isEmpty)
        var seen = Set<String>()
        for level in catalog.levels {
            XCTAssertTrue(seen.insert(level.id).inserted, "duplicate id \(level.id)")
            XCTAssertFalse(level.name.isEmpty)
            XCTAssertEqual(level.startCrates.count, level.goals.count,
                           "\(level.id) has a crate with no home")
            XCTAssertGreaterThan(level.crateCount, 0)
            XCTAssertGreaterThan(level.minimumPushes, 0,
                                 "\(level.id) starts solved")

            // Everything must be inside, and standing somewhere it could stand.
            XCTAssertTrue(level.contains(level.startPlayer))
            XCTAssertTrue(level.isWalkable(level.startPlayer),
                          "\(level.id) starts the player in a wall")
            for crate in level.startCrates {
                XCTAssertTrue(level.contains(crate))
                XCTAssertTrue(level.isWalkable(crate), "\(level.id) has a crate in a wall")
            }
            for goal in level.goals {
                XCTAssertTrue(level.isWalkable(goal), "\(level.id) has a goal in a wall")
            }
            XCTAssertFalse(level.startCrates == level.goals, "\(level.id) begins finished")
        }
    }

    /// A level must be enclosed, or the player can wander off the edge of the
    /// world. Every walkable square has to be surrounded by real tiles.
    func testEveryLevelIsWalledIn() {
        for level in catalog.levels {
            for y in 0..<level.height {
                for x in 0..<level.width {
                    let point = SKPoint(x: x, y: y)
                    guard level.isWalkable(point) else { continue }
                    XCTAssertGreaterThan(x, 0, "\(level.id) is open at the left edge")
                    XCTAssertGreaterThan(y, 0, "\(level.id) is open at the top edge")
                    XCTAssertLessThan(x, level.width - 1, "\(level.id) is open at the right")
                    XCTAssertLessThan(y, level.height - 1, "\(level.id) is open at the bottom")
                }
            }
        }
    }

    /// No crate may start already wedged — that would be unfinishable from move
    /// one, and the build-time solver would normally catch it.
    func testNoLevelStartsWithAStuckCrate() {
        for level in catalog.levels {
            for crate in level.startCrates {
                XCTAssertFalse(SKRules.isStuck(crate, in: level, crates: level.startCrates),
                               "\(level.id) starts with a crate wedged at \(crate)")
            }
        }
    }

    func testDifficultyFollowsTheSolverSPushCount() {
        for level in catalog.levels {
            switch level.difficulty {
            case .easy:   XCTAssertLessThanOrEqual(level.minimumPushes, 8, level.id)
            case .medium: XCTAssertTrue((9...20).contains(level.minimumPushes), level.id)
            case .hard:   XCTAssertGreaterThan(level.minimumPushes, 20, level.id)
            }
        }
    }

    // MARK: - The rules

    /// A tiny hand-made level, so the rules are tested against something whose
    /// answer is obvious by inspection.
    ///
    ///     #####
    ///     #@$.#
    ///     #####
    private func strip() -> SKLevel {
        SKLevel(id: "strip", name: "Strip", width: 5, height: 3,
                difficulty: .easy, minimumPushes: 1,
                tiles: [[.wall, .wall, .wall, .wall, .wall],
                        [.wall, .floor, .floor, .goal, .wall],
                        [.wall, .wall, .wall, .wall, .wall]],
                goals: [SKPoint(x: 3, y: 1)],
                startCrates: [SKPoint(x: 2, y: 1)],
                startPlayer: SKPoint(x: 1, y: 1))
    }

    func testPushingACrateOntoItsGoalFinishesTheLevel() {
        let game = SKGameLogic(level: strip())
        XCTAssertFalse(game.isSolved)
        XCTAssertTrue(game.move(.right))
        XCTAssertTrue(game.isSolved)
        XCTAssertEqual(game.pushes, 1)
        XCTAssertEqual(game.moves, 1)
        XCTAssertTrue(SKGameLogic.solvedIDs.contains("strip"))
    }

    func testWalkingIntoAWallDoesNothing() {
        let game = SKGameLogic(level: strip())
        XCTAssertFalse(game.move(.left), "there is a wall there")
        XCTAssertEqual(game.moves, 0)
        XCTAssertFalse(game.move(.up))
        XCTAssertEqual(game.moves, 0)
    }

    /// The rule that makes it a puzzle: a crate with a wall behind it will not
    /// budge, and the player does not walk through it either.
    func testACrateWithNoRoomBehindItDoesNotMove() {
        var level = strip()
        // Put the crate against the far wall by making its goal square a floor
        // one step further along — here, just push it home first.
        let game = SKGameLogic(level: level)
        XCTAssertTrue(game.move(.right))
        // Crate is now at x=3 with a wall at x=4; pushing again must fail.
        XCTAssertFalse(game.move(.right), "the crate has a wall behind it")
        XCTAssertEqual(game.pushes, 1)
        _ = level
    }

    func testTwoCratesInARowCannotBePushed() {
        let level = SKLevel(id: "pair", name: "Pair", width: 6, height: 3,
                            difficulty: .easy, minimumPushes: 1,
                            tiles: [[.wall, .wall, .wall, .wall, .wall, .wall],
                                    [.wall, .floor, .floor, .floor, .goal, .wall],
                                    [.wall, .wall, .wall, .wall, .wall, .wall]],
                            goals: [SKPoint(x: 4, y: 1)],
                            startCrates: [SKPoint(x: 2, y: 1), SKPoint(x: 3, y: 1)],
                            startPlayer: SKPoint(x: 1, y: 1))
        let game = SKGameLogic(level: level)
        XCTAssertFalse(game.move(.right), "you may never push two at once")
        XCTAssertEqual(game.moves, 0)
    }

    // MARK: - Undo

    func testUndoRestoresEverythingIncludingTheCounters() {
        let game = SKGameLogic(level: strip())
        XCTAssertFalse(game.canUndo)
        game.move(.right)
        XCTAssertTrue(game.isSolved)
        XCTAssertTrue(game.canUndo)

        game.undo()
        XCTAssertFalse(game.isSolved, "undo takes back the win too")
        XCTAssertEqual(game.pushes, 0)
        XCTAssertEqual(game.moves, 0)
        XCTAssertTrue(game.crate(at: SKPoint(x: 2, y: 1)))
        XCTAssertTrue(game.isPlayer(at: SKPoint(x: 1, y: 1)))
        XCTAssertFalse(game.canUndo)
    }

    func testUndoUnwindsAWholeWalk() {
        guard let level = catalog.levels.first else { return XCTFail("no levels") }
        let game = SKGameLogic(level: level)
        let start = game.state

        // Walk somewhere reachable, then take every step back.
        let target = (0..<level.height).flatMap { y in
            (0..<level.width).map { SKPoint(x: $0, y: y) }
        }.first { point in
            point != level.startPlayer && level.isWalkable(point)
                && !level.startCrates.contains(point)
                && SKRules.walk(from: level.startPlayer, to: point,
                                in: level, crates: level.startCrates) != nil
        }
        guard let target else { return }
        XCTAssertTrue(game.walk(to: target))
        XCTAssertEqual(game.state.player, target)

        while game.canUndo { game.undo() }
        XCTAssertEqual(game.state, start, "undoing everything returns the start")
        XCTAssertEqual(game.moves, 0)
    }

    func testRestartReturnsToTheBeginning() {
        let game = SKGameLogic(level: strip())
        game.move(.right)
        game.restart()
        XCTAssertFalse(game.isSolved)
        XCTAssertEqual(game.pushes, 0)
        XCTAssertFalse(game.canUndo)
        XCTAssertEqual(game.state.crates, strip().startCrates)
    }

    // MARK: - Walking

    /// Walking must never disturb a crate — it is a convenience, not a move.
    func testWalkingNeverPushesAnything() {
        for level in catalog.levels.prefix(6) {
            let game = SKGameLogic(level: level)
            let before = game.state.crates
            for y in 0..<level.height {
                for x in 0..<level.width {
                    game.walk(to: SKPoint(x: x, y: y))
                    XCTAssertEqual(game.state.crates, before,
                                   "\(level.id): walking moved a crate")
                }
            }
            XCTAssertEqual(game.pushes, 0)
        }
    }

    func testWalkingToAnUnreachableSquareDoesNothing() {
        let game = SKGameLogic(level: strip())
        XCTAssertFalse(game.walk(to: SKPoint(x: 0, y: 0)), "that is a wall")
        // The far side of the crate cannot be reached without pushing.
        XCTAssertFalse(game.walk(to: SKPoint(x: 3, y: 1)))
        XCTAssertEqual(game.moves, 0)
    }

    // MARK: - Stuck detection

    func testACrateInACornerIsReportedStuck() {
        let level = SKLevel(id: "corner", name: "Corner", width: 4, height: 4,
                            difficulty: .easy, minimumPushes: 1,
                            tiles: [[.wall, .wall, .wall, .wall],
                                    [.wall, .floor, .floor, .wall],
                                    [.wall, .floor, .goal, .wall],
                                    [.wall, .wall, .wall, .wall]],
                            goals: [SKPoint(x: 2, y: 2)],
                            startCrates: [SKPoint(x: 1, y: 1)],
                            startPlayer: SKPoint(x: 2, y: 1))
        // The crate begins in a corner and is not on its goal.
        XCTAssertTrue(SKRules.isStuck(SKPoint(x: 1, y: 1), in: level,
                                      crates: level.startCrates))
        // A crate that is home is never called stuck, corner or not.
        XCTAssertFalse(SKRules.isStuck(SKPoint(x: 2, y: 2), in: level,
                                       crates: [SKPoint(x: 2, y: 2)]))
    }
}
