//
//  MancalaGameLogic.swift
//  SwiftUI2048
//
//  Game logic for the Mancala (Kalah) board game.
//

import Foundation
import SwiftUI

// MARK: - Types

enum MancalaPlayer: Int, CaseIterable, Sendable {
    case player = 0
    case ai = 1

    var opposite: MancalaPlayer {
        self == .player ? .ai : .player
    }
}

enum MancalaResult: Equatable, Sendable {
    case playing
    case won(MancalaPlayer)
    case draw
}

enum MancalaDifficulty: String, CaseIterable, Sendable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
}

// MARK: - Game Logic

@Observable @MainActor final class MancalaGameLogic {

    // MARK: - Constants

    static let pitsPerSide = 6
    static let totalPits = 14  // 6 pits + 1 store per side

    // Pit indices:
    // Player pits: 0-5, Player store: 6
    // AI pits: 7-12, AI store: 13

    static let playerStoreIndex = 6
    static let aiStoreIndex = 13

    // MARK: - State

    private(set) var pits: [Int] = []
    private(set) var currentPlayer: MancalaPlayer = .player
    private(set) var gameResult: MancalaResult = .playing
    private(set) var lastMovePit: Int? = nil
    private(set) var animatingSeeds: Bool = false
    var difficulty: MancalaDifficulty = .medium

    // MARK: - Statistics

    private(set) var playerWins: Int = 0
    private(set) var aiWins: Int = 0

    private let playerWinsKey = "MancalaPlayerWins"
    private let aiWinsKey = "MancalaAIWins"
    private let gamesPlayedKey = "MancalaGamesPlayed"

    // MARK: - Initialization

    init() {
        playerWins = UserDefaults.standard.integer(forKey: playerWinsKey)
        aiWins = UserDefaults.standard.integer(forKey: aiWinsKey)
        setupNewGame()
    }

    private func setupNewGame() {
        // Initialize with 4 seeds per pit, 0 in stores
        pits = Array(repeating: 4, count: Self.totalPits)
        pits[Self.playerStoreIndex] = 0
        pits[Self.aiStoreIndex] = 0
        currentPlayer = .player
        gameResult = .playing
        lastMovePit = nil
    }

    // MARK: - Public Methods

    func makeMove(pitIndex: Int) {
        guard gameResult == .playing else { return }
        guard isValidMove(pitIndex: pitIndex, for: currentPlayer) else { return }

        animatingSeeds = true
        lastMovePit = pitIndex

        let goesAgain = performMove(pitIndex: pitIndex)

        // Check for game end
        if isGameOver() {
            collectRemainingSeeds()
            determineWinner()
            saveStats()
        } else if !goesAgain {
            currentPlayer = currentPlayer.opposite

            // AI turn - initial move after player's turn
            if currentPlayer == .ai && gameResult == .playing {
                Task {
                    try? await Task.sleep(for: .milliseconds(400))
                    makeAIMove()
                }
            }
        } else {
            // Current player gets another turn (landed in store)
            animatingSeeds = false

            // If AI gets another turn, schedule next move with shorter delay
            if currentPlayer == .ai && gameResult == .playing {
                Task {
                    try? await Task.sleep(for: .milliseconds(250))
                    makeAIMove()
                }
            }
        }
    }

    private func performMove(pitIndex: Int) -> Bool {
        var seeds = pits[pitIndex]
        pits[pitIndex] = 0

        var currentIndex = pitIndex
        let opponentStore = currentPlayer == .player ? Self.aiStoreIndex : Self.playerStoreIndex

        while seeds > 0 {
            currentIndex = (currentIndex + 1) % Self.totalPits

            // Skip opponent's store
            if currentIndex == opponentStore {
                continue
            }

            pits[currentIndex] += 1
            seeds -= 1
        }

        // Check for capture
        let playerPitsRange = 0..<Self.pitsPerSide
        let aiPitsRange = (Self.pitsPerSide + 1)..<Self.aiStoreIndex

        let currentPlayerPits = currentPlayer == .player ? playerPitsRange : aiPitsRange

        if currentPlayerPits.contains(currentIndex) && pits[currentIndex] == 1 {
            // Landed in empty pit on own side - capture!
            let oppositeIndex = Self.totalPits - 2 - currentIndex
            if pits[oppositeIndex] > 0 {
                let myStore = currentPlayer == .player ? Self.playerStoreIndex : Self.aiStoreIndex
                pits[myStore] += pits[currentIndex] + pits[oppositeIndex]
                pits[currentIndex] = 0
                pits[oppositeIndex] = 0
            }
        }

        animatingSeeds = false

        // Return true if last seed landed in own store (gets another turn)
        let myStore = currentPlayer == .player ? Self.playerStoreIndex : Self.aiStoreIndex
        return currentIndex == myStore
    }

