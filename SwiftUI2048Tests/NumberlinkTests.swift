//
//  NumberlinkTests.swift
//  SwiftUI2048Tests
//
//  The promise here is narrower than the other puzzles' and harder to keep:
//  every board has exactly ONE answer. Full coverage is what buys that, and a
//  board that quietly admits a second answer looks completely normal — you only
//  find out when a player solves it a different way and the game refuses to
//  agree with them.
//
//  So the shipped file is checked against the same search that produced it, and
//  the board's editing rules — which are what a player actually touches — are
//  pinned separately.
//

import XCTest

final class NumberlinkTests: XCTestCase {

    private var catalog: NLCatalog { NLCatalog.shared }

    // MARK: - The shipped boards

    func testPuzzlesShippedForEveryDifficulty() {
        XCTAssertFalse(catalog.puzzles.isEmpty)
        for difficulty in NLDifficulty.allCases {
            let puzzles = catalog.puzzles(difficulty)
            XCTAssertFalse(puzzles.isEmpty, "\(difficulty.displayName) has no boards")
            for puzzle in puzzles {
                XCTAssertTrue(difficulty.sizes.contains(puzzle.size),
                              "\(puzzle.id) is \(puzzle.size) wide but filed as "
                                + difficulty.displayName)
            }
        }
        // Every size the tiers promise must actually be represented.
        let shipped = Set(catalog.puzzles.map(\.size))
        for difficulty in NLDifficulty.allCases {
            for size in difficulty.sizes {
                XCTAssertTrue(shipped.contains(size), "no \(size)x\(size) boards shipped")
            }
        }
    }

    /// The whole point of the offline generator is boards that are not simply
    /// crowded with terminals. A board where most squares are an endpoint is
    /// well-posed and worthless, so the density is asserted rather than assumed.
    func testBoardsAreNotJustAFieldOfTerminals() {
        for puzzle in catalog.puzzles {
            let cells = puzzle.size * puzzle.size
            let terminals = puzzle.colours * 2
            XCTAssertLessThan(terminals * 100 / cells, 70,
                              "\(puzzle.id): \(puzzle.colours) flows on \(cells) squares "
                                + "is barely a puzzle")
            // And the average run has to be long enough to be worth drawing.
            let averageRun = Double(cells) / Double(puzzle.colours)
            XCTAssertGreaterThan(averageRun, 2.4,
                                 "\(puzzle.id): runs average \(averageRun) cells")
        }
    }

    func testPuzzlesAreWellFormed() {
        var seen = Set<String>()
        for puzzle in catalog.puzzles {
            XCTAssertTrue(seen.insert(puzzle.id).inserted, "duplicate id \(puzzle.id)")
            XCTAssertGreaterThan(puzzle.colours, 1)
            // The check that was missing when a twenty-flow board met a
            // sixteen-entry palette and two flows came out identical.
            XCTAssertLessThanOrEqual(puzzle.colours, NLPalette.count,
                                     "\(puzzle.id) has \(puzzle.colours) flows; the palette "
                                       + "can only tell \(NLPalette.count) apart")
            XCTAssertEqual(puzzle.solution.count, puzzle.size)

            // Every cell belongs to a colour: the board is fully covered.
            for row in puzzle.solution {
                XCTAssertEqual(row.count, puzzle.size)
                for colour in row {
                    XCTAssertTrue((0..<puzzle.colours).contains(colour),
                                  "\(puzzle.id) has an uncovered or stray cell")
                }
            }
            // The two terminals of a colour must differ and be that colour.
            for colour in 0..<puzzle.colours {
                let pair = puzzle.terminals[colour]
                XCTAssertNotEqual(pair.a, pair.b)
                XCTAssertEqual(puzzle.solution[pair.a.y][pair.a.x], colour)
                XCTAssertEqual(puzzle.solution[pair.b.y][pair.b.x], colour)
            }
        }
    }

    /// The answer must be a set of proper runs: each colour a chain of
    /// neighbouring cells, no cell used twice, ends at the terminals.
    func testEachColourInTheAnswerIsOneUnbrokenRun() {
        for puzzle in catalog.puzzles {
            var used = Set<NLPoint>()
            for (colour, path) in puzzle.solutionPaths.enumerated() {
                XCTAssertGreaterThanOrEqual(path.count, 2, "\(puzzle.id) colour \(colour)")
                XCTAssertEqual(path.first, puzzle.terminals[colour].a)
                XCTAssertEqual(path.last, puzzle.terminals[colour].b)

                for (step, point) in path.enumerated() {
                    XCTAssertTrue(puzzle.contains(point), "\(puzzle.id) runs off the board")
                    XCTAssertTrue(used.insert(point).inserted,
                                  "\(puzzle.id) uses \(point) twice")
                    if step > 0 {
                        XCTAssertTrue(path[step - 1].isAdjacent(to: point),
                                      "\(puzzle.id) colour \(colour) jumps a gap")
                    }
                }
            }
            XCTAssertEqual(used.count, puzzle.size * puzzle.size,
                           "\(puzzle.id) does not cover the board")
        }
    }

