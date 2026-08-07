//
//  GameLogicTests.swift
//  SwiftUI2048Tests
//
//  Covers the 2048 rules: slide/merge semantics, move detection, spawn
//  behavior, win/loss transitions, and score persistence.
//

import XCTest

final class GameLogicTests: XCTestCase {

    private let suiteName = "GameLogicTests"
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    // MARK: - Helpers

    /// Builds a board from rows of numbers, top to bottom; nil is a blank cell.
    private func matrix(_ rows: [[Int?]]) -> GameLogic.BlockMatrixType {
        var result = GameLogic.BlockMatrixType()
        var id = 1
        for (y, row) in rows.enumerated() {
            for (x, value) in row.enumerated() {
                if let value = value {
                    result.place(IdentifiedBlock(id: id, number: value), to: (x, y))
                    id += 1
                }
            }
        }
        return result
    }

    private func numbers(_ matrix: GameLogic.BlockMatrixType) -> [[Int?]] {
        return (0..<matrix.size).map { y in
            (0..<matrix.size).map { x in matrix[(x, y)]?.number }
        }
    }

    private func line(_ values: [Int?]) -> [IdentifiedBlock?] {
        return values.enumerated().map { index, value in
            value.map { IdentifiedBlock(id: index + 1, number: $0) }
        }
    }

    /// Returns the queued values in order (clamped into the requested range),
    /// then keeps returning the range's lower bound.
    private func scriptedRandom(_ values: [Int]) -> (Range<Int>) -> Int {
        var queue = values
        return { range in
            guard !queue.isEmpty else { return range.lowerBound }
            let value = queue.removeFirst()
            return min(max(value, range.lowerBound), range.upperBound - 1)
        }
    }

    // MARK: - slideAndMerge (pure line semantics)

    func testSlideLeftMergesPair() {
        let result = GameLogic.slideAndMerge(line([2, 2, nil, nil]), towardEnd: false)
        XCTAssertEqual(result.line.map { $0?.number }, [4, nil, nil, nil])
        XCTAssertTrue(result.changed)
        XCTAssertEqual(result.score, 4)
    }

    func testSlideMergesEachTileAtMostOnce() {
        let result = GameLogic.slideAndMerge(line([2, 2, 2, nil]), towardEnd: false)
        XCTAssertEqual(result.line.map { $0?.number }, [4, 2, nil, nil])
        XCTAssertEqual(result.score, 4)
    }

    func testSlideTowardEndMergesFarPairFirst() {
        let result = GameLogic.slideAndMerge(line([nil, 2, 2, 2]), towardEnd: true)
        XCTAssertEqual(result.line.map { $0?.number }, [nil, nil, 2, 4])
    }

    func testSlideMergesTwoPairsInOneMove() {
        let result = GameLogic.slideAndMerge(line([2, 2, 4, 4]), towardEnd: false)
        XCTAssertEqual(result.line.map { $0?.number }, [4, 8, nil, nil])
        XCTAssertEqual(result.score, 12)
    }

    func testSlideWithoutMergeIsStillAMove() {
        let result = GameLogic.slideAndMerge(line([nil, 2, nil, 4]), towardEnd: false)
        XCTAssertEqual(result.line.map { $0?.number }, [2, 4, nil, nil])
        XCTAssertTrue(result.changed)
        XCTAssertEqual(result.score, 0)
    }

    func testCompactedLineWithoutMergeIsNotAMove() {
        // Regression: the original implementation reported [2, 4, _, _] as a
        // move on a left swipe and spawned tiles for it.
        let result = GameLogic.slideAndMerge(line([2, 4, nil, nil]), towardEnd: false)
        XCTAssertFalse(result.changed)
        XCTAssertEqual(result.score, 0)
    }

    func testFullDistinctLineIsNotAMoveInEitherDirection() {
        XCTAssertFalse(GameLogic.slideAndMerge(line([2, 4, 8, 16]), towardEnd: false).changed)
        XCTAssertFalse(GameLogic.slideAndMerge(line([2, 4, 8, 16]), towardEnd: true).changed)
    }

