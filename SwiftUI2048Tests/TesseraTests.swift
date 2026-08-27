//
//  TesseraTests.swift
//  SwiftUI2048Tests
//
//  The failure this game is uniquely prone to is an unfair puzzle: a picture
//  whose clues do not pin it down, so the only way through is to guess, backtrack
//  and guess again. It compiles, it looks right, and it quietly ruins the one
//  promise the game makes. The whole first section exists to make that
//  impossible to ship.
//
//  The solver is also asserted against by hand on small lines, because a subtly
//  wrong line solver would still "solve" most puzzles while giving bad hints and
//  waving through unfair ones.
//

import XCTest

final class TesseraTests: XCTestCase {

    private var catalog: TECatalog { TECatalog.shared }

    // MARK: - The promise

    /// Every shipped picture must be reachable by deduction alone.
    func testEveryShippedPuzzleIsSolvableWithoutGuessing() {
        XCTAssertFalse(catalog.puzzles.isEmpty, "no puzzles shipped")
        for puzzle in catalog.puzzles {
            XCTAssertTrue(TESolver.isFair(puzzle),
                          "\(puzzle.name) (\(puzzle.id)) cannot be solved by logic alone")
        }
    }

    /// The clues must describe the picture they are shipped with. If these ever
    /// disagree, the puzzle is unsolvable in a way nothing else would catch.
    func testCluesAgreeWithTheirPicture() {
        for puzzle in catalog.puzzles {
            for row in 0..<puzzle.height {
                let derived = TEPuzzle.clues(for: puzzle.solution[row])
                XCTAssertEqual(derived, puzzle.rowClues[row],
                               "\(puzzle.id) row \(row)")
            }
            for column in 0..<puzzle.width {
                let line = (0..<puzzle.height).map { puzzle.solution[$0][column] }
                XCTAssertEqual(TEPuzzle.clues(for: line), puzzle.colClues[column],
                               "\(puzzle.id) column \(column)")
            }
        }
    }

    func testPuzzlesAreSquareWellFormedAndUniquelyIdentified() {
        var seen = Set<String>()
        for puzzle in catalog.puzzles {
            XCTAssertTrue(seen.insert(puzzle.id).inserted, "duplicate id \(puzzle.id)")
            XCTAssertFalse(puzzle.name.isEmpty)
            XCTAssertEqual(puzzle.solution.count, puzzle.height)
            for row in puzzle.solution {
                XCTAssertEqual(row.count, puzzle.width, "\(puzzle.id) has a ragged row")
            }
            XCTAssertGreaterThan(puzzle.filledCount, 0, "\(puzzle.id) is a blank picture")
            XCTAssertLessThan(puzzle.filledCount, puzzle.width * puzzle.height,
                              "\(puzzle.id) is entirely filled, which is not a picture")
        }
    }

    /// Difficulty should mean size, or the picker is lying about what it offers.
    func testDifficultyMatchesGridSize() {
        for puzzle in catalog.puzzles {
            XCTAssertEqual(puzzle.width, TEGenerator.size(for: puzzle.difficulty),
                           "\(puzzle.id) is \(puzzle.width) wide but filed as \(puzzle.difficulty.displayName)")
            XCTAssertEqual(puzzle.width, puzzle.height, "\(puzzle.id) is not square")
        }
    }

    // MARK: - Clues

    func testClueDerivation() {
        XCTAssertEqual(TEPuzzle.clues(for: [true, true, false, true]), [2, 1])
        XCTAssertEqual(TEPuzzle.clues(for: [false, false]), [0], "an empty line reads as zero")
        XCTAssertEqual(TEPuzzle.clues(for: [true, true, true]), [3])
        XCTAssertEqual(TEPuzzle.clues(for: [true, false, true, false, true]), [1, 1, 1])
        XCTAssertEqual(TEPuzzle.clues(for: []), [0])
    }

    // MARK: - The line solver

