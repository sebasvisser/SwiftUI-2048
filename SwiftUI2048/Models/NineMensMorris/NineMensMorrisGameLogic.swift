//
//  NineMensMorrisGameLogic.swift
//  SwiftUI2048
//
//  Game logic for Nine Men's Morris (Mill) board game.
//

import Foundation
import SwiftUI

// MARK: - Types

enum MorrisPlayer: Int, CaseIterable {
    case player = 0
    case ai = 1

    var opposite: MorrisPlayer {
        self == .player ? .ai : .player
    }

    var color: Color {
        switch self {
        case .player: return .white
        case .ai: return Color(red: 0.15, green: 0.15, blue: 0.15)
        }
    }
}

enum MorrisPhase: Equatable {
    case placement
    case movement
    case flying(MorrisPlayer)  // When player has only 3 pieces
}

enum MorrisResult: Equatable {
    case playing
    case won(MorrisPlayer)
}

enum MorrisDifficulty: String, CaseIterable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
}

// MARK: - Board Structure

struct MorrisPosition: Hashable, Identifiable {
    let id: Int
    let ring: Int  // 0 = outer, 1 = middle, 2 = inner
    let position: Int  // 0-7 going clockwise from top-left

    static let allPositions: [MorrisPosition] = {
        var positions: [MorrisPosition] = []
        for ring in 0..<3 {
            for pos in 0..<8 {
                positions.append(MorrisPosition(id: ring * 8 + pos, ring: ring, position: pos))
            }
        }
        return positions
    }()
}

// MARK: - Game Logic

final class NineMensMorrisGameLogic: ObservableObject {

    // MARK: - Constants

    static let totalPieces = 9
    static let totalPositions = 24

    // Adjacent positions for each spot (by ID)
    static let adjacencies: [[Int]] = [
        // Ring 0 (outer)
        [1, 7],         // 0: top-left
        [0, 2, 9],      // 1: top-middle
        [1, 3],         // 2: top-right
        [2, 4, 11],     // 3: right-top
        [3, 5],         // 4: right-bottom
        [4, 6, 13],     // 5: bottom-right
        [5, 7],         // 6: bottom-left
        [0, 6, 15],     // 7: left-bottom

        // Ring 1 (middle)
        [9, 15],        // 8: top-left
        [8, 10, 1, 17], // 9: top-middle
        [9, 11],        // 10: top-right
        [10, 12, 3, 19],// 11: right-top
        [11, 13],       // 12: right-bottom
        [12, 14, 5, 21],// 13: bottom-right
        [13, 15],       // 14: bottom-left
        [8, 14, 7, 23], // 15: left-bottom

        // Ring 2 (inner)
        [17, 23],       // 16: top-left
        [16, 18, 9],    // 17: top-middle
        [17, 19],       // 18: top-right
        [18, 20, 11],   // 19: right-top
        [19, 21],       // 20: right-bottom
        [20, 22, 13],   // 21: bottom-right
        [21, 23],       // 22: bottom-left
        [16, 22, 15]    // 23: left-bottom
    ]

    // Mills - all possible 3-in-a-row combinations
    static let mills: [[Int]] = [
        // Outer ring horizontal/vertical
        [0, 1, 2], [2, 3, 4], [4, 5, 6], [6, 7, 0],
        // Middle ring
        [8, 9, 10], [10, 11, 12], [12, 13, 14], [14, 15, 8],
        // Inner ring
        [16, 17, 18], [18, 19, 20], [20, 21, 22], [22, 23, 16],
        // Cross-ring connections
        [1, 9, 17], [3, 11, 19], [5, 13, 21], [7, 15, 23]
    ]

    // MARK: - Published State

    @Published private(set) var board: [MorrisPlayer?] = Array(repeating: nil, count: 24)
    @Published private(set) var currentPlayer: MorrisPlayer = .player
    @Published private(set) var gamePhase: MorrisPhase = .placement
    @Published private(set) var gameResult: MorrisResult = .playing
    @Published private(set) var piecesToPlace: [MorrisPlayer: Int] = [.player: 9, .ai: 9]
    @Published private(set) var selectedPosition: Int? = nil
    @Published private(set) var mustRemovePiece: Bool = false
    @Published private(set) var lastMill: [Int]? = nil
    @Published var difficulty: MorrisDifficulty = .medium

