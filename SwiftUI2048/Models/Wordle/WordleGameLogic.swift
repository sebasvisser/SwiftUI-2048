//
//  WordleGameLogic.swift
//  SwiftUI2048
//
//  Main game state and logic for Wordle.
//

import Foundation
import SwiftUI

final class WordleGameLogic: ObservableObject {

    // MARK: - Published State

    @Published private(set) var board: [WordleRow] = []
    @Published private(set) var currentRow: Int = 0
    @Published private(set) var currentCol: Int = 0
    @Published private(set) var gameStatus: WordleGameStatus = .playing
    @Published private(set) var keyboardStates: [Character: LetterState] = [:]
    @Published private(set) var shakeCurrentRow: Bool = false
    @Published private(set) var revealingRow: Int? = nil
    @Published var toastMessage: ToastMessage? = nil

    // MARK: - Game Configuration

    @Published var gameMode: WordleGameMode = .practice
    @Published var hardMode: Bool = false

    // MARK: - Private State

    private var targetWord: String = ""
    private var guessHistory: [(word: String, feedback: [LetterState])] = []

    // MARK: - Constants

    private let maxRows = 6
    private let maxCols = 5

    // MARK: - Initialization

    init() {
        newGame()
    }

    // MARK: - Public Methods

    func newGame() {
        board = (0..<maxRows).map { _ in WordleRow() }
        currentRow = 0
        currentCol = 0
        gameStatus = .playing
        keyboardStates = [:]
        shakeCurrentRow = false
        revealingRow = nil
        toastMessage = nil
        guessHistory = []

        targetWord = gameMode == .daily
            ? WordValidator.dailyWord()
            : WordValidator.randomWord()
    }

    func enterLetter(_ char: Character) {
        guard gameStatus == .playing else { return }
        guard currentCol < maxCols else { return }
        guard char.isLetter else { return }

        let uppercased = Character(char.uppercased())
        var updatedBoard = board
        updatedBoard[currentRow].letters[currentCol].character = uppercased
        updatedBoard[currentRow].letters[currentCol].state = .pending
        board = updatedBoard
        currentCol += 1
    }

    func deleteLetter() {
        guard gameStatus == .playing else { return }
        guard currentCol > 0 else { return }

        currentCol -= 1
        var updatedBoard = board
        updatedBoard[currentRow].letters[currentCol].character = nil
        updatedBoard[currentRow].letters[currentCol].state = .empty
        board = updatedBoard
    }

    /// Set a specific letter at a position in the current row (for text field input)
    func setLetter(at position: Int, character: Character?) {
        guard gameStatus == .playing else { return }
        guard position >= 0 && position < maxCols else { return }

        // Don't modify tiles that have already been evaluated (submitted)
        let currentState = board[currentRow].letters[position].state
        if currentState == .correct || currentState == .present || currentState == .absent {
            return
        }

        var updatedBoard = board
        if let char = character {
            let uppercased = Character(char.uppercased())
            updatedBoard[currentRow].letters[position].character = uppercased
            updatedBoard[currentRow].letters[position].state = .pending
        } else {
            updatedBoard[currentRow].letters[position].character = nil
            updatedBoard[currentRow].letters[position].state = .empty
        }
        board = updatedBoard

        // Update currentCol to match the last filled position + 1
        currentCol = board[currentRow].letters.lastIndex(where: { $0.character != nil }).map { $0 + 1 } ?? 0
    }

    func submitGuess() {
        guard gameStatus == .playing else { return }
        guard currentCol == maxCols else {
            showToast("Not enough letters")
            triggerShake()
            return
        }

        let guess = board[currentRow].word.lowercased()

        // Validate word is in dictionary
        guard WordValidator.isValidWord(guess) else {
            showToast("Not in word list")
            triggerShake()
            return
        }

        // Check for duplicate guess
        if guessHistory.contains(where: { $0.word.lowercased() == guess }) {
            showToast("Already tried")
            triggerShake()
            return
        }

        // Hard mode validation
        if hardMode {
            let validation = WordValidator.validateHardMode(guess: guess, previousGuesses: guessHistory)
            if !validation.valid {
                showToast(validation.violation ?? "Invalid guess")
                triggerShake()
                return
            }
        }

        // Calculate feedback
        let feedback = WordValidator.calculateFeedback(guess: guess, answer: targetWord)

        // Store guess history
        guessHistory.append((word: guess, feedback: feedback))

        // Apply feedback to board with reveal animation
        revealingRow = currentRow
        applyFeedback(feedback, toRow: currentRow)

        // Update keyboard states
        updateKeyboardStates(guess: guess, feedback: feedback)

        // Check win/lose conditions
        if feedback.allSatisfy({ $0 == .correct }) {
            // Win!
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                guard let self = self else { return }
                self.gameStatus = .won(attempts: self.currentRow + 1)
                self.revealingRow = nil
            }
        } else if currentRow >= maxRows - 1 {
            // Lose
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                guard let self = self else { return }
                self.gameStatus = .lost(answer: self.targetWord.uppercased())
                self.revealingRow = nil
            }
        } else {
            // Continue playing
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
                guard let self = self else { return }
                self.currentRow += 1
                self.currentCol = 0
                self.revealingRow = nil
            }
        }
    }

    // MARK: - Keyboard Input

    func handleKeyPress(_ key: String) {
        if key == "ENTER" || key == "⏎" {
            submitGuess()
        } else if key == "DEL" || key == "⌫" || key == "DELETE" {
            deleteLetter()
        } else if key.count == 1, let char = key.first {
            enterLetter(char)
        }
    }

    // MARK: - Private Methods

    private func applyFeedback(_ feedback: [LetterState], toRow row: Int) {
        // Create a copy to ensure @Published detects the change
        var updatedBoard = board
        for (index, state) in feedback.enumerated() {
            updatedBoard[row].letters[index].state = state
        }
        board = updatedBoard
    }

    private func updateKeyboardStates(guess: String, feedback: [LetterState]) {
        let guessChars = Array(guess.uppercased())

        for (index, char) in guessChars.enumerated() {
            let newState = feedback[index]
            let currentState = keyboardStates[char]

            // Only update if new state has higher priority
            if newState.priority > (currentState?.priority ?? 0) {
                keyboardStates[char] = newState
            }
        }
    }

    private func triggerShake() {
        shakeCurrentRow = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.shakeCurrentRow = false
        }
    }

    private func showToast(_ message: String) {
        toastMessage = ToastMessage(message: message)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            self?.toastMessage = nil
        }
    }

    // MARK: - Game Info

    var answer: String {
        targetWord.uppercased()
    }

    var attemptsMade: Int {
        currentRow + (gameStatus == .playing ? 0 : 1)
    }
}
