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
    var isRevealing: Bool = false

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

// MARK: - Color Extensions for Wordle

extension Color {
    // Light mode colors
    static let wordleCorrect = Color(red: 0.42, green: 0.67, blue: 0.39)    // #6AAA64
    static let wordlePresent = Color(red: 0.79, green: 0.71, blue: 0.35)    // #C9B458
    static let wordleAbsent = Color(red: 0.47, green: 0.49, blue: 0.49)     // #787C7E

    // Dark mode colors (used in our dark themed app)
    static let wordleCorrectDark = Color(red: 0.33, green: 0.55, blue: 0.31)  // #538D4E
    static let wordlePresentDark = Color(red: 0.71, green: 0.62, blue: 0.23)  // #B59F3B
    static let wordleAbsentDark = Color(red: 0.23, green: 0.23, blue: 0.24)   // #3A3A3C

    // Tile colors
    static let wordleTileEmpty = Color(red: 0.23, green: 0.23, blue: 0.24)
    static let wordleTileBorder = Color(red: 0.34, green: 0.34, blue: 0.35)
    static let wordleTileFilled = Color(red: 0.34, green: 0.34, blue: 0.35)

    // Keyboard colors
    static let wordleKeyDefault = Color(red: 0.51, green: 0.51, blue: 0.52)   // #818384

    static func forLetterState(_ state: LetterState) -> Color {
        switch state {
        case .empty, .pending:
            return .wordleTileEmpty
        case .correct:
            return .wordleCorrectDark
        case .present:
            return .wordlePresentDark
        case .absent:
            return .wordleAbsentDark
        }
    }

    static func borderForLetterState(_ state: LetterState) -> Color {
        switch state {
        case .empty:
            return .wordleTileBorder
        case .pending:
            return .wordleTileFilled
        case .correct, .present, .absent:
            return .clear
        }
    }
}
