//
//  ConnectFourGameLogic.swift
//  SwiftUI2048
//
//  Game logic for Connect Four with AI opponent.
//

import Foundation
import SwiftUI

// MARK: - Types

enum ConnectFourPlayer: Int, Codable {
    case none = 0
    case red = 1    // Human
    case yellow = 2 // AI

    var color: Color {
        switch self {
        case .none: return .clear
        case .red: return Color(red: 0.90, green: 0.22, blue: 0.27)    // #E63946
        case .yellow: return Color(red: 1.0, green: 0.82, blue: 0.40)  // #FFD166
        }
    }

    var name: String {
        switch self {
        case .none: return ""
        case .red: return "You"
        case .yellow: return "AI"
        }
    }

    var opponent: ConnectFourPlayer {
        switch self {
        case .red: return .yellow
        case .yellow: return .red
        case .none: return .none
        }
    }
}

enum ConnectFourResult: Equatable {
    case playing
    case won(ConnectFourPlayer)
    case draw
}

enum ConnectFourDifficulty: String, CaseIterable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
}

// MARK: - Game Logic

final class ConnectFourGameLogic: ObservableObject {

    // MARK: - Constants

    static let rows = 6
    static let cols = 7

    // MARK: - Published State

    @Published private(set) var board: [[ConnectFourPlayer]] = Array(
        repeating: Array(repeating: .none, count: cols),
        count: rows
    )
    @Published private(set) var currentPlayer: ConnectFourPlayer = .red
    @Published private(set) var gameResult: ConnectFourResult = .playing
    @Published private(set) var winningCells: [(row: Int, col: Int)] = []
    @Published private(set) var lastDropColumn: Int? = nil
    @Published private(set) var playerWins: Int = 0
    @Published private(set) var aiWins: Int = 0
    @Published var difficulty: ConnectFourDifficulty = .medium

    // MARK: - Persistence Keys

    private let playerWinsKey = "ConnectFourPlayerWins"
    private let aiWinsKey = "ConnectFourAIWins"
    private let gamesPlayedKey = "ConnectFourGamesPlayed"

    // MARK: - Initialization

    init() {
        playerWins = UserDefaults.standard.integer(forKey: playerWinsKey)
        aiWins = UserDefaults.standard.integer(forKey: aiWinsKey)
    }

    // MARK: - Public Methods

