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

// MARK: - Color Extensions for Wordle (Compass Design System)

extension Color {
    /// Returns the flat Compass color for the given letter state.
    static func compassColorForLetterState(_ state: LetterState) -> Color {
        switch state {
        case .empty:
            return Color.Compass.surfaceSecondary
        case .pending:
            return Color.Compass.interactivePrimary
        case .correct:
            return Color.Compass.olive
        case .present:
            return Color.Compass.gold
        case .absent:
            return Color.Compass.coral
        }
    }

    /// Returns the border color for the given letter state.
    static func borderForLetterState(_ state: LetterState) -> Color {
        switch state {
        case .empty:
            return Color.Compass.borderSubtle
        case .pending, .correct, .present, .absent:
            return .clear
        }
    }
}