    /// A run of 4 in a line of 5 can sit in two places; the middle three tiles
    /// are filled either way. This overlap is the first thing a person learns
    /// and the first thing the solver must get right.
    func testOverlapIsDeducedInAPartiallyConstrainedLine() {
        let line = [TESolver.Knowledge](repeating: .unknown, count: 5)
        guard let (filled, empty) = TESolver.possibilities(cells: line, runs: [4]) else {
            return XCTFail("line reported as contradictory")
        }
        // Tiles 1, 2, 3 are filled in both arrangements.
        for index in 1...3 {
            XCTAssertTrue(filled[index] && !empty[index], "tile \(index) must be filled")
        }
        // The ends could be either.
        XCTAssertTrue(filled[0] && empty[0])
        XCTAssertTrue(filled[4] && empty[4])
    }

    func testAFullLineIsCompletelyDetermined() {
        let line = [TESolver.Knowledge](repeating: .unknown, count: 5)
        guard let (filled, empty) = TESolver.possibilities(cells: line, runs: [5]) else {
            return XCTFail("contradictory")
        }
        for index in 0..<5 {
            XCTAssertTrue(filled[index])
            XCTAssertFalse(empty[index], "a full line has no empty tiles")
        }
    }

    func testAnEmptyClueForcesEveryTileEmpty() {
        let line = [TESolver.Knowledge](repeating: .unknown, count: 4)
        guard let (filled, empty) = TESolver.possibilities(cells: line, runs: [0]) else {
            return XCTFail("contradictory")
        }
        for index in 0..<4 {
            XCTAssertFalse(filled[index])
            XCTAssertTrue(empty[index])
        }
    }

    /// Known tiles must narrow the answer, which is what makes propagation work.
    func testKnownTilesConstrainTheRest() {
        // A run of 2 in a line of 4, with tile 0 already known empty.
        var line = [TESolver.Knowledge](repeating: .unknown, count: 4)
        line[0] = .empty
        guard let (filled, empty) = TESolver.possibilities(cells: line, runs: [2]) else {
            return XCTFail("contradictory")
        }
        XCTAssertFalse(filled[0], "a tile known empty cannot be filled")
        XCTAssertTrue(filled[2] && !empty[2], "tile 2 is in both remaining placements")
    }

    func testAContradictoryLineIsReportedRatherThanGuessedAt() {
        var line = [TESolver.Knowledge](repeating: .unknown, count: 3)
        line[1] = .empty
        // A run of 3 cannot fit around a known gap.
        XCTAssertNil(TESolver.possibilities(cells: line, runs: [3]))
        // Nor can runs that need more room than the line has.
        let open = [TESolver.Knowledge](repeating: .unknown, count: 3)
        XCTAssertNil(TESolver.possibilities(cells: open, runs: [2, 2]))
    }

    /// The solver must refuse a puzzle whose clues genuinely leave a choice.
    /// This 2x2 has two valid pictures — a diagonal either way — so it must not
    /// be reported as solvable.
    func testAnAmbiguousPuzzleIsRejected() {
        let ambiguous = TEPuzzle(id: "ambiguous", name: "Ambiguous", difficulty: .easy,
                                 solution: [[true, false], [false, true]])
        XCTAssertNil(TESolver.solve(rowClues: ambiguous.rowClues,
                                    colClues: ambiguous.colClues,
                                    width: 2, height: 2),
                     "a puzzle with two valid pictures must not be called solvable")
        XCTAssertFalse(TESolver.isFair(ambiguous))
    }

    // MARK: - Board

    func testWinningDependsOnFilledTilesNotOnMarks() {
        guard let puzzle = catalog.puzzle("cross") else { return XCTFail("missing puzzle") }
        var board = TEBoard(width: puzzle.width, height: puzzle.height)
        XCTAssertFalse(board.matches(puzzle))

        for row in 0..<puzzle.height {
            for column in 0..<puzzle.width where puzzle.isFilled(row: row, column: column) {
                board[row, column] = .filled
            }
        }
        XCTAssertTrue(board.matches(puzzle),
                      "filling exactly the picture wins, with no marks needed")

        // Marking background tiles is a note to self and must not change that.
        board[0, 0] = .marked
        XCTAssertTrue(board.matches(puzzle))
    }