    private func isValidMove(pitIndex: Int, for player: MancalaPlayer) -> Bool {
        let validRange = player == .player
            ? 0..<Self.pitsPerSide
            : (Self.pitsPerSide + 1)..<Self.aiStoreIndex

        return validRange.contains(pitIndex) && pits[pitIndex] > 0
    }

    private func isGameOver() -> Bool {
        let playerSideEmpty = (0..<Self.pitsPerSide).allSatisfy { pits[$0] == 0 }
        let aiSideEmpty = ((Self.pitsPerSide + 1)..<Self.aiStoreIndex).allSatisfy { pits[$0] == 0 }
        return playerSideEmpty || aiSideEmpty
    }

    private func collectRemainingSeeds() {
        // Collect remaining seeds to respective stores
        for i in 0..<Self.pitsPerSide {
            pits[Self.playerStoreIndex] += pits[i]
            pits[i] = 0
        }
        for i in (Self.pitsPerSide + 1)..<Self.aiStoreIndex {
            pits[Self.aiStoreIndex] += pits[i]
            pits[i] = 0
        }
    }

    private func determineWinner() {
        let playerScore = pits[Self.playerStoreIndex]
        let aiScore = pits[Self.aiStoreIndex]

        if playerScore > aiScore {
            gameResult = .won(.player)
            playerWins += 1
        } else if aiScore > playerScore {
            gameResult = .won(.ai)
            aiWins += 1
        } else {
            gameResult = .draw
        }
    }

    // MARK: - AI

    private func makeAIMove() {
        guard gameResult == .playing && currentPlayer == .ai else { return }

        let validMoves = ((Self.pitsPerSide + 1)..<Self.aiStoreIndex).filter { pits[$0] > 0 }
        guard !validMoves.isEmpty else { return }

        switch difficulty {
        case .easy:
            // Random move - instant
            let bestMove = validMoves.randomElement() ?? validMoves[0]
            makeMove(pitIndex: bestMove)

        case .medium:
            // Simple heuristics - instant
            let bestMove = findBestSimpleMove(from: validMoves)
            makeMove(pitIndex: bestMove)

        case .hard:
            // Use minimax on background thread to avoid UI blocking
            let currentPits = pits
            Task.detached {
                let bestMove = await self.findBestMinimaxMove(from: validMoves, pits: currentPits)
                await MainActor.run {
                    self.makeMove(pitIndex: bestMove)
                }
            }
        }
    }

    private func findBestSimpleMove(from moves: [Int]) -> Int {
        // First, look for a move that lands in our store
        for move in moves {
            if wouldLandInStore(pitIndex: move) {
                return move
            }
        }

        // Then, look for captures
        for move in moves {
            if wouldCapture(pitIndex: move) {
                return move
            }
        }

        // Otherwise, random
        return moves.randomElement() ?? moves[0]
    }

    private func wouldLandInStore(pitIndex: Int) -> Bool {
        let seeds = pits[pitIndex]
        let stepsToStore = Self.aiStoreIndex - pitIndex
        return seeds == stepsToStore
    }

    private func wouldCapture(pitIndex: Int) -> Bool {
        let seeds = pits[pitIndex]
        var finalIndex = pitIndex

        for _ in 0..<seeds {
            finalIndex = (finalIndex + 1) % Self.totalPits
            if finalIndex == Self.playerStoreIndex {
                finalIndex = (finalIndex + 1) % Self.totalPits
            }
        }

        let aiPitsRange = (Self.pitsPerSide + 1)..<Self.aiStoreIndex
        if aiPitsRange.contains(finalIndex) && pits[finalIndex] == 0 {
            let oppositeIndex = Self.totalPits - 2 - finalIndex
            return pits[oppositeIndex] > 0
        }

        return false
    }

    private func findBestMinimaxMove(from moves: [Int], pits: [Int]) -> Int {
        var bestScore = Int.min
        var bestMove = moves[0]

        // Use depth 3 for faster response (branching factor in Mancala is high)
        for move in moves {
            let score = minimax(pitIndex: move, depth: 3, isMaximizing: true, alpha: Int.min, beta: Int.max, initialPits: pits)
            if score > bestScore {
                bestScore = score
                bestMove = move
            }
        }

        return bestMove
    }

