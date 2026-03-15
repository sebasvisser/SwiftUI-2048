//
//  MastermindGameLogic.swift
//  SwiftUI2048
//
//  Game logic for Mastermind code-breaking game.
//

// MARK: - Compass Design System Migration TODOs
//
// TODO: [Compass] Replace hardcoded peg colors in MastermindColor.color with Color.Compass.* tokens:
//   - .red → Color.Compass.coral (Mediterranean sun-baked clay)
//   - .orange → Color.Compass.terracotta (warm Aegean terracotta)
//   - .yellow → Color.Compass.gold (golden Mediterranean sunlight)
//   - .green → Color.Compass.olive (Tuscan olive grove)
//   - .blue → Aegean blue variant (deep sea blue from Compass palette)
//   - .purple → Mediterranean twilight variant (lavender/Santorini dusk)
//
// TODO: [Compass/Theme] Consider renaming MastermindColor cases to match Mediterranean palette:
//   e.g., .coral, .terracotta, .gold, .olive, .aegean, .lavender
//   This aligns the game theme with warm sands, Aegean blues, and terracotta tones
//   instead of generic primary colors.
//

import Foundation
import SwiftUI

// MARK: - Types

enum MastermindColor: Int, CaseIterable, Identifiable, Codable, Sendable {
    case red = 0
    case orange = 1
    case yellow = 2
    case green = 3
    case blue = 4
    case purple = 5

    var id: Int { rawValue }

    // TODO: [Compass] Replace all hardcoded Color() values with Color.Compass.* tokens
    // Mediterranean palette: coral, terracotta, gold, olive, Aegean blue, lavender
    var color: Color {
        switch self {
        case .red: return Color(red: 0.90, green: 0.22, blue: 0.27) // TODO: [Compass] → Color.Compass.coral
        case .orange: return Color(red: 0.96, green: 0.63, blue: 0.38) // TODO: [Compass] → Color.Compass.terracotta
        case .yellow: return Color(red: 0.91, green: 0.77, blue: 0.42) // TODO: [Compass] → Color.Compass.gold
        case .green: return Color(red: 0.16, green: 0.62, blue: 0.56) // TODO: [Compass] → Color.Compass.olive
        case .blue: return Color(red: 0.15, green: 0.27, blue: 0.33) // TODO: [Compass] → Aegean blue from Compass palette
        case .purple: return Color(red: 0.48, green: 0.17, blue: 0.50) // TODO: [Compass] → Mediterranean twilight/lavender variant
        }
    }

    var name: String {
        switch self {
        case .red: return "Red"
        case .orange: return "Orange"
        case .yellow: return "Yellow"
        case .green: return "Green"
        case .blue: return "Blue"
        case .purple: return "Purple"
        }
    }
}

struct MastermindGuess: Identifiable, Codable, Sendable {
    let id: UUID
    let colors: [MastermindColor]
    let perfectPegs: Int  // Correct color and position
    let almostPerfectPegs: Int  // Correct color, wrong position

    init(colors: [MastermindColor], perfectPegs: Int, almostPerfectPegs: Int) {
        self.id = UUID()
        self.colors = colors
        self.perfectPegs = perfectPegs
        self.almostPerfectPegs = almostPerfectPegs
    }
}

enum MastermindResult: Equatable, Sendable {
    case playing
    case won(attempts: Int)
    case lost
}

enum MastermindDifficulty: String, CaseIterable, Sendable {
    case easy = "Easy"      // No duplicates
    case classic = "Classic" // Duplicates allowed
    case hard = "Hard"      // 8 colors instead of 6
}

// MARK: - Game Logic

@Observable @MainActor final class MastermindGameLogic {

    // MARK: - Constants

    static let codeLength = 4
    static let maxGuesses = 10

    // MARK: - State

    private(set) var secretCode: [MastermindColor] = []
    private(set) var guesses: [MastermindGuess] = []
    private(set) var currentGuess: [MastermindColor?] = [nil, nil, nil, nil]
    private(set) var gameResult: MastermindResult = .playing
    private(set) var gamesWon: Int = 0
    private(set) var currentStreak: Int = 0
    private(set) var bestStreak: Int = 0
    var difficulty: MastermindDifficulty = .classic

    // MARK: - Persistence Keys

    private let gamesWonKey = "MastermindGamesWon"
    private let gamesPlayedKey = "MastermindGamesPlayed"
    private let currentStreakKey = "MastermindCurrentStreak"
    private let bestStreakKey = "MastermindBestStreak"