    func testAnExtraFilledTileIsNotAWin() {
        guard let puzzle = catalog.puzzle("cross") else { return XCTFail("missing puzzle") }
        var board = TEBoard(width: puzzle.width, height: puzzle.height)
        for row in 0..<puzzle.height {
            for column in 0..<puzzle.width where puzzle.isFilled(row: row, column: column) {
                board[row, column] = .filled
            }
        }
        let empty = (0..<puzzle.height).flatMap { row in
            (0..<puzzle.width).compactMap { column in
                puzzle.isFilled(row: row, column: column) ? nil : (row, column)
            }
        }.first!
        board[empty.0, empty.1] = .filled
        XCTAssertFalse(board.matches(puzzle))
        XCTAssertEqual(board.mistakes(against: puzzle).count, 1)
    }

    // MARK: - Playing

    func testTappingWritesAndRubsOut() {
        guard let puzzle = catalog.puzzle("cross") else { return XCTFail("missing puzzle") }
        let game = TEGameLogic(puzzle: puzzle, random: TMSeededRandom(seed: 1))

        game.mode = .fill
        game.tap(row: 0, column: 0)
        XCTAssertEqual(game.board[0, 0], .filled)
        game.tap(row: 0, column: 0)
        XCTAssertEqual(game.board[0, 0], .unknown, "tapping again rubs it out")

        game.mode = .mark
        game.tap(row: 1, column: 1)
        XCTAssertEqual(game.board[1, 1], .marked)
        game.tap(row: 1, column: 1)
        XCTAssertEqual(game.board[1, 1], .unknown)
    }

    func testSolvingAPuzzleIsDetectedAndRecorded() {
        guard let puzzle = catalog.puzzle("cross") else { return XCTFail("missing puzzle") }
        let game = TEGameLogic(puzzle: puzzle, random: TMSeededRandom(seed: 1))
        XCTAssertFalse(game.isSolved)

        game.mode = .fill
        for row in 0..<puzzle.height {
            for column in 0..<puzzle.width where puzzle.isFilled(row: row, column: column) {
                game.tap(row: row, column: column)
            }
        }
        XCTAssertTrue(game.isSolved)
        XCTAssertTrue(TEGameLogic.solvedIDs.contains("cross"))
    }

    func testALineDimsOnlyOnceItReadsAsItsClue() {
        guard let puzzle = catalog.puzzle("cross") else { return XCTFail("missing puzzle") }
        let game = TEGameLogic(puzzle: puzzle, random: TMSeededRandom(seed: 1))
        // Cross row 2 is the full width.
        XCTAssertFalse(game.isRowSatisfied(2))
        game.mode = .fill
        for column in 0..<puzzle.width {
            game.tap(row: 2, column: column)
        }
        XCTAssertTrue(game.isRowSatisfied(2))
    }

    /// A hint must be correct even when the player has filled something in wrong,
    /// which is exactly when they are most likely to ask for one.
    func testAHintIsCorrectEvenAfterAMistake() {
        guard let puzzle = catalog.puzzle("star") else { return XCTFail("missing puzzle") }
        let game = TEGameLogic(puzzle: puzzle, random: TMSeededRandom(seed: 1))

        // Fill a tile that is not part of the picture.
        let wrong = (0..<puzzle.height).flatMap { row in
            (0..<puzzle.width).compactMap { column in
                puzzle.isFilled(row: row, column: column) ? nil : (row, column)
            }
        }.first!
        game.mode = .fill
        game.tap(row: wrong.0, column: wrong.1)

        game.hint()
        XCTAssertEqual(game.hintsUsed, 1)
        guard let hinted = game.hintedCell else { return XCTFail("no hint given") }
        let truth = puzzle.isFilled(row: hinted.row, column: hinted.column)
        XCTAssertEqual(game.board[hinted.row, hinted.column], truth ? .filled : .marked,
                       "a hint must write the truth")
    }