    private func minimax(pitIndex: Int, depth: Int, isMaximizing: Bool, alpha: Int, beta: Int, initialPits: [Int]) -> Int {
        // Create a copy of the game state
        var pitsCopy = initialPits
        var currentPlayerCopy: MancalaPlayer = .ai

        // Simulate the move
        let goesAgain = simulateMove(pitIndex: pitIndex, pits: &pitsCopy, currentPlayer: &currentPlayerCopy)

        // Check terminal conditions
        if depth == 0 || isSimulatedGameOver(pits: pitsCopy) {
            return evaluatePosition(pits: pitsCopy)
        }

        if goesAgain {
            // Same player continues
            let validMoves = getValidMoves(for: currentPlayerCopy, pits: pitsCopy)
            if validMoves.isEmpty {
                return evaluatePosition(pits: pitsCopy)
            }

            if isMaximizing {
                var maxEval = Int.min
                var currentAlpha = alpha
                for move in validMoves {
                    let eval = minimaxRecurse(pits: pitsCopy, currentPlayer: currentPlayerCopy,
                                             pitIndex: move, depth: depth - 1, isMaximizing: true,
                                             alpha: currentAlpha, beta: beta)
                    maxEval = max(maxEval, eval)
                    currentAlpha = max(currentAlpha, eval)
                    if beta <= currentAlpha { break }
                }
                return maxEval
            } else {
                var minEval = Int.max
                var currentBeta = beta
                for move in validMoves {
                    let eval = minimaxRecurse(pits: pitsCopy, currentPlayer: currentPlayerCopy,
                                             pitIndex: move, depth: depth - 1, isMaximizing: false,
                                             alpha: alpha, beta: currentBeta)
                    minEval = min(minEval, eval)
                    currentBeta = min(currentBeta, eval)
                    if currentBeta <= alpha { break }
                }
                return minEval
            }
        } else {
            // Switch players
            let nextPlayer = currentPlayerCopy.opposite
            let validMoves = getValidMoves(for: nextPlayer, pits: pitsCopy)
            if validMoves.isEmpty {
                return evaluatePosition(pits: pitsCopy)
            }

            let nextIsMaximizing = nextPlayer == .ai

            if nextIsMaximizing {
                var maxEval = Int.min
                var currentAlpha = alpha
                for move in validMoves {
                    let eval = minimaxRecurse(pits: pitsCopy, currentPlayer: nextPlayer,
                                             pitIndex: move, depth: depth - 1, isMaximizing: true,
                                             alpha: currentAlpha, beta: beta)
                    maxEval = max(maxEval, eval)
                    currentAlpha = max(currentAlpha, eval)
                    if beta <= currentAlpha { break }
                }
                return maxEval
            } else {
                var minEval = Int.max
                var currentBeta = beta
                for move in validMoves {
                    let eval = minimaxRecurse(pits: pitsCopy, currentPlayer: nextPlayer,
                                             pitIndex: move, depth: depth - 1, isMaximizing: false,
                                             alpha: alpha, beta: currentBeta)
                    minEval = min(minEval, eval)
                    currentBeta = min(currentBeta, eval)
                    if currentBeta <= alpha { break }
                }
                return minEval
            }
        }
    }