    // MARK: - Initialization

    init() {
        gamesWon = UserDefaults.standard.integer(forKey: gamesWonKey)
        currentStreak = UserDefaults.standard.integer(forKey: currentStreakKey)
        bestStreak = UserDefaults.standard.integer(forKey: bestStreakKey)
        generateSecretCode()
    }

    private func generateSecretCode() {
        var code: [MastermindColor] = []
        let availableColors = MastermindColor.allCases

        switch difficulty {
        case .easy:
            // No duplicates
            var shuffled = availableColors.shuffled()
            for _ in 0..<Self.codeLength {
                if let color = shuffled.popLast() {
                    code.append(color)
                }
            }
        case .classic:
            // Duplicates allowed
            for _ in 0..<Self.codeLength {
                if let color = availableColors.randomElement() {
                    code.append(color)
                }
            }
        case .hard:
            // Same as classic but harder evaluation
            for _ in 0..<Self.codeLength {
                if let color = availableColors.randomElement() {
                    code.append(color)
                }
            }
        }

        secretCode = code
    }

    // MARK: - Public Methods

    func selectColor(_ color: MastermindColor) {
        guard gameResult == .playing else { return }

        // Find first empty slot
        for i in 0..<currentGuess.count {
            if currentGuess[i] == nil {
                currentGuess[i] = color
                return
            }
        }
    }

    func setColor(at index: Int, color: MastermindColor) {
        guard gameResult == .playing else { return }
        guard index >= 0 && index < currentGuess.count else { return }
        currentGuess[index] = color
    }

    func removeColor(at index: Int) {
        guard gameResult == .playing else { return }
        guard index >= 0 && index < currentGuess.count else { return }
        currentGuess[index] = nil
    }

    func clearCurrentGuess() {
        guard gameResult == .playing else { return }
        currentGuess = [nil, nil, nil, nil]
    }

    func submitGuess() {
        guard gameResult == .playing else { return }
        guard !currentGuess.contains(nil) else { return }

        let guessColors = currentGuess.compactMap { $0 }
        let feedback = evaluateGuess(guessColors)

        let guess = MastermindGuess(
            colors: guessColors,
            perfectPegs: feedback.perfect,
            almostPerfectPegs: feedback.almostPerfect
        )

        guesses.insert(guess, at: 0)
        currentGuess = [nil, nil, nil, nil]

        // Check win
        if feedback.perfect == Self.codeLength {
            gameResult = .won(attempts: guesses.count)
            gamesWon += 1
            currentStreak += 1
            if currentStreak > bestStreak {
                bestStreak = currentStreak
            }
            saveStats()
        }
        // Check loss
        else if guesses.count >= Self.maxGuesses {
            gameResult = .lost
            currentStreak = 0
            saveStats()
        }
    }

    private func evaluateGuess(_ guess: [MastermindColor]) -> (perfect: Int, almostPerfect: Int) {
        var perfect = 0
        var almostPerfect = 0

        var secretCopy = secretCode
        var guessCopy = guess

        // First pass: exact matches (perfect pegs)
        for i in (0..<Self.codeLength).reversed() {
            if guessCopy[i] == secretCopy[i] {
                perfect += 1
                secretCopy.remove(at: i)
                guessCopy.remove(at: i)
            }
        }

        // Second pass: color matches (almost perfect pegs)
        for color in guessCopy {
            if let index = secretCopy.firstIndex(of: color) {
                almostPerfect += 1
                secretCopy.remove(at: index)
            }
        }

        return (perfect, almostPerfect)
    }

    func newGame() {
        guesses = []
        currentGuess = [nil, nil, nil, nil]
        gameResult = .playing
        generateSecretCode()
    }

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "MastermindGamesPlayed")
    }

    var remainingGuesses: Int {
        Self.maxGuesses - guesses.count
    }

    var isGuessComplete: Bool {
        !currentGuess.contains(nil)
    }

    // MARK: - Persistence

    private func saveStats() {
        UserDefaults.standard.set(gamesWon, forKey: gamesWonKey)
        UserDefaults.standard.set(currentStreak, forKey: currentStreakKey)
        UserDefaults.standard.set(bestStreak, forKey: bestStreakKey)

        let played = UserDefaults.standard.integer(forKey: gamesPlayedKey)
        UserDefaults.standard.set(played + 1, forKey: gamesPlayedKey)
    }
}
