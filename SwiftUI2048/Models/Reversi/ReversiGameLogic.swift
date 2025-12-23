//
//  ReversiGameLogic.swift
//  SwiftUI2048
//
//  Game logic for Reversi (Othello) with AI opponent.
//

import Foundation
import SwiftUI

// MARK: - Types

enum ReversiPlayer: Int, Codable {
    case none = 0
    case black = 1  // Human
    case white = 2  // AI

    var color: Color {
        switch self {
        case .none: return .clear
        case .black: return Color(red: 0.10, green: 0.10, blue: 0.10)
        case .white: return Color(red: 0.96, green: 0.96, blue: 0.96)
        }
    }

    var name: String {
        switch self {
        case .none: return ""
        case .black: return "Black"
        case .white: return "White"
        }
    }

    var opponent: ReversiPlayer {
        switch self {
        case .black: return .white
        case .white: return .black
        case .none: return .none
        }
    }
}

enum ReversiResult: Equatable {
    case playing
    case won(ReversiPlayer)
    case draw
}

enum ReversiDifficulty: String, CaseIterable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
}

struct ReversiMove: Equatable {
    let row: Int
    let col: Int
}

// MARK: - Game Logic

final class ReversiGameLogic: ObservableObject {

    // MARK: - Constants

    static let size = 8

    // Direction vectors for checking flips
    private static let directions: [(Int, Int)] = [
        (-1, -1), (-1, 0), (-1, 1),
        (0, -1),          (0, 1),
        (1, -1),  (1, 0),  (1, 1)
    ]

    // MARK: - Published State

    @Published private(set) var board: [[ReversiPlayer]] = Array(
        repeating: Array(repeating: .none, count: size),
        count: size
    )
    @Published private(set) var currentPlayer: ReversiPlayer = .black
    @Published private(set) var gameResult: ReversiResult = .playing
    @Published private(set) var blackCount: Int = 2
    @Published private(set) var whiteCount: Int = 2
    @Published private(set) var validMoves: [ReversiMove] = []
    @Published private(set) var lastMove: ReversiMove? = nil
    @Published private(set) var playerWins: Int = 0
    @Published private(set) var aiWins: Int = 0
    @Published var difficulty: ReversiDifficulty = .medium
    @Published var showValidMoves: Bool = true

    // MARK: - Persistence Keys

    private let playerWinsKey = "ReversiPlayerWins"
    private let aiWinsKey = "ReversiAIWins"
    private let gamesPlayedKey = "ReversiGamesPlayed"

    // MARK: - Initialization

    init() {
        playerWins = UserDefaults.standard.integer(forKey: playerWinsKey)
        aiWins = UserDefaults.standard.integer(forKey: aiWinsKey)
        setupInitialBoard()
    }

    private func setupInitialBoard() {
        board = Array(repeating: Array(repeating: .none, count: Self.size), count: Self.size)
        // Initial 4 discs in center
        let mid = Self.size / 2
        board[mid - 1][mid - 1] = .white
        board[mid - 1][mid] = .black
        board[mid][mid - 1] = .black
        board[mid][mid] = .white
        updateCounts()
        updateValidMoves()
    }

    // MARK: - Public Methods

    func makeMove(row: Int, col: Int) {
        guard gameResult == .playing else { return }
        guard currentPlayer == .black else { return }

        let move = ReversiMove(row: row, col: col)
        guard validMoves.contains(move) else { return }

        executeMove(move, player: .black)

        if checkGameEnd() { return }

        // Switch turns and handle passes
        switchTurn()
    }

