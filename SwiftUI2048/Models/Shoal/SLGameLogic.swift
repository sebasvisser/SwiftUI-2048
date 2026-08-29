//
//  SLGameLogic.swift
//  SwiftUI2048
//
//  Shoal — a level, its goals, and the moves you have to meet them.
//
//  A move is one drag, whatever it took. That is what makes the ring worth
//  hunting: a chain of eight and a ring of four both cost exactly one move, and
//  the ring takes every fish of its kind on the board.
//
//  New fish are drawn from an injected `TMRandomSource`, so a seeded test sees
//  the same board every time and can assert exactly what a move did.
//

import Foundation
import Observation

@Observable
final class SLGameLogic {

    private(set) var level: SLLevel
    private(set) var board: SLBoard
    private(set) var chain = SLChain()

    private(set) var movesLeft: Int
    /// How many of each kind have been taken so far.
    private(set) var taken: [SLKind: Int] = [:]
    /// What the last completed move took, for the banner.
    private(set) var lastCatch: (kind: SLKind, count: Int, ring: Bool)?

    private let random: TMRandomSource

    // MARK: Persistence

    static let highScoreKey = "ShoalHighScore"
    static let gamesPlayedKey = "ShoalGamesPlayed"
    private static let clearedKey = "ShoalClearedLevels"

    static var highScore: Int { UserDefaults.standard.integer(forKey: highScoreKey) }
    static var gamesPlayed: Int { UserDefaults.standard.integer(forKey: gamesPlayedKey) }
    static var clearedIDs: Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: clearedKey) ?? [])
    }

    private static func record(cleared id: String) {
        var cleared = clearedIDs
        guard cleared.insert(id).inserted else { return }
        UserDefaults.standard.set(Array(cleared), forKey: clearedKey)
        UserDefaults.standard.set(cleared.count, forKey: highScoreKey)
    }

    // MARK: Init

    init(level: SLLevel, random: TMRandomSource = TMSystemRandom()) {
        self.level = level
        self.random = random
        self.board = SLBoard(width: level.width, height: level.height,
                             kinds: level.kinds, random: random)
        self.movesLeft = level.moves
        UserDefaults.standard.set(Self.gamesPlayed + 1, forKey: Self.gamesPlayedKey)
    }

    // MARK: Progress

    func taken(_ kind: SLKind) -> Int { taken[kind] ?? 0 }

    func remaining(_ kind: SLKind) -> Int {
        max(0, (level.goals[kind.rawValue] ?? 0) - taken(kind))
    }

    var isWon: Bool {
        level.goalKinds.allSatisfy { remaining($0.kind) == 0 }
    }

    /// Lost only once the moves are gone *and* the goals are not met — the last
    /// move can still win it.
    var isLost: Bool { movesLeft <= 0 && !isWon }

    var isOver: Bool { isWon || isLost }

    // MARK: Dragging

    func beginChain(at point: SLPoint) {
        guard !isOver, let dot = board[point] else { return }
        chain.begin(at: point, kind: dot.kind)
    }

    func extendChain(to point: SLPoint) {
        guard !isOver, !chain.isEmpty, let dot = board[point] else { return }
        chain.extend(to: point, kind: dot.kind)
    }

    /// Lifting off. Spends a move only if the chain actually took something.
    func endChain() {
        defer { chain.clear() }
        guard !isOver, chain.isTakeable else { return }

        let squares = chain.taken(from: board)
        guard !squares.isEmpty, let kind = chain.kind else { return }
        let ring = chain.isRing

        let tally = board.take(squares, kinds: level.kinds, random: random)
        for (taken, count) in tally { self.taken[taken, default: 0] += count }
        lastCatch = (kind, tally[kind] ?? 0, ring)
        movesLeft -= 1

        if isWon { Self.record(cleared: level.id) }
    }

    func cancelChain() { chain.clear() }

    // MARK: Reading

    /// Whether a square is part of the chain being dragged.
    func isInChain(_ point: SLPoint) -> Bool { chain.points.contains(point) }

    /// Whether this square would be taken if the finger lifted now. With a ring
    /// that is every square of the kind, which is what makes the board light up
    /// and tells the player what they have caught before they commit.
    func wouldTake(_ point: SLPoint) -> Bool {
        guard chain.isTakeable else { return false }
        return chain.taken(from: board).contains(point)
    }

    var isRing: Bool { chain.isRing }

    // MARK: Restarting

    func restart() {
        board = SLBoard(width: level.width, height: level.height,
                        kinds: level.kinds, random: random)
        chain.clear()
        movesLeft = level.moves
        taken = [:]
        lastCatch = nil
        UserDefaults.standard.set(Self.gamesPlayed + 1, forKey: Self.gamesPlayedKey)
    }

    func load(_ next: SLLevel) {
        level = next
        board = SLBoard(width: next.width, height: next.height,
                        kinds: next.kinds, random: random)
        chain.clear()
        movesLeft = next.moves
        taken = [:]
        lastCatch = nil
        UserDefaults.standard.set(Self.gamesPlayed + 1, forKey: Self.gamesPlayedKey)
    }
}