    // MARK: - Statistics

    @Published private(set) var playerWins: Int = 0
    @Published private(set) var aiWins: Int = 0

    private let playerWinsKey = "MorrisPlayerWins"
    private let aiWinsKey = "MorrisAIWins"
    private let gamesPlayedKey = "MorrisGamesPlayed"

    // MARK: - Initialization

    init() {
        playerWins = UserDefaults.standard.integer(forKey: playerWinsKey)
        aiWins = UserDefaults.standard.integer(forKey: aiWinsKey)
    }

    // MARK: - Public Methods

    func handleTap(at position: Int) {
        guard gameResult == .playing else { return }
        guard currentPlayer == .player else { return }

        if mustRemovePiece {
            removeOpponentPiece(at: position)
        } else if gamePhase == .placement {
            placePiece(at: position)
        } else {
            handleMovementTap(at: position)
        }
    }

    private func placePiece(at position: Int) {
        guard board[position] == nil else { return }

        board[position] = currentPlayer
        piecesToPlace[currentPlayer, default: 0] -= 1

        if checkForMill(at: position, for: currentPlayer) {
            mustRemovePiece = true
            lastMill = findMill(containing: position, for: currentPlayer)
        } else {
            endTurn()
        }
    }

    private func handleMovementTap(at position: Int) {
        if let selected = selectedPosition {
            // Try to move to new position
            if canMove(from: selected, to: position) {
                board[position] = currentPlayer
                board[selected] = nil
                selectedPosition = nil

                if checkForMill(at: position, for: currentPlayer) {
                    mustRemovePiece = true
                    lastMill = findMill(containing: position, for: currentPlayer)
                } else {
                    endTurn()
                }
            } else if board[position] == currentPlayer {
                // Select different piece
                selectedPosition = position
            } else {
                selectedPosition = nil
            }
        } else {
            // Select a piece to move
            if board[position] == currentPlayer {
                selectedPosition = position
            }
        }
    }

    private func canMove(from: Int, to: Int) -> Bool {
        guard board[to] == nil else { return false }

        // Check if flying (3 pieces left)
        let pieceCount = board.filter { $0 == currentPlayer }.count
        if pieceCount == 3 {
            return true  // Can move anywhere
        }

        // Otherwise must be adjacent
        return Self.adjacencies[from].contains(to)
    }

    private func removeOpponentPiece(at position: Int) {
        guard board[position] == currentPlayer.opposite else { return }

        // Can't remove from a mill unless all opponent pieces are in mills
        if isInMill(position: position, for: currentPlayer.opposite) {
            let allInMills = board.enumerated()
                .filter { $0.element == currentPlayer.opposite }
                .allSatisfy { isInMill(position: $0.offset, for: currentPlayer.opposite) }
            if !allInMills {
                return
            }
        }

        board[position] = nil
        mustRemovePiece = false
        lastMill = nil
        endTurn()
    }

