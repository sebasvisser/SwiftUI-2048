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

    var body: some View {
        ZStack {
            // Background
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

                // Keyboard
                WordleKeyboardView(gameLogic: gameLogic)
                    .padding(.bottom, 16)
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
    }

    private var headerView: some View {
        HStack {
            // Stats button
            Button(action: { showStats = true }) {
                Image(systemName: "chart.bar.fill")
                    .font(.system(size: 22))
                    .foregroundColor(.white)
            }
            .frame(width: 44, height: 44)

            Spacer()

            // Title
            Text("WordGuess")
                .font(Font.system(size: 32).weight(.black))
                .foregroundColor(.white)
                .shadow(color: Color(red: 0.18, green: 0.55, blue: 0.34, opacity: 0.5), radius: 10, x: 0, y: 0)

            Spacer()

            // New game button
            Button(action: {
                withAnimation(.spring()) {
                    gameLogic.newGame()
                }
            }) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 22))
                    .foregroundColor(.white)
            }
            .frame(width: 44, height: 44)
        }
        .padding(.horizontal, 16)
    }
}

#if DEBUG
struct WordleView_Previews: PreviewProvider {
    static var previews: some View {
        WordleView()
    }
}
#endif