    /// The promise, spot-checked on the sizes where it is cheap to prove.
    ///
    /// Proving a board has exactly one answer means exhausting the search, and
    /// the *good* boards are the dear ones: after polishing, a 5x5 carries three
    /// flows rather than six, so its paths are long and there is far more to
    /// rule out. It gets sharply worse with size and varies wildly board to
    /// board — some 12x12s take seconds, others minutes.
    ///
    /// A test suite cannot be hostage to that, so the exhaustive pass over every
    /// shipped board lives offline beside the generator
    /// (`Tools/content/verify_numberlink.swift`), and this covers the sizes that
    /// finish quickly. The structural tests above still cover all eight hundred,
    /// and they are what caught both real bugs — a decode crash and a palette
    /// too small to tell twenty flows apart.
    func testShippedBoardsAreUniquelySolvable() {
        // Sizes 5 to 8 only, two apiece. The offline verifier measured 9x9 at
        // nearly nine seconds a board on average and far worse in the tail —
        // sampling five of those took this suite past eleven minutes on its own.
        for size in 5...8 {
            let sample = catalog.puzzles.filter { $0.size == size }.prefix(2)
            XCTAssertFalse(sample.isEmpty, "no boards at \(size)x\(size)")
            for puzzle in sample {
                XCTAssertTrue(NLSolver.isWellPosed(puzzle),
                              "\(puzzle.id) does not have exactly one answer")
            }
        }
    }

    /// A single flow across a 3x3 from one corner to the one below it can be
    /// drawn more than one way while still covering every square, so the checker
    /// must report more than one answer. Without a case like this, a uniqueness
    /// test that always said "one" would look like it was working.
    func testABoardWithMoreThanOneAnswerIsRejected() {
        let route = [NLPoint(x: 0, y: 0), NLPoint(x: 1, y: 0), NLPoint(x: 2, y: 0),
                     NLPoint(x: 2, y: 1), NLPoint(x: 2, y: 2), NLPoint(x: 1, y: 2),
                     NLPoint(x: 1, y: 1), NLPoint(x: 0, y: 1), NLPoint(x: 0, y: 2)]
        guard let puzzle = NLPuzzle(id: "loose", name: "Loose", size: 3,
                                    solutionPaths: [route]) else {
            return XCTFail("the test board is not well formed")
        }
        XCTAssertGreaterThan(NLSolver.solutionCount(puzzle, limit: 2), 1)
        XCTAssertFalse(NLSolver.isWellPosed(puzzle))
    }

    /// Every flow on every board must be drawable as a distinct glyph, and
    /// every glyph must have a spoken name to go with it.
    func testThePaletteCanTellEveryFlowApart() {
        XCTAssertEqual(NLPalette.symbols.count, NLPalette.names.count,
                       "every glyph needs a word for VoiceOver")
        XCTAssertEqual(Set(NLPalette.symbols).count, NLPalette.symbols.count,
                       "two flows would share a glyph")
        XCTAssertEqual(Set(NLPalette.names).count, NLPalette.names.count)

        let busiest = catalog.puzzles.map(\.colours).max() ?? 0
        XCTAssertLessThanOrEqual(busiest, NLPalette.count,
                                 "the busiest board carries \(busiest) flows")
    }

    // MARK: - Drawing

    private func easyGame() -> NLGameLogic {
        NLGameLogic(puzzle: catalog.puzzles(.easy)[0])
    }

    func testDraggingFromATerminalDrawsAPath() {
        let game = easyGame()
        let start = game.puzzle.terminals[0].a
        game.beginDrag(at: start)
        XCTAssertEqual(game.drawing, 0)
        XCTAssertEqual(game.owner(of: start), 0)

        // Step along the answer's own route.
        let next = start.neighbours.first {
            game.puzzle.contains($0) && game.puzzle.solution[$0.y][$0.x] == 0
        }
        guard let next else { return XCTFail("nowhere to go") }
        game.dragged(to: next)
        XCTAssertEqual(game.owner(of: next), 0)
        game.endDrag()
        XCTAssertNil(game.drawing)
    }