    func testRepeatedHintsEventuallySolveThePuzzle() {
        guard let puzzle = catalog.puzzle("star") else { return XCTFail("missing puzzle") }
        let game = TEGameLogic(puzzle: puzzle, random: TMSeededRandom(seed: 1))
        var guardCounter = 0
        while !game.isSolved, guardCounter < puzzle.width * puzzle.height * 2 {
            game.hint()
            guardCounter += 1
        }
        XCTAssertTrue(game.isSolved, "hints alone should be able to finish a puzzle")
    }

    func testCheckOnlyFlagsTilesThatAreActuallyWrong() {
        guard let puzzle = catalog.puzzle("cross") else { return XCTFail("missing puzzle") }
        let game = TEGameLogic(puzzle: puzzle, random: TMSeededRandom(seed: 1))
        game.mode = .fill

        // A correct tile first.
        let right = (0..<puzzle.height).flatMap { row in
            (0..<puzzle.width).compactMap { column in
                puzzle.isFilled(row: row, column: column) ? (row, column) : nil
            }
        }.first!
        game.tap(row: right.0, column: right.1)
        game.check()
        XCTAssertFalse(game.hasFlaggedMistakes, "a correct tile is not a mistake")

        let wrong = (0..<puzzle.height).flatMap { row in
            (0..<puzzle.width).compactMap { column in
                puzzle.isFilled(row: row, column: column) ? nil : (row, column)
            }
        }.first!
        game.tap(row: wrong.0, column: wrong.1)
        game.check()
        XCTAssertTrue(game.isFlagged(row: wrong.0, column: wrong.1))
    }

    func testClearingResetsTheBoardButNotTheHintCount() {
        guard let puzzle = catalog.puzzle("cross") else { return XCTFail("missing puzzle") }
        let game = TEGameLogic(puzzle: puzzle, random: TMSeededRandom(seed: 1))
        game.mode = .fill
        game.tap(row: 0, column: 0)
        game.hint()
        game.clear()
        XCTAssertEqual(game.filledCount, 0)
        XCTAssertFalse(game.isSolved)
        XCTAssertEqual(game.hintsUsed, 1, "clearing the board does not un-ask for help")
    }

    // MARK: - Endless

    /// Generated puzzles go through the same gate as authored ones.
    func testGeneratedPuzzlesAreAlwaysFair() {
        for index in 1...6 {
            let random = TMSeededRandom(seed: UInt64(index))
            guard let puzzle = TEGenerator.puzzle(width: 10, height: 10,
                                                  difficulty: .medium,
                                                  index: index, random: random) else {
                continue    // a seed that yields nothing is allowed; an unfair one is not
            }
            XCTAssertTrue(TESolver.isFair(puzzle),
                          "generated puzzle \(index) needs guessing")
            XCTAssertGreaterThan(puzzle.filledCount, 0)
            XCTAssertLessThan(puzzle.filledCount, puzzle.width * puzzle.height)
        }
    }

    func testTheGeneratorCanActuallyProduceAPuzzleAtEverySize() {
        for difficulty in TEDifficulty.allCases {
            let side = TEGenerator.size(for: difficulty)
            var produced = false
            for seed in UInt64(1)...6 where !produced {
                if TEGenerator.puzzle(width: side, height: side, difficulty: difficulty,
                                      index: Int(seed), random: TMSeededRandom(seed: seed)) != nil {
                    produced = true
                }
            }
            XCTAssertTrue(produced, "no \(difficulty.displayName) puzzle in six seeds")
        }
    }

    func testTheSameSeedGeneratesTheSamePuzzle() {
        let a = TEGenerator.puzzle(width: 10, height: 10, difficulty: .medium,
                                   index: 3, random: TMSeededRandom(seed: 77))
        let b = TEGenerator.puzzle(width: 10, height: 10, difficulty: .medium,
                                   index: 3, random: TMSeededRandom(seed: 77))
        XCTAssertEqual(a?.solution, b?.solution)
    }
}
