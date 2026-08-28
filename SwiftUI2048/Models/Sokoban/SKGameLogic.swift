//
//  SKGameLogic.swift
//  SwiftUI2048
//
//  Sokoban — playing it, and being able to take it back.
//
//  Undo is not a convenience here, it is the game. Sokoban is about noticing,
//  three moves later, that you pushed a crate against the wrong wall — and a
//  version without undo is a version where the only response is to start again.
//  So every move pushes the previous state onto a stack, and the stack is the
//  whole of it: state is small, so remembering all of it costs nothing.
//

import Foundation
import Observation

@Observable
final class SKGameLogic {

    private(set) var level: SKLevel
    private(set) var state: SKState

    private(set) var moves = 0
    private(set) var pushes = 0
    private(set) var isSolved = false

    /// Every earlier position, most recent last.
    private var history: [(state: SKState, moves: Int, pushes: Int)] = []

    var canUndo: Bool { !history.isEmpty }

    // MARK: Persistence

    static let highScoreKey = "SokobanHighScore"
    static let gamesPlayedKey = "SokobanGamesPlayed"
    private static let solvedKey = "SokobanSolvedLevels"

    static var highScore: Int { UserDefaults.standard.integer(forKey: highScoreKey) }
    static var gamesPlayed: Int { UserDefaults.standard.integer(forKey: gamesPlayedKey) }
    static var solvedIDs: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: solvedKey) ?? [])
    }

    /// Best push count for a level, so a player can try to match the solver.
    static func bestPushes(for id: String) -> Int? {
        let stored = UserDefaults.standard.integer(forKey: "SokobanBest-\(id)")
        return stored > 0 ? stored : nil
    }

    private static func record(solved id: String, pushes: Int) {
        var solved = solvedIDs
        if solved.insert(id).inserted {
            UserDefaults.standard.set(Array(solved), forKey: solvedKey)
            UserDefaults.standard.set(solved.count, forKey: highScoreKey)
        }
        let key = "SokobanBest-\(id)"
        let previous = UserDefaults.standard.integer(forKey: key)
        if previous == 0 || pushes < previous {
            UserDefaults.standard.set(pushes, forKey: key)
        }
    }

    // MARK: Init

    init(level: SKLevel) {
        self.level = level
        self.state = SKState(player: level.startPlayer, crates: level.startCrates)
        UserDefaults.standard.set(Self.gamesPlayed + 1, forKey: Self.gamesPlayedKey)
    }

    // MARK: Reading

    var cratesHome: Int { state.crateCountOnGoals(level) }
    var crateCount: Int { level.crateCount }

    func crate(at point: SKPoint) -> Bool { state.crates.contains(point) }
    func isPlayer(at point: SKPoint) -> Bool { state.player == point }

    /// Crates wedged where they can never move again. Shown as a warning, never
    /// as a block — getting stuck is part of learning the level.
    var stuckCrates: Set<SKPoint> {
        Set(state.crates.filter { SKRules.isStuck($0, in: level, crates: state.crates) })
    }

    var isStuck: Bool { !isSolved && !stuckCrates.isEmpty }

    // MARK: Moving

    @discardableResult
    func move(_ direction: SKDirection) -> Bool {
        guard !isSolved else { return false }
        guard let result = SKRules.apply(direction, to: state, in: level) else { return false }

        history.append((state, moves, pushes))
        state = result.state
        moves += 1
        if result.pushed { pushes += 1 }
        checkForCompletion()
        return true
    }

    /// Walks to a square without pushing anything. Tapping across the room beats
    /// twenty taps on a pad, and it can never change the puzzle — only the
    /// player moves.
    @discardableResult
    func walk(to point: SKPoint) -> Bool {
        guard !isSolved,
              let route = SKRules.walk(from: state.player, to: point,
                                       in: level, crates: state.crates)
        else { return false }
        for direction in route { move(direction) }
        return true
    }

    func undo() {
        guard let previous = history.popLast() else { return }
        state = previous.state
        moves = previous.moves
        pushes = previous.pushes
        isSolved = false
    }

    func restart() {
        state = SKState(player: level.startPlayer, crates: level.startCrates)
        history.removeAll()
        moves = 0
        pushes = 0
        isSolved = false
    }

    private func checkForCompletion() {
        guard !isSolved, state.isSolved(level) else { return }
        isSolved = true
        Self.record(solved: level.id, pushes: pushes)
    }

    // MARK: Moving on

    func load(_ next: SKLevel) {
        level = next
        state = SKState(player: next.startPlayer, crates: next.startCrates)
        history.removeAll()
        moves = 0
        pushes = 0
        isSolved = false
        UserDefaults.standard.set(Self.gamesPlayed + 1, forKey: Self.gamesPlayedKey)
    }
}
