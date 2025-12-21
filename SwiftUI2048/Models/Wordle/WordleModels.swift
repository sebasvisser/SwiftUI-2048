//
//  WordleModels.swift
//  SwiftUI2048
//
//  Core data models for the Wordle game.
//

import SwiftUI

// MARK: - Letter State

enum LetterState: Equatable, Codable {
    case empty      // No letter entered
    case pending    // Letter entered but not submitted
    case absent     // Letter not in word (gray)
    case present    // Letter in word but wrong position (yellow)
    case correct    // Letter in correct position (green)

    var priority: Int {
        switch self {
        case .correct: return 3
        case .present: return 2
        case .absent: return 1
        case .pending, .empty: return 0
        }
    }
}

// MARK: - Wordle Letter

struct WordleLetter: Identifiable, Equatable {
    let id: UUID
    var character: Character?
    var state: LetterState

    init(id: UUID = UUID(), character: Character? = nil, state: LetterState = .empty) {
        self.id = id
        self.character = character
        self.state = state
    }
}

// MARK: - Wordle Row

struct WordleRow: Identifiable {
    let id: UUID
    var letters: [WordleLetter]

    init(id: UUID = UUID()) {
        self.id = id
        self.letters = (0..<5).map { _ in WordleLetter() }
    }

    var word: String {
        String(letters.compactMap { $0.character })
    }

    var isFull: Bool {
        letters.allSatisfy { $0.character != nil }
    }
}

// MARK: - Game Status

enum WordleGameStatus: Equatable {
    case playing
    case won(attempts: Int)
    case lost(answer: String)

    var isGameOver: Bool {
        switch self {
        case .playing: return false
        case .won, .lost: return true
        }
    }
}

// MARK: - Game Mode

enum WordleGameMode: String, Codable {
    case daily
    case practice
}

// MARK: - Toast Message

struct ToastMessage: Identifiable, Equatable {
    let id: UUID
    let message: String
    let isError: Bool

    init(message: String, isError: Bool = true) {
        self.id = UUID()
        self.message = message
        self.isError = isError
    }
}

// MARK: - Color Extensions for Wordle (matching 2048 style)

extension Color {
    // Gradient pairs for each state: (startColor, endColor)
    // Empty/Pending - Subtle gray like 2048 blank tiles
    static let wordleEmptyStart = Color(red: 0.78, green: 0.73, blue: 0.68)
    static let wordleEmptyEnd = Color(red: 0.70, green: 0.65, blue: 0.60)

    // Correct - Lime to Green Gradient (like 2048's 512)
    static let wordleCorrectStart = Color(red: 0.50, green: 0.98, blue: 0.00)
    static let wordleCorrectEnd = Color(red: 0.00, green: 0.80, blue: 0.00)

    // Present - Bright Yellow to Gold Gradient (like 2048's 128)
    static let wordlePresentStart = Color(red: 1.00, green: 0.84, blue: 0.00)
    static let wordlePresentEnd = Color(red: 1.00, green: 0.65, blue: 0.00)

    // Absent - Purple to Pink Gradient (like 2048's 4)
    static let wordleAbsentStart = Color(red: 0.73, green: 0.33, blue: 0.83)
    static let wordleAbsentEnd = Color(red: 0.91, green: 0.12, blue: 0.39)

    // Pending (filled but not submitted) - Soft Cyan (like 2048's 2)
    static let wordlePendingStart = Color(red: 0.53, green: 0.81, blue: 0.92)
    static let wordlePendingEnd = Color(red: 0.40, green: 0.93, blue: 0.93)

    // Tile border
    static let wordleTileBorder = Color(red: 0.34, green: 0.34, blue: 0.35)

    static func gradientForLetterState(_ state: LetterState) -> (Color, Color) {
        switch state {
        case .empty:
            return (wordleEmptyStart, wordleEmptyEnd)
        case .pending:
            return (wordlePendingStart, wordlePendingEnd)
        case .correct:
            return (wordleCorrectStart, wordleCorrectEnd)
        case .present:
            return (wordlePresentStart, wordlePresentEnd)
        case .absent:
            return (wordleAbsentStart, wordleAbsentEnd)
        }
    }

    static func borderForLetterState(_ state: LetterState) -> Color {
        switch state {
        case .empty:
            return .wordleTileBorder
        case .pending, .correct, .present, .absent:
            return .clear
        }
    }
}
