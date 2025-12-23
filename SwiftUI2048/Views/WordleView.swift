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
            // Background (matching 2048)
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.10, green: 0.12, blue: 0.16),
                    Color(red: 0.15, green: 0.17, blue: 0.22)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .edgesIgnoringSafeArea(.all)

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, 8)
                    .padding(.bottom, 16)

                // Game Board
                WordleBoardView(gameLogic: gameLogic)
                    .frame(maxHeight: 400)
                    .padding(.horizontal, 20)

                Spacer(minLength: 20)

                // Input area
                inputView
                    .padding(.horizontal, 20)
                    .padding(.bottom, 32)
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
                .animation(.easeInOut(duration: 0.2), value: showStats)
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
            VStack(alignment: .leading, spacing: 2) {
                Text("STREAK")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(WordleStatisticsManager.shared.getStatistics().currentStreak)")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(.white)
                    .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 8, x: 0, y: 0)
            }
            .frame(width: 70, alignment: .leading)
            .onTapGesture { showStats = true }

            Spacer()

            // Title (matching Flappy Bird style)
            Text("Wordle")
                .font(Font.system(size: 36).weight(.black))
                .foregroundColor(.white)
                .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 10, x: 0, y: 0)

            Spacer()

            // Best streak
            VStack(alignment: .trailing, spacing: 2) {
                Text("BEST")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(WordleStatisticsManager.shared.getStatistics().maxStreak)")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(.white)
                    .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 8, x: 0, y: 0)
            }
            .frame(width: 70, alignment: .trailing)
            .onTapGesture { showStats = true }
        }
        .padding(.horizontal, 16)
    }

    private var inputView: some View {
        VStack(spacing: 16) {
            // Text input field
            HStack(spacing: 8) {
                TextField("Enter 5-letter word", text: $inputText)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.1))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.white.opacity(0.3), lineWidth: 1)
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
                            .font(.system(size: 20))
                            .foregroundColor(.white)
                            .frame(width: 44, height: 44)
                            .glassEffect()
                    }
                }

                // Submit button
                Button(action: submitGuess) {
                    Text("GUESS")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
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