    // MARK: - move() integration

    func testEffectiveMoveSpawnsExactlyOneTile() {
        let game = GameLogic(matrix: matrix([
            [2, 2, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
        ]), userDefaults: defaults, randomInt: scriptedRandom([0, 1]))

        game.move(.left)

        XCTAssertEqual(game.blockMatrix[(0, 0)]?.number, 4)
        XCTAssertEqual(game.blockMatrix.flatten.count, 2, "merged tile plus exactly one spawned tile")
        XCTAssertEqual(game.score, 4)
    }

    func testIneffectiveMoveSpawnsNothingAndScoresNothing() {
        let board: [[Int?]] = [
            [2, 4, nil, nil],
            [8, 16, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
        ]
        let game = GameLogic(matrix: matrix(board), userDefaults: defaults,
                             randomInt: scriptedRandom([]))

        game.move(.left)

        XCTAssertEqual(numbers(game.blockMatrix), board)
        XCTAssertEqual(game.score, 0)
        XCTAssertEqual(game.state, .playing)
    }

    func testMoveDownMergesTowardBottom() {
        let game = GameLogic(matrix: matrix([
            [2, nil, nil, nil],
            [2, nil, nil, nil],
            [4, nil, nil, nil],
            [nil, nil, nil, nil],
        ]), userDefaults: defaults, randomInt: scriptedRandom([13, 1]))

        game.move(.down)

        XCTAssertEqual(game.blockMatrix[(0, 3)]?.number, 4)
        XCTAssertEqual(game.blockMatrix[(0, 2)]?.number, 4)
        XCTAssertEqual(game.score, 4)
        XCTAssertEqual(game.blockMatrix.flatten.count, 3)
    }

    func testSpawnStillHappensWithSingleBlankCell() {
        // Regression: the original implementation spawned nothing when fewer
        // than two cells were blank.
        let game = GameLogic(matrix: matrix([
            [32, 2, 2, 8],
            [2, 8, 4, 16],
            [64, 4, 32, 4],
            [4, 16, 8, 64],
        ]), userDefaults: defaults, randomInt: scriptedRandom([0, 1]))

        game.move(.left)

        XCTAssertEqual(game.blockMatrix.flatten.count, 16, "the freed cell must be refilled")
    }

    func testLosingMoveSetsLostState() {
        let game = GameLogic(matrix: matrix([
            [32, 2, 2, 8],
            [2, 8, 4, 16],
            [64, 4, 32, 4],
            [4, 16, 8, 64],
        ]), userDefaults: defaults, randomInt: scriptedRandom([0, 1]))

        game.move(.left)

        XCTAssertFalse(game.hasAvailableMoves())
        XCTAssertEqual(game.state, .lost)

        // Further input on a lost board is ignored.
        let frozen = numbers(game.blockMatrix)
        game.move(.right)
        XCTAssertEqual(numbers(game.blockMatrix), frozen)
    }

    func testReachingWinningTileSetsWonStateOnce() {
        let game = GameLogic(matrix: matrix([
            [1024, 1024, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
        ]), userDefaults: defaults, randomInt: scriptedRandom([0, 1]))

        game.move(.left)

        XCTAssertEqual(game.state, .won)
        XCTAssertEqual(game.score, 2048)

        game.keepPlaying()
        XCTAssertEqual(game.state, .playing, "the player may continue past 2048")
    }

    // MARK: - Persistence

    func testHighScorePersistsAcrossNewGames() {
        let game = GameLogic(matrix: matrix([
            [2, 2, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
        ]), userDefaults: defaults, randomInt: scriptedRandom([0, 1]))

        game.move(.left)

        XCTAssertEqual(game.highScore, 4)
        XCTAssertEqual(defaults.integer(forKey: "2048HighScore"), 4)

        game.newGame()

        XCTAssertEqual(game.score, 0)
        XCTAssertEqual(game.highScore, 4)
    }

    func testTyingTheHighScoreIsNotReportedAsANewRecord() {
        defaults.set(4, forKey: "2048HighScore")

        let game = GameLogic(matrix: matrix([
            [2, 2, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
        ]), userDefaults: defaults, randomInt: scriptedRandom([0, 1]))

        game.move(.left)

        XCTAssertEqual(game.score, 4)
        XCTAssertEqual(game.highScore, 4)
        XCTAssertFalse(game.didSetHighScore, "equalling the old best is not a new record")
    }

    func testBeatingTheHighScoreIsReportedAsANewRecord() {
        defaults.set(2, forKey: "2048HighScore")

        let game = GameLogic(matrix: matrix([
            [2, 2, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
        ]), userDefaults: defaults, randomInt: scriptedRandom([0, 1]))

        game.move(.left)

        XCTAssertTrue(game.didSetHighScore)
        XCTAssertEqual(game.highScore, 4)

        game.newGame()
        XCTAssertFalse(game.didSetHighScore, "the flag resets with each new game")
    }

    func testFinishedGameIsCountedOnceInGamesPlayed() {
        let game = GameLogic(matrix: matrix([
            [32, 2, 2, 8],
            [2, 8, 4, 16],
            [64, 4, 32, 4],
            [4, 16, 8, 64],
        ]), userDefaults: defaults, randomInt: scriptedRandom([0, 1]))

        XCTAssertEqual(defaults.integer(forKey: "2048GamesPlayed"), 0)

        game.move(.left)

        XCTAssertEqual(game.state, .lost)
        XCTAssertEqual(game.gamesPlayed, 1)
        XCTAssertEqual(defaults.integer(forKey: "2048GamesPlayed"), 1)

        // A lost board accepts no further moves, so the count cannot inflate.
        game.move(.right)
        game.move(.up)
        XCTAssertEqual(game.gamesPlayed, 1)
        XCTAssertEqual(defaults.integer(forKey: "2048GamesPlayed"), 1)
    }

    func testSeededDeadBoardStartsInLostState() {
        // A board with no legal move must not report itself as playable:
        // move() returns early on such a board and would never evaluate it.
        let game = GameLogic(matrix: matrix([
            [2, 4, 2, 4],
            [4, 2, 4, 2],
            [2, 4, 2, 4],
            [4, 2, 4, 2],
        ]), userDefaults: defaults, randomInt: scriptedRandom([]))

        XCTAssertFalse(game.hasAvailableMoves())
        XCTAssertEqual(game.state, .lost)
    }

    func testNewGamePreservesBoardSize() {
        let game = GameLogic(matrix: BlockMatrix<IdentifiedBlock>(size: 5),
                             userDefaults: defaults,
                             randomInt: scriptedRandom([0, 1, 0, 1]))

        game.newGame()

        XCTAssertEqual(game.blockMatrix.size, 5, "reset must not silently shrink the board")
    }

    // MARK: - New game

    func testNewGameStartsWithTwoTiles() {
        let game = GameLogic(userDefaults: defaults, randomInt: scriptedRandom([0, 1, 0, 1]))

        XCTAssertEqual(game.blockMatrix.flatten.count, 2)
        XCTAssertEqual(game.score, 0)
        XCTAssertEqual(game.state, .playing)
    }

    func testSpawnedTileIsFourOnOneInTenRolls() {
        // Second scripted value drives the 2-vs-4 roll: 0 -> 4.
        let game = GameLogic(matrix: matrix([
            [2, nil, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
            [nil, nil, nil, nil],
        ]), userDefaults: defaults, randomInt: scriptedRandom([0, 0]))

        game.move(.right)

        let spawned = game.blockMatrix.flatten.first { $0.item.number == 4 }
        XCTAssertNotNil(spawned)
    }

}
