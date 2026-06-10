//
//  SnakeGameLogic.swift
//  SwiftUI2048
//
//  Game state and logic for Snake.
//

import Foundation
import SwiftUI

// MARK: - Types

struct SnakePosition: Equatable, Hashable, Sendable {
    var row: Int
    var col: Int
}

enum SnakeDirection: Sendable {
    case up, down, left, right

    var offset: (row: Int, col: Int) {
        switch self {
        case .up:    return (-1, 0)
        case .down:  return (1, 0)
        case .left:  return (0, -1)
        case .right: return (0, 1)
        }
    }

    var opposite: SnakeDirection {
        switch self {
        case .up:    return .down
        case .down:  return .up
        case .left:  return .right
        case .right: return .left
        }
    }
}

enum SnakeGameState: Equatable, Sendable {
    case ready
    case playing
    case gameOver
}

// MARK: - Game Logic

@Observable
final class SnakeGameLogic {

    // MARK: - Board Configuration

    static let rows = 15
    static let cols = 15

    private let baseTickInterval: TimeInterval = 0.20
    private let minTickInterval: TimeInterval = 0.08
    private let speedupPerFood: TimeInterval = 0.005

    // MARK: - State

    private(set) var snake: [SnakePosition] = []
    private(set) var food: SnakePosition = SnakePosition(row: 0, col: 0)
    private(set) var direction: SnakeDirection = .right
    private(set) var score: Int = 0
    private(set) var highScore: Int = 0
    private(set) var gameState: SnakeGameState = .ready

    private var pendingDirection: SnakeDirection?
    private var timer: Timer?

    // MARK: - Persistence

    private let highScoreKey = "SnakeHighScore"
    private let gamesPlayedKey = "SnakeGamesPlayed"

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "SnakeGamesPlayed")
    }

    // MARK: - Initialization

    init() {
        highScore = UserDefaults.standard.integer(forKey: highScoreKey)
        resetBoard()
    }

    deinit {
        timer?.invalidate()
    }

    // MARK: - Game Control

    func startGame() {
        guard gameState != .playing else { return }
        resetBoard()
        score = 0
        gameState = .playing
        scheduleTimer()
    }

    func newGame() {
        stopTimer()
        resetBoard()
        score = 0
        gameState = .ready
    }

    /// Stops the run loop when the view disappears so the timer (and this
    /// object) don't outlive the screen.
    func pauseGame() {
        guard gameState == .playing else { return }
        stopTimer()
        gameState = .ready
        resetBoard()
        score = 0
    }

    func changeDirection(_ newDirection: SnakeDirection) {
        guard gameState == .playing else { return }
        // Disallow reversing into yourself; queue one turn per tick.
        let current = pendingDirection ?? direction
        guard newDirection != current, newDirection != current.opposite else { return }
        pendingDirection = newDirection
    }

    // MARK: - Tick

    private func tick() {
        guard gameState == .playing, let head = snake.first else { return }

        if let pending = pendingDirection {
            direction = pending
            pendingDirection = nil
        }

        let offset = direction.offset
        let newHead = SnakePosition(row: head.row + offset.row, col: head.col + offset.col)

        // Wall collision
        guard (0..<Self.rows).contains(newHead.row), (0..<Self.cols).contains(newHead.col) else {
            endGame()
            return
        }

        // Self collision (tail cell is vacated this tick unless we eat)
        let willEat = newHead == food
        let occupied = willEat ? snake : Array(snake.dropLast())
        guard !occupied.contains(newHead) else {
            endGame()
            return
        }

        snake.insert(newHead, at: 0)

        if willEat {
            score += 1
            spawnFood()
            scheduleTimer() // re-arm at the (slightly faster) new interval
        } else {
            snake.removeLast()
        }
    }

    private func endGame() {
        stopTimer()
        gameState = .gameOver

        if score > highScore {
            highScore = score
            UserDefaults.standard.set(highScore, forKey: highScoreKey)
        }
        let played = UserDefaults.standard.integer(forKey: gamesPlayedKey) + 1
        UserDefaults.standard.set(played, forKey: gamesPlayedKey)
    }

    // MARK: - Setup Helpers

    private func resetBoard() {
        let midRow = Self.rows / 2
        snake = [
            SnakePosition(row: midRow, col: 4),
            SnakePosition(row: midRow, col: 3),
            SnakePosition(row: midRow, col: 2)
        ]
        direction = .right
        pendingDirection = nil
        spawnFood()
    }

    private func spawnFood() {
        var open: [SnakePosition] = []
        for row in 0..<Self.rows {
            for col in 0..<Self.cols {
                let pos = SnakePosition(row: row, col: col)
                if !snake.contains(pos) {
                    open.append(pos)
                }
            }
        }
        if let pos = open.randomElement() {
            food = pos
        }
    }

    // MARK: - Timer

    private var tickInterval: TimeInterval {
        max(minTickInterval, baseTickInterval - Double(score) * speedupPerFood)
    }

    private func scheduleTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: tickInterval, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
