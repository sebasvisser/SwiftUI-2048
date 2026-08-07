//
//  GameLogic.swift
//  SwiftUI2048
//
//  Created by Hongyu on 6/5/19.
//  Copyright © 2019 Cyandev. All rights reserved.
//

import Foundation
import Combine

final class GameLogic : ObservableObject {

    enum Direction {
        case left
        case right
        case up
        case down
    }

    /// Play state of the current board.
    enum State {
        case playing
        case won
        case lost
    }

    typealias BlockMatrixType = BlockMatrix<IdentifiedBlock>

    static let winningNumber = 2048

    // MARK: - Persistence Keys

    private static let highScoreKey = "2048HighScore"
    private static let gamesPlayedKey = "2048GamesPlayed"

    // MARK: - Published State

    @Published private(set) var blockMatrix: BlockMatrixType
    @Published private(set) var lastGestureDirection: Direction = .up
    @Published private(set) var score: Int = 0
    @Published private(set) var highScore: Int
    @Published private(set) var gamesPlayed: Int
    @Published private(set) var state: State = .playing

    /// True once this game's score has overtaken the previous best, so the UI
    /// can distinguish a genuinely new record from merely equalling the old one.
    @Published private(set) var didSetHighScore = false

    // MARK: - Dependencies

    private let userDefaults: UserDefaults
    private let randomInt: (Range<Int>) -> Int

    private var hasWonOnce = false
    private var countedThisGame = false

    private var globalID = 0
    private var newGlobalID: Int {
        globalID += 1
        return globalID
    }

    // MARK: - Initialization

    convenience init() {
        self.init(userDefaults: .standard)
    }

    /// The random source is injectable so tests can drive the game deterministically.
    init(userDefaults: UserDefaults,
         randomInt: @escaping (Range<Int>) -> Int = { Int.random(in: $0) }) {
        self.userDefaults = userDefaults
        self.randomInt = randomInt
        self.highScore = userDefaults.integer(forKey: GameLogic.highScoreKey)
        self.gamesPlayed = userDefaults.integer(forKey: GameLogic.gamesPlayedKey)
        self.blockMatrix = BlockMatrixType()
        newGame()
    }

    /// Starts from a known board instead of a random one — for tests and previews.
    init(matrix: BlockMatrixType,
         userDefaults: UserDefaults,
         randomInt: @escaping (Range<Int>) -> Int = { Int.random(in: $0) }) {
        self.userDefaults = userDefaults
        self.randomInt = randomInt
        self.highScore = userDefaults.integer(forKey: GameLogic.highScoreKey)
        self.gamesPlayed = userDefaults.integer(forKey: GameLogic.gamesPlayedKey)
        self.blockMatrix = matrix
        self.globalID = matrix.flatten.map { $0.item.id }.max() ?? 0
        // A seeded board may already be finished; `move()` returns early on a
        // dead board and would never evaluate the state otherwise.
        if !hasAvailableMoves() {
            self.state = .lost
        }
    }

    // MARK: - Game Actions

    func newGame() {
        // Preserve the current board size rather than assuming the default.
        blockMatrix = BlockMatrixType(size: blockMatrix.size)
        score = 0
        state = .playing
        hasWonOnce = false
        countedThisGame = false
        didSetHighScore = false
        lastGestureDirection = .up
        generateBlocks(count: 2)
    }

    /// Dismisses the win banner and lets the player chase tiles beyond 2048.
    func keepPlaying() {
        guard state == .won else {
            return
        }
        state = hasAvailableMoves() ? .playing : .lost
    }

    func move(_ direction: Direction) {
        guard state == .playing else {
            return
        }

        lastGestureDirection = direction

        let size = blockMatrix.size
        let horizontal = direction == .left || direction == .right
        let towardEnd = direction == .right || direction == .down

        var moved = false
        var gained = 0

        for i in 0..<size {
            var line = [IdentifiedBlock?]()
            for j in 0..<size {
                line.append(blockMatrix[horizontal ? (j, i) : (i, j)])
            }

            let result = GameLogic.slideAndMerge(line, towardEnd: towardEnd)
            guard result.changed else {
                continue
            }

            moved = true
            gained += result.score
            for (j, block) in result.line.enumerated() {
                blockMatrix.place(block, to: horizontal ? (j, i) : (i, j))
            }
        }

        // A swipe that slides or merges nothing is not a move: no spawn, no score.
        guard moved else {
            return
        }

        score += gained
        updateHighScore()
        generateBlocks(count: 1)
        updateState()
    }

