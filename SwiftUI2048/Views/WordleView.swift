//
//  WordleView.swift
//  SwiftUI2048
//
//  Main view for the Wordle game.
//

import SwiftUI
import Combine

struct WordleView: View {
    @ObservedObject private var gameLogic = WordleGameLogic()
    @State private var showStats = false
    @State private var lastGameStatus: WordleGameStatus = .playing
    @State private var inputText: String = ""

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
        .onReceive(Just(gameLogic.gameStatus)) { status in
            if status.isGameOver && !lastGameStatus.isGameOver {
                // Record game result
                switch status {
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
            lastGameStatus = status
        }
        .onReceive(Just(inputText)) { newValue in
            // Sync input text to game logic
            updateGameBoard(with: newValue)
        }
    }

    private var headerView: some View {
        HStack {
            // Stats button
            Button(action: { showStats = true }) {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 22))
                    .foregroundColor(.white)
                    .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 10, x: 0, y: 0)
            }
            .frame(width: 44, height: 44)

            Spacer()

            // Title (matching 2048 style)
            Text("WordGuess")
                .font(Font.system(size: 48).weight(.black))
                .foregroundColor(.white)
                .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 10, x: 0, y: 0)

            Spacer()

            // New game button
            Button(action: {
                withAnimation(.spring()) {
                    gameLogic.newGame()
                    inputText = ""
                }
            }) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 22))
                    .foregroundColor(.white)
                    .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 10, x: 0, y: 0)
            }
            .frame(width: 44, height: 44)
        }
        .padding(.horizontal, 16)
    }

    private var inputView: some View {
        VStack(spacing: 16) {
            // Text input field
            HStack {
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
                    .autocapitalization(.allCharacters)
                    .disableAutocorrection(true)
                    .disabled(gameLogic.gameStatus.isGameOver)
                    .onReceive(Just(inputText)) { _ in
                        // Limit to 5 characters and uppercase only letters
                        let filtered = inputText.uppercased().filter { $0.isLetter }
                        if filtered.count > 5 {
                            inputText = String(filtered.prefix(5))
                        } else if filtered != inputText {
                            inputText = filtered
                        }
                    }

                // Submit button
                Button(action: submitGuess) {
                    Text("GUESS")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(
                            LinearGradient(
                                gradient: Gradient(colors: [
                                    Color(red: 0.50, green: 0.98, blue: 0.00),
                                    Color(red: 0.00, green: 0.80, blue: 0.00)
                                ]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .cornerRadius(8)
                        .shadow(color: Color(red: 0.00, green: 0.80, blue: 0.00, opacity: 0.5), radius: 6, x: 0, y: 0)
                }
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