    private func endTurn() {
        // Check for game end
        if checkGameEnd() {
            return
        }

        // Update phase if needed
        if gamePhase == .placement &&
           piecesToPlace[.player] == 0 &&
           piecesToPlace[.ai] == 0 {
            gamePhase = .movement
        }

        // Switch player
        currentPlayer = currentPlayer.opposite
        selectedPosition = nil

        // AI turn
        if currentPlayer == .ai && gameResult == .playing {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.makeAIMove()
            }
        }
    }

    private func checkForMill(at position: Int, for player: MorrisPlayer) -> Bool {
        for mill in Self.mills where mill.contains(position) {
            if mill.allSatisfy({ board[$0] == player }) {
                return true
            }
        }
        return false
    }

    private func findMill(containing position: Int, for player: MorrisPlayer) -> [Int]? {
        for mill in Self.mills where mill.contains(position) {
            if mill.allSatisfy({ board[$0] == player }) {
                return mill
            }
        }
        return nil
    }

    private func isInMill(position: Int, for player: MorrisPlayer) -> Bool {
        checkForMill(at: position, for: player)
    }

    private func checkGameEnd() -> Bool {
        let opponent = currentPlayer.opposite

        // Check if opponent has less than 3 pieces (after placement phase)
        if gamePhase != .placement {
            let opponentPieces = board.filter { $0 == opponent }.count
            if opponentPieces < 3 {
                gameResult = .won(currentPlayer)
                updateStats()
                return true
            }

            // Check if opponent can't move
            if !canPlayerMove(opponent) {
                gameResult = .won(currentPlayer)
                updateStats()
                return true
            }
        }

        return false
    }

    private func canPlayerMove(_ player: MorrisPlayer) -> Bool {
        let positions = board.enumerated()
            .filter { $0.element == player }
            .map { $0.offset }

        let pieceCount = positions.count

        // Flying - can always move
        if pieceCount == 3 && gamePhase != .placement {
            return board.contains(nil)
        }

        // Check if any piece has valid move
        for pos in positions {
            for adj in Self.adjacencies[pos] {
                if board[adj] == nil {
                    return true
                }
            }
        }

        return false
    }

    // MARK: - AI

    private func makeAIMove() {
        guard currentPlayer == .ai && gameResult == .playing else { return }

        if mustRemovePiece {
            makeAIRemoval()
        } else if gamePhase == .placement {
            makeAIPlacement()
        } else {
            makeAIMovement()
        }
    }

    private func makeAIPlacement() {
        let emptyPositions = board.enumerated()
            .filter { $0.element == nil }
            .map { $0.offset }

        guard !emptyPositions.isEmpty else { return }

        var bestMove = emptyPositions[0]
        var bestScore = Int.min

        switch difficulty {
        case .easy:
            bestMove = emptyPositions.randomElement() ?? emptyPositions[0]

        case .medium:
            // Prioritize mills, then blocking, then center
            for pos in emptyPositions {
                var score = 0
                // Check if creates mill
                board[pos] = .ai
                if checkForMill(at: pos, for: .ai) {
                    score += 100
                }
                board[pos] = nil

                // Check if blocks player mill
                board[pos] = .player
                if checkForMill(at: pos, for: .player) {
                    score += 50
                }
                board[pos] = nil

                // Prefer center positions
                if pos >= 8 && pos < 16 { score += 5 }
                if pos >= 16 { score += 3 }

                if score > bestScore {
                    bestScore = score
                    bestMove = pos
                }
            }

        case .hard:
            bestMove = findBestPlacement(from: emptyPositions)
        }

        board[bestMove] = .ai
        piecesToPlace[.ai, default: 0] -= 1

        if checkForMill(at: bestMove, for: .ai) {
            mustRemovePiece = true
            lastMill = findMill(containing: bestMove, for: .ai)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                self?.makeAIRemoval()
            }
        } else {
            endTurn()
        }
    }

    private func makeAIMovement() {
        let aiPositions = board.enumerated()
            .filter { $0.element == .ai }
            .map { $0.offset }

        let pieceCount = aiPositions.count
        let canFly = pieceCount == 3

        var bestFrom = -1
        var bestTo = -1
        var bestScore = Int.min

        for from in aiPositions {
            let possibleMoves = canFly
                ? board.enumerated().filter { $0.element == nil }.map { $0.offset }
                : Self.adjacencies[from].filter { board[$0] == nil }

            for to in possibleMoves {
                var score = 0

                // Simulate move
                board[from] = nil
                board[to] = .ai

                if checkForMill(at: to, for: .ai) {
                    score += 100
                }

                // Check opponent threats
                board[from] = .ai
                board[to] = nil

                score += Int.random(in: 0...5)  // Add randomness

                if score > bestScore {
                    bestScore = score
                    bestFrom = from
                    bestTo = to
                }
            }
        }

        if bestFrom >= 0 && bestTo >= 0 {
            board[bestFrom] = nil
            board[bestTo] = .ai

            if checkForMill(at: bestTo, for: .ai) {
                mustRemovePiece = true
                lastMill = findMill(containing: bestTo, for: .ai)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                    self?.makeAIRemoval()
                }
            } else {
                endTurn()
            }
        } else {
            endTurn()
        }
    }

    private func makeAIRemoval() {
        let playerPositions = board.enumerated()
            .filter { $0.element == .player }
            .map { $0.offset }

        // Find pieces not in mills first
        let notInMill = playerPositions.filter { !isInMill(position: $0, for: .player) }
        let candidates = notInMill.isEmpty ? playerPositions : notInMill

        guard let toRemove = candidates.randomElement() else {
            mustRemovePiece = false
            lastMill = nil
            endTurn()
            return
        }

        board[toRemove] = nil
        mustRemovePiece = false
        lastMill = nil
        endTurn()
    }

    private func findBestPlacement(from positions: [Int]) -> Int {
        var bestMove = positions[0]
        var bestScore = Int.min

        for pos in positions {
            board[pos] = .ai
            let score = evaluateBoard()
            board[pos] = nil

            if score > bestScore {
                bestScore = score
                bestMove = pos
            }
        }

        return bestMove
    }

    private func evaluateBoard() -> Int {
        var score = 0

        // Piece count
        let aiPieces = board.filter { $0 == .ai }.count
        let playerPieces = board.filter { $0 == .player }.count
        score += (aiPieces - playerPieces) * 10

        // Mill count
        for mill in Self.mills {
            if mill.allSatisfy({ board[$0] == .ai }) {
                score += 50
            }
            if mill.allSatisfy({ board[$0] == .player }) {
                score -= 50
            }

            // Two-in-a-row with empty third
            let aiCount = mill.filter { board[$0] == .ai }.count
            let playerCount = mill.filter { board[$0] == .player }.count
            let emptyCount = mill.filter { board[$0] == nil }.count

            if aiCount == 2 && emptyCount == 1 {
                score += 20
            }
            if playerCount == 2 && emptyCount == 1 {
                score -= 25  // Block is important
            }
        }

        return score
    }

    func newGame() {
        board = Array(repeating: nil, count: 24)
        currentPlayer = .player
        gamePhase = .placement
        gameResult = .playing
        piecesToPlace = [.player: 9, .ai: 9]
        selectedPosition = nil
        mustRemovePiece = false
        lastMill = nil
    }

    // MARK: - Computed Properties

    var playerPieceCount: Int {
        board.filter { $0 == .player }.count + (piecesToPlace[.player] ?? 0)
    }

    var aiPieceCount: Int {
        board.filter { $0 == .ai }.count + (piecesToPlace[.ai] ?? 0)
    }

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "MorrisGamesPlayed")
    }

    func isValidMove(position: Int) -> Bool {
        if mustRemovePiece {
            guard board[position] == currentPlayer.opposite else { return false }
            if isInMill(position: position, for: currentPlayer.opposite) {
                let allInMills = board.enumerated()
                    .filter { $0.element == currentPlayer.opposite }
                    .allSatisfy { isInMill(position: $0.offset, for: currentPlayer.opposite) }
                return allInMills
            }
            return true
        }

        if gamePhase == .placement {
            return board[position] == nil
        }

        if let selected = selectedPosition {
            return canMove(from: selected, to: position)
        }

        return board[position] == currentPlayer
    }

    // MARK: - Persistence

    private func updateStats() {
        if case .won(let winner) = gameResult {
            if winner == .player {
                playerWins += 1
                UserDefaults.standard.set(playerWins, forKey: playerWinsKey)
            } else {
                aiWins += 1
                UserDefaults.standard.set(aiWins, forKey: aiWinsKey)
            }
        }

        let played = UserDefaults.standard.integer(forKey: gamesPlayedKey)
        UserDefaults.standard.set(played + 1, forKey: gamesPlayedKey)
    }
}
