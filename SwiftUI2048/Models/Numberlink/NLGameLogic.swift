//
//  NLGameLogic.swift
//  SwiftUI2048
//
//  Numberlink — drawing the flows.
//
//  Put a finger on a terminal and drag: the path follows, cell by cell. Drag
//  back along your own path and it rubs out. Drag through someone else's and
//  theirs is cut back to where you crossed it — which is what makes a board feel
//  like something you rearrange rather than something you have to clear first.
//
//  Nothing is ever refused mid-drag, so the board is always in a state the
//  player put it in on purpose.
//

import Foundation
import Observation

@Observable
final class NLGameLogic {

    private(set) var puzzle: NLPuzzle
    private(set) var board: NLBoard

    /// The colour currently being drawn, while a finger is down.
    private(set) var drawing: Int?
    private(set) var isSolved = false
    private(set) var hintsUsed = 0

    // MARK: Persistence

    static let highScoreKey = "NumberlinkHighScore"
    static let gamesPlayedKey = "NumberlinkGamesPlayed"
    private static let solvedKey = "NumberlinkSolvedPuzzles"

    static var highScore: Int { UserDefaults.standard.integer(forKey: highScoreKey) }
    static var gamesPlayed: Int { UserDefaults.standard.integer(forKey: gamesPlayedKey) }
    static var solvedIDs: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: solvedKey) ?? [])
    }

    private static func recordSolved(_ id: String) {
        var solved = solvedIDs
        guard solved.insert(id).inserted else { return }
        UserDefaults.standard.set(Array(solved), forKey: solvedKey)
        UserDefaults.standard.set(solved.count, forKey: highScoreKey)
    }

    // MARK: Init

    init(puzzle: NLPuzzle) {
        self.puzzle = puzzle
        self.board = NLBoard(puzzle: puzzle)
        UserDefaults.standard.set(Self.gamesPlayed + 1, forKey: Self.gamesPlayedKey)
    }

    // MARK: Reading

    var filledCount: Int { board.filledCount }
    var cellCount: Int { puzzle.size * puzzle.size }
    var joinedCount: Int { board.joinedCount(in: puzzle) }

    func owner(of point: NLPoint) -> Int { board.ownerOf(point) }

    func isJoined(_ colour: Int) -> Bool { board.isJoined(colour, in: puzzle) }

    /// Whether this cell is an end of its own colour's drawn path — the place a
    /// new drag would naturally pick up from.
    func isPathEnd(_ point: NLPoint) -> Bool {
        let colour = board.ownerOf(point)
        guard colour >= 0 else { return false }
        let path = board.path(colour)
        return path.first == point || path.last == point
    }

    // MARK: Drawing

    /// Begins a drag. Starting on a terminal restarts that colour; starting on
    /// the loose end of a drawn path picks it up where it was left.
    func beginDrag(at point: NLPoint) {
        guard !isSolved, puzzle.contains(point) else { return }

        if let colour = puzzle.terminal(at: point) {
            // Starting from a terminal always begins that colour afresh, which
            // is what a player expects when they go back to the dot.
            board.begin(colour: colour, at: point)
            drawing = colour
            return
        }
        let colour = board.ownerOf(point)
        guard colour >= 0, isPathEnd(point) else { return }
        // Picking up the far end means drawing the path the other way round.
        if board.path(colour).first == point {
            board.reverse(colour: colour)
        }
        drawing = colour
    }

    /// Continues a drag into a neighbouring cell.
    func dragged(to point: NLPoint) {
        guard !isSolved, let colour = drawing, puzzle.contains(point) else { return }
        guard let head = board.path(colour).last, head != point else { return }
        guard head.isAdjacent(to: point) else { return }

        // A path may finish on its own far terminal but never run through
        // another colour's.
        if let terminal = puzzle.terminal(at: point), terminal != colour { return }

        board.extend(colour: colour, to: point)
        checkForCompletion()
    }

    func endDrag() {
        drawing = nil
    }

    func clear(colour: Int) {
        guard !isSolved else { return }
        board.clear(colour: colour)
    }

    func clearAll() {
        board.clearAll()
        drawing = nil
        isSolved = false
    }

    // MARK: Help

    /// Draws one colour of the answer in full — the one with the least drawn so
    /// far, so a hint is always progress rather than a repeat.
    func hint() {
        guard !isSolved else { return }
        let unfinished = (0..<puzzle.colours).filter { !isJoined($0) }
        guard let colour = unfinished.min(by: {
            board.path($0).count < board.path($1).count
        }) else { return }

        hintsUsed += 1
        board.clear(colour: colour)
        for point in solutionPath(for: colour) {
            if board.path(colour).isEmpty {
                board.begin(colour: colour, at: point)
            } else {
                board.extend(colour: colour, to: point)
            }
        }
        checkForCompletion()
    }

    /// The answer's route for one colour, taken straight from the puzzle rather
    /// than re-walked from the grid — a flow may run alongside itself, and a
    /// walk can take the wrong turn where it does.
    private func solutionPath(for colour: Int) -> [NLPoint] {
        puzzle.solutionPaths[colour]
    }

    private func checkForCompletion() {
        guard !isSolved, board.isSolved(puzzle) else { return }
        isSolved = true
        drawing = nil
        Self.recordSolved(puzzle.id)
    }

    // MARK: Moving on

    func load(_ next: NLPuzzle) {
        puzzle = next
        board = NLBoard(puzzle: next)
        drawing = nil
        isSolved = false
        hintsUsed = 0
        UserDefaults.standard.set(Self.gamesPlayed + 1, forKey: Self.gamesPlayedKey)
    }
}