    func dropDisc(in column: Int) {
        guard gameResult == .playing else { return }
        guard currentPlayer == .red else { return }
        guard column >= 0 && column < Self.cols else { return }
        guard canDrop(in: column) else { return }

        // Find the lowest empty row in this column
        let row = lowestEmptyRow(in: column)
        guard row >= 0 else { return }

        // Place the disc
        board[row][column] = .red
        lastDropColumn = column

        if checkGameEnd() {
            return
        }

        currentPlayer = .yellow

        // AI move after delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.makeAIMove()
        }
    }

    func canDrop(in column: Int) -> Bool {
        board[0][column] == .none
    }

    func newGame() {
        board = Array(repeating: Array(repeating: .none, count: Self.cols), count: Self.rows)
        currentPlayer = .red
        gameResult = .playing
        winningCells = []
        lastDropColumn = nil
    }

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "ConnectFourGamesPlayed")
    }

    // MARK: - Private Methods

    private func lowestEmptyRow(in column: Int) -> Int {
        for row in stride(from: Self.rows - 1, through: 0, by: -1) {
            if board[row][column] == .none {
                return row
            }
        }
        return -1
    }

    private func makeAIMove() {
        guard gameResult == .playing else { return }
        guard currentPlayer == .yellow else { return }

        let column: Int
        switch difficulty {
        case .easy:
            column = findRandomMove()
        case .medium:
            column = findMediumMove()
        case .hard:
            column = findBestMove()
        }

        guard column >= 0 else { return }
        let row = lowestEmptyRow(in: column)
        guard row >= 0 else { return }

        board[row][column] = .yellow
        lastDropColumn = column

        if !checkGameEnd() {
            currentPlayer = .red
        }
    }

    // MARK: - AI Strategies

    private func findRandomMove() -> Int {
        let validColumns = (0..<Self.cols).filter { canDrop(in: $0) }
        return validColumns.randomElement() ?? -1
    }

    private func findMediumMove() -> Int {
        // 1. Win if possible
        if let winCol = findWinningColumn(for: .yellow) {
            return winCol
        }
        // 2. Block opponent's win
        if let blockCol = findWinningColumn(for: .red) {
            return blockCol
        }
        // 3. Prefer center columns
        let centerOrder = [3, 2, 4, 1, 5, 0, 6]
        for col in centerOrder {
            if canDrop(in: col) {
                return col
            }
        }
        return findRandomMove()
    }

    private func findBestMove() -> Int {
        // Minimax with alpha-beta pruning
        var bestScore = Int.min
        var bestCol = 3

        for col in 0..<Self.cols {
            if canDrop(in: col) {
                let row = lowestEmptyRow(in: col)
                var testBoard = board
                testBoard[row][col] = .yellow

                let score = minimax(board: testBoard, depth: 6, alpha: Int.min, beta: Int.max, isMaximizing: false)

                if score > bestScore {
                    bestScore = score
                    bestCol = col
                }
            }
        }

        return bestCol
    }

    private func minimax(board: [[ConnectFourPlayer]], depth: Int, alpha: Int, beta: Int, isMaximizing: Bool) -> Int {
        // Check terminal states
        if let winner = checkWinner(in: board) {
            return winner == .yellow ? 10000 + depth : -10000 - depth
        }
        if isBoardFull(board) {
            return 0
        }
        if depth == 0 {
            return evaluateBoard(board)
        }

        var alpha = alpha
        var beta = beta

        if isMaximizing {
            var maxScore = Int.min
            for col in 0..<Self.cols {
                if board[0][col] == .none {
                    let row = lowestEmptyRowIn(board: board, column: col)
                    var newBoard = board
                    newBoard[row][col] = .yellow
                    let score = minimax(board: newBoard, depth: depth - 1, alpha: alpha, beta: beta, isMaximizing: false)
                    maxScore = max(maxScore, score)
                    alpha = max(alpha, score)
                    if beta <= alpha { break }
                }
            }
            return maxScore
        } else {
            var minScore = Int.max
            for col in 0..<Self.cols {
                if board[0][col] == .none {
                    let row = lowestEmptyRowIn(board: board, column: col)
                    var newBoard = board
                    newBoard[row][col] = .red
                    let score = minimax(board: newBoard, depth: depth - 1, alpha: alpha, beta: beta, isMaximizing: true)
                    minScore = min(minScore, score)
                    beta = min(beta, score)
                    if beta <= alpha { break }
                }
            }
            return minScore
        }
    }

    private func lowestEmptyRowIn(board: [[ConnectFourPlayer]], column: Int) -> Int {
        for row in stride(from: Self.rows - 1, through: 0, by: -1) {
            if board[row][column] == .none {
                return row
            }
        }
        return -1
    }

    private func evaluateBoard(_ board: [[ConnectFourPlayer]]) -> Int {
        var score = 0

        // Center column preference
        let centerCol = Self.cols / 2
        for row in 0..<Self.rows {
            if board[row][centerCol] == .yellow {
                score += 3
            } else if board[row][centerCol] == .red {
                score -= 3
            }
        }

        // Evaluate all windows of 4
        score += evaluateWindows(board: board, player: .yellow)
        score -= evaluateWindows(board: board, player: .red)

        return score
    }

    private func evaluateWindows(board: [[ConnectFourPlayer]], player: ConnectFourPlayer) -> Int {
        var score = 0
        let opponent = player.opponent

        // Horizontal windows
        for row in 0..<Self.rows {
            for col in 0..<(Self.cols - 3) {
                let window = [board[row][col], board[row][col+1], board[row][col+2], board[row][col+3]]
                score += evaluateWindow(window, player: player, opponent: opponent)
            }
        }

        // Vertical windows
        for col in 0..<Self.cols {
            for row in 0..<(Self.rows - 3) {
                let window = [board[row][col], board[row+1][col], board[row+2][col], board[row+3][col]]
                score += evaluateWindow(window, player: player, opponent: opponent)
            }
        }

        // Diagonal (positive slope)
        for row in 0..<(Self.rows - 3) {
            for col in 0..<(Self.cols - 3) {
                let window = [board[row][col], board[row+1][col+1], board[row+2][col+2], board[row+3][col+3]]
                score += evaluateWindow(window, player: player, opponent: opponent)
            }
        }

        // Diagonal (negative slope)
        for row in 3..<Self.rows {
            for col in 0..<(Self.cols - 3) {
                let window = [board[row][col], board[row-1][col+1], board[row-2][col+2], board[row-3][col+3]]
                score += evaluateWindow(window, player: player, opponent: opponent)
            }
        }

        return score
    }

    private func evaluateWindow(_ window: [ConnectFourPlayer], player: ConnectFourPlayer, opponent: ConnectFourPlayer) -> Int {
        let playerCount = window.filter { $0 == player }.count
        let emptyCount = window.filter { $0 == .none }.count
        let opponentCount = window.filter { $0 == opponent }.count

        if playerCount == 4 {
            return 100
        } else if playerCount == 3 && emptyCount == 1 {
            return 5
        } else if playerCount == 2 && emptyCount == 2 {
            return 2
        }

        if opponentCount == 3 && emptyCount == 1 {
            return -4  // Block opponent threats
        }

        return 0
    }

    private func findWinningColumn(for player: ConnectFourPlayer) -> Int? {
        for col in 0..<Self.cols {
            if canDrop(in: col) {
                let row = lowestEmptyRow(in: col)
                var testBoard = board
                testBoard[row][col] = player
                if checkWinner(in: testBoard) == player {
                    return col
                }
            }
        }
        return nil
    }

    // MARK: - Game State

    private func checkGameEnd() -> Bool {
        if let winner = checkWinner(in: board) {
            gameResult = .won(winner)
            findWinningCells()
            updateScores(winner: winner)
            return true
        }

        if isBoardFull(board) {
            gameResult = .draw
            incrementGamesPlayed()
            return true
        }

        return false
    }

    private func checkWinner(in board: [[ConnectFourPlayer]]) -> ConnectFourPlayer? {
        // Horizontal
        for row in 0..<Self.rows {
            for col in 0..<(Self.cols - 3) {
                let player = board[row][col]
                if player != .none &&
                   player == board[row][col+1] &&
                   player == board[row][col+2] &&
                   player == board[row][col+3] {
                    return player
                }
            }
        }

        // Vertical
        for col in 0..<Self.cols {
            for row in 0..<(Self.rows - 3) {
                let player = board[row][col]
                if player != .none &&
                   player == board[row+1][col] &&
                   player == board[row+2][col] &&
                   player == board[row+3][col] {
                    return player
                }
            }
        }

        // Diagonal (positive slope)
        for row in 0..<(Self.rows - 3) {
            for col in 0..<(Self.cols - 3) {
                let player = board[row][col]
                if player != .none &&
                   player == board[row+1][col+1] &&
                   player == board[row+2][col+2] &&
                   player == board[row+3][col+3] {
                    return player
                }
            }
        }

        // Diagonal (negative slope)
        for row in 3..<Self.rows {
            for col in 0..<(Self.cols - 3) {
                let player = board[row][col]
                if player != .none &&
                   player == board[row-1][col+1] &&
                   player == board[row-2][col+2] &&
                   player == board[row-3][col+3] {
                    return player
                }
            }
        }

        return nil
    }

    private func findWinningCells() {
        // Horizontal
        for row in 0..<Self.rows {
            for col in 0..<(Self.cols - 3) {
                let player = board[row][col]
                if player != .none &&
                   player == board[row][col+1] &&
                   player == board[row][col+2] &&
                   player == board[row][col+3] {
                    winningCells = [(row, col), (row, col+1), (row, col+2), (row, col+3)]
                    return
                }
            }
        }

        // Vertical
        for col in 0..<Self.cols {
            for row in 0..<(Self.rows - 3) {
                let player = board[row][col]
                if player != .none &&
                   player == board[row+1][col] &&
                   player == board[row+2][col] &&
                   player == board[row+3][col] {
                    winningCells = [(row, col), (row+1, col), (row+2, col), (row+3, col)]
                    return
                }
            }
        }

        // Diagonal (positive slope)
        for row in 0..<(Self.rows - 3) {
            for col in 0..<(Self.cols - 3) {
                let player = board[row][col]
                if player != .none &&
                   player == board[row+1][col+1] &&
                   player == board[row+2][col+2] &&
                   player == board[row+3][col+3] {
                    winningCells = [(row, col), (row+1, col+1), (row+2, col+2), (row+3, col+3)]
                    return
                }
            }
        }

        // Diagonal (negative slope)
        for row in 3..<Self.rows {
            for col in 0..<(Self.cols - 3) {
                let player = board[row][col]
                if player != .none &&
                   player == board[row-1][col+1] &&
                   player == board[row-2][col+2] &&
                   player == board[row-3][col+3] {
                    winningCells = [(row, col), (row-1, col+1), (row-2, col+2), (row-3, col+3)]
                    return
                }
            }
        }
    }

    private func isBoardFull(_ board: [[ConnectFourPlayer]]) -> Bool {
        for col in 0..<Self.cols {
            if board[0][col] == .none {
                return false
            }
        }
        return true
    }

    // MARK: - Score Management

    private func updateScores(winner: ConnectFourPlayer) {
        if winner == .red {
            playerWins += 1
            UserDefaults.standard.set(playerWins, forKey: playerWinsKey)
        } else {
            aiWins += 1
            UserDefaults.standard.set(aiWins, forKey: aiWinsKey)
        }
        incrementGamesPlayed()
    }

    private func incrementGamesPlayed() {
        let current = UserDefaults.standard.integer(forKey: gamesPlayedKey)
        UserDefaults.standard.set(current + 1, forKey: gamesPlayedKey)
    }
}