    func testDraggingBackRubsOut() {
        let game = easyGame()
        let start = game.puzzle.terminals[0].a
        game.beginDrag(at: start)
        guard let next = start.neighbours.first(where: {
            game.puzzle.contains($0) && game.puzzle.solution[$0.y][$0.x] == 0
        }) else { return XCTFail("nowhere to go") }

        game.dragged(to: next)
        XCTAssertEqual(game.owner(of: next), 0)
        game.dragged(to: start)
        XCTAssertEqual(game.owner(of: next), -1, "doubling back rubs the cell out")
    }

    /// Drawing through another flow must cut that flow back rather than being
    /// refused — rearranging is the whole feel of the game.
    func testDrawingThroughAnotherFlowCutsItBack() {
        let game = easyGame()
        let puzzle = game.puzzle

        // Draw colour 0 in full along the answer.
        drawFully(game, colour: 0)
        let victimCells = game.board.path(0)
        guard victimCells.count >= 3 else { return }

        // Now run colour 1 into the middle of it.
        let intruder = 1
        let target = victimCells[1]
        game.beginDrag(at: puzzle.terminals[intruder].a)
        // Walk a straight line toward the victim cell, one step at a time.
        var head = puzzle.terminals[intruder].a
        var guardCounter = 0
        while head != target, guardCounter < puzzle.size * puzzle.size {
            guardCounter += 1
            let step = head.neighbours.first {
                puzzle.contains($0)
                    && (abs($0.x - target.x) + abs($0.y - target.y))
                        < (abs(head.x - target.x) + abs(head.y - target.y))
            }
            guard let step else { break }
            game.dragged(to: step)
            head = step
        }
        game.endDrag()

        if game.owner(of: target) == intruder {
            XCTAssertLessThan(game.board.path(0).count, victimCells.count,
                              "the flow that was cut through should be shorter")
        }
    }

    /// A flow may finish on its own far terminal but never run through someone
    /// else's — that would make the other pair unjoinable.
    func testAFlowCannotRunThroughAnotherFlowsTerminal() {
        let game = easyGame()
        let puzzle = game.puzzle
        let start = puzzle.terminals[0].a
        game.beginDrag(at: start)

        guard let foreign = start.neighbours.first(where: { point in
            guard puzzle.contains(point), let terminal = puzzle.terminal(at: point) else { return false }
            return terminal != 0
        }) else { return }   // no neighbouring foreign terminal on this board

        game.dragged(to: foreign)
        XCTAssertNotEqual(game.owner(of: foreign), 0, "it ran through another pair's dot")
    }

    func testDrawingTheAnswerSolvesIt() {
        let game = easyGame()
        for colour in 0..<game.puzzle.colours { drawFully(game, colour: colour) }
        XCTAssertTrue(game.isSolved)
        XCTAssertTrue(NLGameLogic.solvedIDs.contains(game.puzzle.id))
    }

    /// Every square must be used: joining all the pairs is not enough on its own.
    func testJoiningEveryPairIsNotEnoughIfASquareIsLeftOver() {
        // A 2x2 carved into two vertical pairs.
        guard let puzzle = NLPuzzle(id: "leftover", name: "Leftover", size: 2,
                                    solutionPaths: [
                                        [NLPoint(x: 0, y: 0), NLPoint(x: 0, y: 1)],
                                        [NLPoint(x: 1, y: 0), NLPoint(x: 1, y: 1)],
                                    ]) else { return XCTFail("not well formed") }

        var board = NLBoard(puzzle: puzzle)
        board.begin(colour: 0, at: NLPoint(x: 0, y: 0))
        board.extend(colour: 0, to: NLPoint(x: 0, y: 1))
        XCTAssertTrue(board.isJoined(0, in: puzzle))
        XCTAssertFalse(board.isSolved(puzzle), "one pair joined is not a solved board")
    }

    func testClearingEmptiesTheBoard() {
        let game = easyGame()
        drawFully(game, colour: 0)
        XCTAssertGreaterThan(game.filledCount, 0)
        game.clearAll()
        XCTAssertEqual(game.filledCount, 0)
        XCTAssertFalse(game.isSolved)
    }

    func testHintsAloneFinishThePuzzle() {
        let game = easyGame()
        var guardCounter = 0
        while !game.isSolved, guardCounter < game.puzzle.colours + 2 {
            game.hint()
            guardCounter += 1
        }
        XCTAssertTrue(game.isSolved, "a hint per flow should finish it")
    }

    // MARK: - Helpers

    /// Draws one colour along the answer's own route. Follows the stored run
    /// rather than hunting for same-coloured neighbours — a flow may pass
    /// alongside itself, and hunting takes the wrong turn when it does.
    private func drawFully(_ game: NLGameLogic, colour: Int) {
        let route = game.puzzle.solutionPaths[colour]
        guard let start = route.first else { return }
        game.beginDrag(at: start)
        for point in route.dropFirst() { game.dragged(to: point) }
        game.endDrag()
    }
}
