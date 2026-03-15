//
//  WordleView.swift
//  SwiftUI2048
//
//  Main view for the Wordle game.
//

import SwiftUI

struct WordleView: View {
    @StateObject private var gameLogic = WordleGameLogic()
    @State private var showStats = false
    @State private var inputText: String = ""
    @FocusState private var isInputFocused: Bool

    var body: some View {
        ZStack {
            Color.Compass.surfacePrimary
                .edgesIgnoringSafeArea(.all)

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, .Compass.sm)
                    .padding(.bottom, .Compass.base)

                // Game Board
                WordleBoardView(gameLogic: gameLogic)
                    .frame(maxHeight: 400)
                    .padding(.horizontal, .Compass.lg)

                Spacer(minLength: .Compass.lg)

                // Input area
                inputView
                    .padding(.horizontal, .Compass.lg)
                    .padding(.bottom, .Compass.xxl)
            }

            // Stats overlay
            if showStats {
                WordleStatsView(
                    isPresented: $showStats,
                    statistics: WordleStatisticsManager.shared.getStatistics(),
                    gameResult: gameLogic.gameStatus.isGameOver ? gameLogic.gameStatus : nil,
                    answer: gameLogic.answer,
                    onPlayAgain: {
                        gameLogic.newGame()
                        inputText = ""
                    }
                )
                .transition(.opacity)
                .animation(.Compass.standard, value: showStats)
            }
        }
        .wordleToast($gameLogic.toastMessage)
        .onChange(of: gameLogic.gameStatus) { oldStatus, newStatus in
            if newStatus.isGameOver && !oldStatus.isGameOver {
                // Record game result
                switch newStatus {
                case .won(let attempts):
                    WordleStatisticsManager.shared.recordGame(won: true, attempts: attempts)
                case .lost:
                    WordleStatisticsManager.shared.recordGame(won: false, attempts: nil)
                case .playing:
                    break
                }

                // Show stats after a delay
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                    showStats = true
                }
            }
        }
        .onChange(of: inputText) { _, newValue in
            // Sync input text to game logic
            updateGameBoard(with: newValue)
        }
    }

    private var headerView: some View {
        HStack {
            // Current streak / stats
            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text("STREAK")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textTertiary)
                Text("\(WordleStatisticsManager.shared.getStatistics().currentStreak)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .compassShadow(.md)
            }
            .frame(width: 70, alignment: .leading)
            .onTapGesture { showStats = true }

            Spacer()

            // Title
            Text("Wordle")
                .font(.Compass.heroTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .compassShadow(.lg)

            Spacer()

            // Best streak
            VStack(alignment: .trailing, spacing: .Compass.xxs) {
                Text("BEST")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textTertiary)
                Text("\(WordleStatisticsManager.shared.getStatistics().maxStreak)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .compassShadow(.md)
            }
            .frame(width: 70, alignment: .trailing)
            .onTapGesture { showStats = true }
        }
        .padding(.horizontal, .Compass.base)
    }

    private var inputView: some View {
        VStack(spacing: .Compass.base) {
            // Text input field
            HStack(spacing: .Compass.sm) {
                TextField("Enter 5-letter word", text: $inputText)
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .padding(.horizontal, .Compass.base)
                    .padding(.vertical, .Compass.md)
                    .background(
                        RoundedRectangle(cornerRadius: .CompassRadius.sm)
                            .fill(Color.Compass.surfaceElevated)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: .CompassRadius.sm)
                            .stroke(Color.Compass.borderDefault, lineWidth: 1)
                    )
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .disabled(gameLogic.gameStatus.isGameOver)
                    .focused($isInputFocused)
                    .onChange(of: inputText) { _, newValue in
                        // Limit to 5 characters and uppercase only letters
                        let filtered = newValue.uppercased().filter { $0.isLetter }
                        if filtered.count > 5 {
                            inputText = String(filtered.prefix(5))
                        } else if filtered != newValue {
                            inputText = filtered
                        }
                    }

                // Dismiss keyboard button
                if isInputFocused {
                    Button(action: { isInputFocused = false }) {
                        Image(systemName: "keyboard.chevron.compact.down")
                            .font(.Compass.body)
                            .foregroundStyle(Color.Compass.textPrimary)
                            .frame(width: 44, height: 44)
                            .glassEffect()
                    }
                }

                // Submit button
                Button(action: submitGuess) {
                    Text("GUESS")
                        .font(.Compass.bodySmall)
                        .foregroundStyle(Color.Compass.textPrimary)
                        .padding(.horizontal, .Compass.lg)
                        .padding(.vertical, .Compass.md)
                }
                .buttonStyle(.glass)
                .disabled(gameLogic.gameStatus.isGameOver || inputText.count != 5)
                .opacity(gameLogic.gameStatus.isGameOver || inputText.count != 5 ? 0.5 : 1.0)
            }
        }
    }

    private func updateGameBoard(with text: String) {
        // Clear current row letters
        for i in 0..<5 {
            if i < text.count {
                let index = text.index(text.startIndex, offsetBy: i)
                gameLogic.setLetter(at: i, character: text[index])
            } else {
                gameLogic.setLetter(at: i, character: nil)
            }
        }
    }

    private func submitGuess() {
        guard inputText.count == 5 else { return }
        gameLogic.submitGuess()
        // Clear input after submission
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            inputText = ""
        }
    }
}

#if DEBUG
struct WordleView_Previews: PreviewProvider {
    static var previews: some View {
        WordleView()
    }
}
#endif
