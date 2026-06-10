//
//  MinesweeperGameLogic.swift
//  SwiftUI2048
//
//  Game state and logic for Minesweeper.
//

import Foundation
import SwiftUI

// MARK: - Types

struct MineCell: Equatable, Sendable {
    var isMine = false
    var isRevealed = false
    var isFlagged = false
    var adjacentMines = 0
}

enum MinesweeperResult: Equatable, Sendable {
    case playing
    case won
    case lost
}

// MARK: - Game Logic

@Observable
final class MinesweeperGameLogic {

    // MARK: - State

    private(set) var board: [[MineCell]] = []
    private(set) var result: MinesweeperResult = .playing
    private(set) var flagCount: Int = 0
    private(set) var elapsedSeconds: Int = 0
    private(set) var bestTime: Int = 0 // 0 = no best yet
    var isFlagMode: Bool = false

    var difficulty: GameDifficulty = .easy {
        didSet {
            guard difficulty != oldValue else { return }
            newGame()
        }
    }

    private var minesPlaced = false
    private var timer: Timer?

    // MARK: - Configuration

    var rows: Int {
        switch difficulty {
        case .easy:   return 9
        case .medium: return 11
        case .hard:   return 13
        }
    }

    var cols: Int { rows }

    var mineCount: Int {
        switch difficulty {
        case .easy:   return 10
        case .medium: return 20
        case .hard:   return 32
        }
    }

    var minesRemaining: Int { mineCount - flagCount }

    // MARK: - Persistence

    private let gamesWonKey = "MinesweeperGamesWon"
    private let gamesPlayedKey = "MinesweeperGamesPlayed"

    private var bestTimeKey: String { "MinesweeperBestTime\(difficulty.rawValue)" }

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "MinesweeperGamesPlayed")
    }

    static var gamesWon: Int {
        UserDefaults.standard.integer(forKey: "MinesweeperGamesWon")
    }

    // MARK: - Initialization

    init() {
        newGame()
    }

    deinit {
        timer?.invalidate()
    }

    // MARK: - Game Control

    func newGame() {
        stopTimer()
        board = Array(
            repeating: Array(repeating: MineCell(), count: cols),
            count: rows
        )
        result = .playing
        flagCount = 0
        elapsedSeconds = 0
        minesPlaced = false
        bestTime = UserDefaults.standard.integer(forKey: bestTimeKey)
    }

    /// Stops the clock when the view disappears so the timer doesn't
    /// outlive the screen.
    func pauseTimer() {
        stopTimer()
    }

    func resumeTimerIfNeeded() {
        guard result == .playing, minesPlaced, timer == nil else { return }
        startTimer()
    }

    func tapCell(row: Int, col: Int) {
        guard result == .playing, isValid(row: row, col: col) else { return }

        if isFlagMode && board[row][col].isRevealed == false {
            toggleFlag(row: row, col: col)
        } else {
            reveal(row: row, col: col)
        }
    }

    func toggleFlag(row: Int, col: Int) {
        guard result == .playing, isValid(row: row, col: col) else { return }
        guard !board[row][col].isRevealed else { return }

        board[row][col].isFlagged.toggle()
        flagCount += board[row][col].isFlagged ? 1 : -1
    }

    func reveal(row: Int, col: Int) {
        guard result == .playing, isValid(row: row, col: col) else { return }
        guard !board[row][col].isRevealed, !board[row][col].isFlagged else { return }

        if !minesPlaced {
            placeMines(safeRow: row, safeCol: col)
            minesPlaced = true
            startTimer()
        }

        if board[row][col].isMine {
            lose()
            return
        }

        floodReveal(fromRow: row, col: col)
        checkWin()
    }

    // MARK: - Board Setup

    /// Mines are placed on first reveal, never on or next to the first tap.
    private func placeMines(safeRow: Int, safeCol: Int) {
        var candidates: [(Int, Int)] = []
        for r in 0..<rows {
            for c in 0..<cols {
                if abs(r - safeRow) <= 1 && abs(c - safeCol) <= 1 { continue }
                candidates.append((r, c))
            }
        }
        candidates.shuffle()

        for (r, c) in candidates.prefix(mineCount) {
            board[r][c].isMine = true
        }

        for r in 0..<rows {
            for c in 0..<cols {
                board[r][c].adjacentMines = neighbors(of: r, c).filter { board[$0.0][$0.1].isMine }.count
            }
        }
    }

    private func floodReveal(fromRow row: Int, col: Int) {
        var queue: [(Int, Int)] = [(row, col)]

        while !queue.isEmpty {
            let (r, c) = queue.removeFirst()
            guard !board[r][c].isRevealed, !board[r][c].isMine else { continue }

            board[r][c].isRevealed = true
            if board[r][c].isFlagged {
                board[r][c].isFlagged = false
                flagCount -= 1
            }

            if board[r][c].adjacentMines == 0 {
                for (nr, nc) in neighbors(of: r, c) where !board[nr][nc].isRevealed {
                    queue.append((nr, nc))
                }
            }
        }
    }

    // MARK: - Outcomes

    private func lose() {
        stopTimer()
        result = .lost

        for r in 0..<rows {
            for c in 0..<cols where board[r][c].isMine {
                board[r][c].isRevealed = true
            }
        }

        recordGamePlayed(won: false)
    }

    private func checkWin() {
        for r in 0..<rows {
            for c in 0..<cols {
                if !board[r][c].isMine && !board[r][c].isRevealed {
                    return
                }
            }
        }

        stopTimer()
        result = .won

        // Auto-flag remaining mines for a tidy final board
        for r in 0..<rows {
            for c in 0..<cols where board[r][c].isMine && !board[r][c].isFlagged {
                board[r][c].isFlagged = true
                flagCount += 1
            }
        }

        if bestTime == 0 || elapsedSeconds < bestTime {
            bestTime = elapsedSeconds
            UserDefaults.standard.set(bestTime, forKey: bestTimeKey)
        }

        recordGamePlayed(won: true)
    }

    private func recordGamePlayed(won: Bool) {
        let played = UserDefaults.standard.integer(forKey: gamesPlayedKey) + 1
        UserDefaults.standard.set(played, forKey: gamesPlayedKey)
        if won {
            let wins = UserDefaults.standard.integer(forKey: gamesWonKey) + 1
            UserDefaults.standard.set(wins, forKey: gamesWonKey)
        }
    }

    // MARK: - Helpers

    private func isValid(row: Int, col: Int) -> Bool {
        (0..<rows).contains(row) && (0..<cols).contains(col)
    }

    private func neighbors(of row: Int, _ col: Int) -> [(Int, Int)] {
        var result: [(Int, Int)] = []
        for dr in -1...1 {
            for dc in -1...1 where !(dr == 0 && dc == 0) {
                let nr = row + dr
                let nc = col + dc
                if isValid(row: nr, col: nc) {
                    result.append((nr, nc))
                }
            }
        }
        return result
    }

    // MARK: - Timer

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            self?.elapsedSeconds += 1
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
}
