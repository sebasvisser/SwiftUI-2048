//
//  TicTacToeGameLogic.swift
//  SwiftUI2048
//
//  Game logic for Tic-Tac-Toe with AI opponent.
//

// TODO: [Compass] Replace hardcoded Player colors with Color.Compass.* tokens
// TODO: [Compass] Player .x cyan -> Color.Compass.terracotta (Mediterranean warm player)
// TODO: [Compass] Player .o pink -> Color.Compass.coral (Mediterranean accent opponent)

import Foundation
import SwiftUI

enum Player: String {
    case x = "X"
    case o = "O"
    case none = ""

    var color: Color {
        switch self {
        case .x: return Color(red: 0.53, green: 0.81, blue: 0.92) // Cyan — TODO: [Compass] -> Color.Compass.terracotta (warm Mediterranean player)
        case .o: return Color(red: 0.91, green: 0.12, blue: 0.39) // Pink — TODO: [Compass] -> Color.Compass.coral (Mediterranean accent opponent)
        case .none: return .clear
        }
    }
}

enum GameResult: Equatable {
    case playing
    case won(Player)
    case draw
}

final class TicTacToeGameLogic: ObservableObject {

    // MARK: - Published State

    @Published private(set) var board: [[Player]] = Array(repeating: Array(repeating: .none, count: 3), count: 3)
    @Published private(set) var currentPlayer: Player = .x
    @Published private(set) var gameResult: GameResult = .playing
    @Published private(set) var winningLine: [(row: Int, col: Int)]? = nil
    @Published private(set) var playerScore: Int = 0
    @Published private(set) var aiScore: Int = 0

    // MARK: - Private State

    private let playerScoreKey = "TicTacToePlayerScore"
    private let aiScoreKey = "TicTacToeAIScore"
    private let gamesPlayedKey = "TicTacToeGamesPlayed"

    // MARK: - Initialization

    init() {
        playerScore = UserDefaults.standard.integer(forKey: playerScoreKey)
        aiScore = UserDefaults.standard.integer(forKey: aiScoreKey)
    }

    // MARK: - Public Methods

    func makeMove(row: Int, col: Int) {
        guard gameResult == .playing else { return }
        guard board[row][col] == .none else { return }
        guard currentPlayer == .x else { return } // Player is always X

        // Player move
        var updatedBoard = board
        updatedBoard[row][col] = .x
        board = updatedBoard

        if checkGameEnd() {
            return
        }

        currentPlayer = .o

        // AI move after a short delay
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.makeAIMove()
        }
    }

    func newGame() {
        board = Array(repeating: Array(repeating: .none, count: 3), count: 3)
        currentPlayer = .x
        gameResult = .playing
        winningLine = nil
    }

    // MARK: - AI Logic

    private func makeAIMove() {
        guard gameResult == .playing else { return }
        guard currentPlayer == .o else { return }

        // Try to find the best move using minimax-like strategy
        if let move = findBestMove() {
            var updatedBoard = board
            updatedBoard[move.row][move.col] = .o
            board = updatedBoard

            if !checkGameEnd() {
                currentPlayer = .x
            }
        }
    }

    private func findBestMove() -> (row: Int, col: Int)? {
        // 1. Check if AI can win
        if let winMove = findWinningMove(for: .o) {
            return winMove
        }

        // 2. Block player from winning
        if let blockMove = findWinningMove(for: .x) {
            return blockMove
        }

        // 3. Take center if available
        if board[1][1] == .none {
            return (1, 1)
        }

        // 4. Take a corner
        let corners = [(0, 0), (0, 2), (2, 0), (2, 2)]
        let availableCorners = corners.filter { board[$0.0][$0.1] == .none }
        if let corner = availableCorners.randomElement() {
            return (corner.0, corner.1)
        }

        // 5. Take any available edge
        let edges = [(0, 1), (1, 0), (1, 2), (2, 1)]
        let availableEdges = edges.filter { board[$0.0][$0.1] == .none }
        if let edge = availableEdges.randomElement() {
            return (edge.0, edge.1)
        }

        return nil
    }

    private func findWinningMove(for player: Player) -> (row: Int, col: Int)? {
        for row in 0..<3 {
            for col in 0..<3 {
                if board[row][col] == .none {
                    // Try this move
                    var testBoard = board
                    testBoard[row][col] = player
                    if checkWinner(in: testBoard) == player {
                        return (row, col)
                    }
                }
            }
        }
        return nil
    }

    // MARK: - Game State Checking

    private func checkGameEnd() -> Bool {
        if let winner = checkWinner(in: board) {
            gameResult = .won(winner)
            findWinningLine()
            updateScores(winner: winner)
            return true
        }

        // Check for draw
        let hasEmptyCell = board.flatMap { $0 }.contains(.none)
        if !hasEmptyCell {
            gameResult = .draw
            incrementGamesPlayed()
            return true
        }

        return false
    }

    private func checkWinner(in board: [[Player]]) -> Player? {
        // Check rows
        for row in 0..<3 {
            if board[row][0] != .none &&
               board[row][0] == board[row][1] &&
               board[row][1] == board[row][2] {
                return board[row][0]
            }
        }

        // Check columns
        for col in 0..<3 {
            if board[0][col] != .none &&
               board[0][col] == board[1][col] &&
               board[1][col] == board[2][col] {
                return board[0][col]
            }
        }

        // Check diagonals
        if board[0][0] != .none &&
           board[0][0] == board[1][1] &&
           board[1][1] == board[2][2] {
            return board[0][0]
        }

        if board[0][2] != .none &&
           board[0][2] == board[1][1] &&
           board[1][1] == board[2][0] {
            return board[0][2]
        }

        return nil
    }

    private func findWinningLine() {
        // Check rows
        for row in 0..<3 {
            if board[row][0] != .none &&
               board[row][0] == board[row][1] &&
               board[row][1] == board[row][2] {
                winningLine = [(row, 0), (row, 1), (row, 2)]
                return
            }
        }

        // Check columns
        for col in 0..<3 {
            if board[0][col] != .none &&
               board[0][col] == board[1][col] &&
               board[1][col] == board[2][col] {
                winningLine = [(0, col), (1, col), (2, col)]
                return
            }
        }

        // Check diagonals
        if board[0][0] != .none &&
           board[0][0] == board[1][1] &&
           board[1][1] == board[2][2] {
            winningLine = [(0, 0), (1, 1), (2, 2)]
            return
        }

        if board[0][2] != .none &&
           board[0][2] == board[1][1] &&
           board[1][1] == board[2][0] {
            winningLine = [(0, 2), (1, 1), (2, 0)]
            return
        }
    }

    // MARK: - Score Management

    private func updateScores(winner: Player) {
        if winner == .x {
            playerScore += 1
            UserDefaults.standard.set(playerScore, forKey: playerScoreKey)
        } else {
            aiScore += 1
            UserDefaults.standard.set(aiScore, forKey: aiScoreKey)
        }
        incrementGamesPlayed()
    }

    private func incrementGamesPlayed() {
        let current = UserDefaults.standard.integer(forKey: gamesPlayedKey)
        UserDefaults.standard.set(current + 1, forKey: gamesPlayedKey)
    }

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "TicTacToeGamesPlayed")
    }
}