    private func minimaxRecurse(pits: [Int], currentPlayer: MancalaPlayer, pitIndex: Int,
                                depth: Int, isMaximizing: Bool, alpha: Int, beta: Int) -> Int {
        var pitsCopy = pits
        var currentPlayerCopy = currentPlayer

        let goesAgain = simulateMove(pitIndex: pitIndex, pits: &pitsCopy, currentPlayer: &currentPlayerCopy)

        if depth == 0 || isSimulatedGameOver(pits: pitsCopy) {
            return evaluatePosition(pits: pitsCopy)
        }

        if goesAgain {
            let validMoves = getValidMoves(for: currentPlayerCopy, pits: pitsCopy)
            if validMoves.isEmpty {
                return evaluatePosition(pits: pitsCopy)
            }

            if isMaximizing {
                var maxEval = Int.min
                var currentAlpha = alpha
                for move in validMoves {
                    let eval = minimaxRecurse(pits: pitsCopy, currentPlayer: currentPlayerCopy,
                                             pitIndex: move, depth: depth - 1, isMaximizing: true,
                                             alpha: currentAlpha, beta: beta)
                    maxEval = max(maxEval, eval)
                    currentAlpha = max(currentAlpha, eval)
                    if beta <= currentAlpha { break }
                }
                return maxEval
            } else {
                var minEval = Int.max
                var currentBeta = beta
                for move in validMoves {
                    let eval = minimaxRecurse(pits: pitsCopy, currentPlayer: currentPlayerCopy,
                                             pitIndex: move, depth: depth - 1, isMaximizing: false,
                                             alpha: alpha, beta: currentBeta)
                    minEval = min(minEval, eval)
                    currentBeta = min(currentBeta, eval)
                    if currentBeta <= alpha { break }
                }
                return minEval
            }
        } else {
            let nextPlayer = currentPlayerCopy.opposite
            let validMoves = getValidMoves(for: nextPlayer, pits: pitsCopy)
            if validMoves.isEmpty {
                return evaluatePosition(pits: pitsCopy)
            }

            let nextIsMaximizing = nextPlayer == .ai

            if nextIsMaximizing {
                var maxEval = Int.min
                var currentAlpha = alpha
                for move in validMoves {
                    let eval = minimaxRecurse(pits: pitsCopy, currentPlayer: nextPlayer,
                                             pitIndex: move, depth: depth - 1, isMaximizing: true,
                                             alpha: currentAlpha, beta: beta)
                    maxEval = max(maxEval, eval)
                    currentAlpha = max(currentAlpha, eval)
                    if beta <= currentAlpha { break }
                }
                return maxEval
            } else {
                var minEval = Int.max
                var currentBeta = beta
                for move in validMoves {
                    let eval = minimaxRecurse(pits: pitsCopy, currentPlayer: nextPlayer,
                                             pitIndex: move, depth: depth - 1, isMaximizing: false,
                                             alpha: alpha, beta: currentBeta)
                    minEval = min(minEval, eval)
                    currentBeta = min(currentBeta, eval)
                    if currentBeta <= alpha { break }
                }
                return minEval
            }
        }
    }

    private func simulateMove(pitIndex: Int, pits: inout [Int], currentPlayer: inout MancalaPlayer) -> Bool {
        var seeds = pits[pitIndex]
        pits[pitIndex] = 0

        var currentIndex = pitIndex
        let opponentStore = currentPlayer == .player ? Self.aiStoreIndex : Self.playerStoreIndex

        while seeds > 0 {
            currentIndex = (currentIndex + 1) % Self.totalPits
            if currentIndex == opponentStore { continue }
            pits[currentIndex] += 1
            seeds -= 1
        }

        // Check for capture
        let currentPlayerPits = currentPlayer == .player
            ? 0..<Self.pitsPerSide
            : (Self.pitsPerSide + 1)..<Self.aiStoreIndex

        if currentPlayerPits.contains(currentIndex) && pits[currentIndex] == 1 {
            let oppositeIndex = Self.totalPits - 2 - currentIndex
            if pits[oppositeIndex] > 0 {
                let myStore = currentPlayer == .player ? Self.playerStoreIndex : Self.aiStoreIndex
                pits[myStore] += pits[currentIndex] + pits[oppositeIndex]
                pits[currentIndex] = 0
                pits[oppositeIndex] = 0
            }
        }

        let myStore = currentPlayer == .player ? Self.playerStoreIndex : Self.aiStoreIndex
        return currentIndex == myStore
    }

    private func getValidMoves(for player: MancalaPlayer, pits: [Int]) -> [Int] {
        let range = player == .player
            ? 0..<Self.pitsPerSide
            : (Self.pitsPerSide + 1)..<Self.aiStoreIndex
        return range.filter { pits[$0] > 0 }
    }

    private func isSimulatedGameOver(pits: [Int]) -> Bool {
        let playerSideEmpty = (0..<Self.pitsPerSide).allSatisfy { pits[$0] == 0 }
        let aiSideEmpty = ((Self.pitsPerSide + 1)..<Self.aiStoreIndex).allSatisfy { pits[$0] == 0 }
        return playerSideEmpty || aiSideEmpty
    }

    private func evaluatePosition(pits: [Int]) -> Int {
        // AI score - Player score
        return pits[Self.aiStoreIndex] - pits[Self.playerStoreIndex]
    }

    func newGame() {
        setupNewGame()
    }

    // MARK: - Computed Properties

    var playerScore: Int {
        pits[Self.playerStoreIndex]
    }

    var aiScore: Int {
        pits[Self.aiStoreIndex]
    }

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "MancalaGamesPlayed")
    }

    // MARK: - Persistence

    private func saveStats() {
        UserDefaults.standard.set(playerWins, forKey: playerWinsKey)
        UserDefaults.standard.set(aiWins, forKey: aiWinsKey)

        let played = UserDefaults.standard.integer(forKey: gamesPlayedKey)
        UserDefaults.standard.set(played + 1, forKey: gamesPlayedKey)
    }
}