    // MARK: - Rules

    /// Slides one line toward its start (or end when `towardEnd`), merging each
    /// pair of equal neighbors at most once, per the canonical 2048 rules.
    /// Pure and deterministic so it can be tested in isolation.
    static func slideAndMerge(_ line: [IdentifiedBlock?], towardEnd: Bool)
        -> (line: [IdentifiedBlock?], changed: Bool, score: Int) {
        var blocks = line.compactMap { $0 }
        if towardEnd {
            blocks.reverse()
        }

        var merged = [IdentifiedBlock]()
        var score = 0
        var index = 0
        while index < blocks.count {
            var block = blocks[index]
            if index + 1 < blocks.count && blocks[index + 1].number == block.number {
                block.number *= 2
                score += block.number
                index += 2
            } else {
                index += 1
            }
            merged.append(block)
        }

        if towardEnd {
            merged.reverse()
        }

        var newLine = [IdentifiedBlock?](repeating: nil, count: line.count)
        let offset = towardEnd ? line.count - merged.count : 0
        for (i, block) in merged.enumerated() {
            newLine[offset + i] = block
        }

        let changed = !newLine.elementsEqual(line) {
            $0?.id == $1?.id && $0?.number == $1?.number
        }
        return (newLine, changed, score)
    }

    /// True while any slide or merge is still possible somewhere on the board.
    func hasAvailableMoves() -> Bool {
        let size = blockMatrix.size
        for row in 0..<size {
            for col in 0..<size {
                guard let block = blockMatrix[(col, row)] else {
                    return true
                }
                if blockMatrix[(col + 1, row)]?.number == block.number ||
                    blockMatrix[(col, row + 1)]?.number == block.number {
                    return true
                }
            }
        }
        return false
    }

    // MARK: - Board

    /// Spawns `count` tiles on random blank cells: a 2 with 90% probability,
    /// a 4 with 10%, matching the original game.
    private func generateBlocks(count: Int) {
        for _ in 0..<count {
            let blanks = blankIndices()
            guard !blanks.isEmpty else {
                return
            }
            let location = blanks[randomInt(0..<blanks.count)]
            let number = randomInt(0..<10) == 0 ? 4 : 2
            blockMatrix.place(IdentifiedBlock(id: newGlobalID, number: number), to: location)
        }
    }

    private func blankIndices() -> [BlockMatrixType.Index] {
        var indices = [BlockMatrixType.Index]()
        for row in 0..<blockMatrix.size {
            for col in 0..<blockMatrix.size {
                if blockMatrix[(col, row)] == nil {
                    indices.append((col, row))
                }
            }
        }
        return indices
    }

    private func updateState() {
        if !hasWonOnce && blockMatrix.flatten.contains(where: { $0.item.number >= GameLogic.winningNumber }) {
            hasWonOnce = true
            state = .won
            recordGamePlayed()
        } else if !hasAvailableMoves() {
            state = .lost
            recordGamePlayed()
        }
    }

    // MARK: - Persistence

    private func updateHighScore() {
        guard score > highScore else {
            return
        }
        highScore = score
        didSetHighScore = true
        userDefaults.set(highScore, forKey: GameLogic.highScoreKey)
    }

    /// Counts a finished game once, whether it ended in a win or a loss.
    /// Reads and writes the same store the instance was built with, so a
    /// test store never leaks into (or reads from) the real user defaults.
    private func recordGamePlayed() {
        guard !countedThisGame else {
            return
        }
        countedThisGame = true
        gamesPlayed = userDefaults.integer(forKey: GameLogic.gamesPlayedKey) + 1
        userDefaults.set(gamesPlayed, forKey: GameLogic.gamesPlayedKey)
    }

}
