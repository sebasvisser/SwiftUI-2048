//
//  WordValidator.swift
//  SwiftUI2048
//
//  Handles word validation and feedback calculation for Wordle.
//

import Foundation

struct WordValidator {

    // MARK: - Validation

    /// Check if a word is valid (exists in either target or valid guess lists)
    static func isValidWord(_ word: String) -> Bool {
        let lowercased = word.lowercased()
        return WordList.allValidWords.contains(lowercased)
    }

    /// Check if a word can be a target word (from curated list)
    static func isTargetWord(_ word: String) -> Bool {
        let lowercased = word.lowercased()
        return WordList.targetWords.contains(lowercased)
    }

    // MARK: - Feedback Calculation

    /// Calculate feedback for each letter in a guess compared to the target word.
    /// Handles duplicate letters correctly per Wordle rules.
    static func calculateFeedback(guess: String, answer: String) -> [LetterState] {
        let guessChars = Array(guess.lowercased())
        let answerChars = Array(answer.lowercased())

        guard guessChars.count == 5 && answerChars.count == 5 else {
            return Array(repeating: .absent, count: 5)
        }

        var feedback: [LetterState] = Array(repeating: .absent, count: 5)
        var answerCharCounts: [Character: Int] = [:]

        // Count characters in answer
        for char in answerChars {
            answerCharCounts[char, default: 0] += 1
        }

        // First pass: Mark exact matches (correct)
        for i in 0..<5 {
            if guessChars[i] == answerChars[i] {
                feedback[i] = .correct
                answerCharCounts[guessChars[i], default: 0] -= 1
            }
        }

        // Second pass: Mark present letters (wrong position but in word)
        for i in 0..<5 {
            if feedback[i] == .correct {
                continue
            }

            let char = guessChars[i]
            if answerCharCounts[char, default: 0] > 0 {
                feedback[i] = .present
                answerCharCounts[char, default: 0] -= 1
            } else {
                feedback[i] = .absent
            }
        }

        return feedback
    }

    // MARK: - Hard Mode Validation

    /// Validate a guess against hard mode rules (must use all revealed hints)
    static func validateHardMode(
        guess: String,
        previousGuesses: [(word: String, feedback: [LetterState])]
    ) -> (valid: Bool, violation: String?) {

        let guessChars = Array(guess.lowercased())

        for (prevWord, feedback) in previousGuesses {
            let prevChars = Array(prevWord.lowercased())

            for i in 0..<5 {
                // Check correct letters stay in position
                if feedback[i] == .correct {
                    if guessChars[i] != prevChars[i] {
                        return (false, "\(ordinal(i + 1)) letter must be \(prevChars[i].uppercased())")
                    }
                }

                // Check present letters are included somewhere
                if feedback[i] == .present {
                    let char = prevChars[i]
                    if !guessChars.contains(char) {
                        return (false, "Guess must contain \(char.uppercased())")
                    }
                }
            }
        }

        return (true, nil)
    }

    /// Returns ordinal string for position (1st, 2nd, 3rd, 4th, 5th)
    private static func ordinal(_ n: Int) -> String {
        switch n {
        case 1: return "1st"
        case 2: return "2nd"
        case 3: return "3rd"
        default: return "\(n)th"
        }
    }

    // MARK: - Daily Word Selection

    /// Get the daily word based on the current date
    static func dailyWord(for date: Date = Date()) -> String {
        let calendar = Calendar.current
        let components = DateComponents(year: 2024, month: 1, day: 1)
        guard let epoch = calendar.date(from: components) else {
            return WordList.targetWords.first ?? "apple"
        }

        let daysSinceEpoch = calendar.dateComponents([.day], from: epoch, to: date).day ?? 0
        let index = abs(daysSinceEpoch) % WordList.targetWords.count
        return WordList.targetWords[index]
    }

    /// Get a random word for practice mode
    static func randomWord() -> String {
        WordList.targetWords.randomElement() ?? "apple"
    }
}