    func newGame() {
        setupInitialBoard()
        currentPlayer = .black
        gameResult = .playing
        lastMove = nil
    }

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "ReversiGamesPlayed")
    }

    // MARK: - Move Execution

    private func executeMove(_ move: ReversiMove, player: ReversiPlayer) {
        board[move.row][move.col] = player
        lastMove = move

        // Flip discs in all valid directions
        for direction in Self.directions {
            let discsToFlip = getDiscsToFlip(from: move, direction: direction, player: player)
            for disc in discsToFlip {
                board[disc.row][disc.col] = player
            }
        }

        updateCounts()
    }

    private func getDiscsToFlip(from move: ReversiMove, direction: (Int, Int), player: ReversiPlayer) -> [ReversiMove] {
        var discsToFlip: [ReversiMove] = []
        var row = move.row + direction.0
        var col = move.col + direction.1

        while row >= 0 && row < Self.size && col >= 0 && col < Self.size {
            let cell = board[row][col]
            if cell == player.opponent {
                discsToFlip.append(ReversiMove(row: row, col: col))
            } else if cell == player {
                return discsToFlip
            } else {
                return []
            }
            row += direction.0
            col += direction.1
        }

        return []
    }

    // MARK: - Turn Management

    private func switchTurn() {
        currentPlayer = currentPlayer.opponent
        updateValidMoves()

        if validMoves.isEmpty {
            // Current player must pass
            currentPlayer = currentPlayer.opponent
            updateValidMoves()

            if validMoves.isEmpty {
                // Neither player can move - game over
                endGame()
                return
            }
        }

        // AI's turn
        if currentPlayer == .white && gameResult == .playing {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.makeAIMove()
            }
        }
    }

    private func makeAIMove() {
        guard gameResult == .playing else { return }
        guard currentPlayer == .white else { return }
        guard !validMoves.isEmpty else { return }

        let move: ReversiMove
        switch difficulty {
        case .easy:
            move = validMoves.randomElement()!
        case .medium:
            move = findGreedyMove()
        case .hard:
            move = findBestMove()
        }

        executeMove(move, player: .white)

        if !checkGameEnd() {
            switchTurn()
        }
    }

    // MARK: - AI Strategies

    private func findGreedyMove() -> ReversiMove {
        // Pick move that maximizes flips
        var bestMove = validMoves[0]
        var bestFlips = 0

        for move in validMoves {
            let flips = countFlips(for: move, player: .white)
            if flips > bestFlips {
                bestFlips = flips
                bestMove = move
            }
        }

        return bestMove
    }

    private func countFlips(for move: ReversiMove, player: ReversiPlayer) -> Int {
        var total = 0
        for direction in Self.directions {
            total += getDiscsToFlip(from: move, direction: direction, player: player).count
        }
        return total
    }

    private func findBestMove() -> ReversiMove {
        var bestScore = Int.min
        var bestMove = validMoves[0]

        for move in validMoves {
            var testBoard = board
            testBoard[move.row][move.col] = .white
            for direction in Self.directions {
                for disc in getDiscsToFlip(from: move, direction: direction, player: .white) {
                    testBoard[disc.row][disc.col] = .white
                }
            }

            let score = minimax(board: testBoard, depth: 5, alpha: Int.min, beta: Int.max, isMaximizing: false)

            if score > bestScore {
                bestScore = score
                bestMove = move
            }
        }

        return bestMove
    }

    private func minimax(board: [[ReversiPlayer]], depth: Int, alpha: Int, beta: Int, isMaximizing: Bool) -> Int {
        let player: ReversiPlayer = isMaximizing ? .white : .black
        let moves = getValidMoves(for: player, board: board)

        if depth == 0 || moves.isEmpty {
            return evaluateBoard(board)
        }

        var alpha = alpha
        var beta = beta

        if isMaximizing {
            var maxScore = Int.min
            for move in moves {
                var newBoard = board
                newBoard[move.row][move.col] = .white
                for direction in Self.directions {
                    for disc in getDiscsToFlipOn(board: board, from: move, direction: direction, player: .white) {
                        newBoard[disc.row][disc.col] = .white
                    }
                }
                let score = minimax(board: newBoard, depth: depth - 1, alpha: alpha, beta: beta, isMaximizing: false)
                maxScore = max(maxScore, score)
                alpha = max(alpha, score)
                if beta <= alpha { break }
            }
            return maxScore
        } else {
            var minScore = Int.max
            for move in moves {
                var newBoard = board
                newBoard[move.row][move.col] = .black
                for direction in Self.directions {
                    for disc in getDiscsToFlipOn(board: board, from: move, direction: direction, player: .black) {
                        newBoard[disc.row][disc.col] = .black
                    }
                }
                let score = minimax(board: newBoard, depth: depth - 1, alpha: alpha, beta: beta, isMaximizing: true)
                minScore = min(minScore, score)
                beta = min(beta, score)
                if beta <= alpha { break }
            }
            return minScore
        }
    }

    private func getDiscsToFlipOn(board: [[ReversiPlayer]], from move: ReversiMove, direction: (Int, Int), player: ReversiPlayer) -> [ReversiMove] {
        var discs: [ReversiMove] = []
        var row = move.row + direction.0
        var col = move.col + direction.1

        while row >= 0 && row < Self.size && col >= 0 && col < Self.size {
            let cell = board[row][col]
            if cell == player.opponent {
                discs.append(ReversiMove(row: row, col: col))
            } else if cell == player {
                return discs
            } else {
                return []
            }
            row += direction.0
            col += direction.1
        }

        return []
    }

    private func evaluateBoard(_ board: [[ReversiPlayer]]) -> Int {
        var score = 0

        // Position weights (corners are valuable, X-squares are bad)
        let weights: [[Int]] = [
            [100, -20, 10, 5, 5, 10, -20, 100],
            [-20, -50, -2, -2, -2, -2, -50, -20],
            [10, -2, 1, 1, 1, 1, -2, 10],
            [5, -2, 1, 0, 0, 1, -2, 5],
            [5, -2, 1, 0, 0, 1, -2, 5],
            [10, -2, 1, 1, 1, 1, -2, 10],
            [-20, -50, -2, -2, -2, -2, -50, -20],
            [100, -20, 10, 5, 5, 10, -20, 100]
        ]

        for row in 0..<Self.size {
            for col in 0..<Self.size {
                if board[row][col] == .white {
                    score += weights[row][col]
                } else if board[row][col] == .black {
                    score -= weights[row][col]
                }
            }
        }

        // Mobility (number of moves available)
        let whiteMoves = getValidMoves(for: .white, board: board).count
        let blackMoves = getValidMoves(for: .black, board: board).count
        score += (whiteMoves - blackMoves) * 5

        return score
    }

    // MARK: - Valid Moves

    private func updateValidMoves() {
        validMoves = getValidMoves(for: currentPlayer, board: board)
    }

    private func getValidMoves(for player: ReversiPlayer, board: [[ReversiPlayer]]) -> [ReversiMove] {
        var moves: [ReversiMove] = []

        for row in 0..<Self.size {
            for col in 0..<Self.size {
                if board[row][col] == .none {
                    let move = ReversiMove(row: row, col: col)
                    if isValidMove(move, for: player, board: board) {
                        moves.append(move)
                    }
                }
            }
        }

        return moves
    }

    private func isValidMove(_ move: ReversiMove, for player: ReversiPlayer, board: [[ReversiPlayer]]) -> Bool {
        for direction in Self.directions {
            if !getDiscsToFlipOn(board: board, from: move, direction: direction, player: player).isEmpty {
                return true
            }
        }
        return false
    }

    func isValidMoveForCurrentPlayer(row: Int, col: Int) -> Bool {
        validMoves.contains(ReversiMove(row: row, col: col))
    }

    // MARK: - Game State

    private func updateCounts() {
        var black = 0
        var white = 0
        for row in board {
            for cell in row {
                if cell == .black { black += 1 }
                else if cell == .white { white += 1 }
            }
        }
        blackCount = black
        whiteCount = white
    }

    private func checkGameEnd() -> Bool {
        // Check if board is full
        let total = blackCount + whiteCount
        if total == Self.size * Self.size {
            endGame()
            return true
        }
        return false
    }

    private func endGame() {
        if blackCount > whiteCount {
            gameResult = .won(.black)
            playerWins += 1
            UserDefaults.standard.set(playerWins, forKey: playerWinsKey)
        } else if whiteCount > blackCount {
            gameResult = .won(.white)
            aiWins += 1
            UserDefaults.standard.set(aiWins, forKey: aiWinsKey)
        } else {
            gameResult = .draw
        }
        incrementGamesPlayed()
    }

    private func incrementGamesPlayed() {
        let current = UserDefaults.standard.integer(forKey: gamesPlayedKey)
        UserDefaults.standard.set(current + 1, forKey: gamesPlayedKey)
    }
}
