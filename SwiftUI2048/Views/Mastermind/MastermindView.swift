//
//  MastermindView.swift
//  SwiftUI2048
//
//  Main view for the Mastermind code-breaking game.
//

import SwiftUI

struct MastermindView: View {
    @StateObject private var gameLogic = MastermindGameLogic()
    @State private var showingSecretCode = false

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
                    .padding(.bottom, 12)

                // Secret code (hidden or revealed)
                secretCodeView
                    .padding(.bottom, 12)

                // Game board with guesses
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 8) {
                            // Current guess input
                            if gameLogic.gameResult == .playing {
                                currentGuessRow
                                    .id("currentGuess")
                            }

                            // Previous guesses
                            ForEach(gameLogic.guesses) { guess in
                                guessRow(guess)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }

                Spacer()

                // Color palette
                if gameLogic.gameResult == .playing {
                    colorPalette
                        .padding(.bottom, 8)
                }

                // Bottom controls
                bottomView
                    .padding(.bottom, 32)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Stats
            VStack(alignment: .leading, spacing: 2) {
                Text("STREAK")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(gameLogic.currentStreak)")
                    .font(Font.system(size: 24).weight(.black))
                    .foregroundColor(.white)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            VStack(spacing: 2) {
                Text("Mastermind")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(.white)
                    .shadow(color: Color(red: 0.48, green: 0.17, blue: 0.50, opacity: 0.5), radius: 10)

                Text(statusText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(statusColor)
            }

            Spacer()

            // Games won
            VStack(alignment: .trailing, spacing: 2) {
                Text("WON")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(gameLogic.gamesWon)")
                    .font(Font.system(size: 24).weight(.black))
                    .foregroundColor(.white)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, 16)
    }

    private var statusText: String {
        switch gameLogic.gameResult {
        case .playing:
            return "\(gameLogic.remainingGuesses) guesses left"
        case .won(let attempts):
            return "Cracked in \(attempts)!"
        case .lost:
            return "Code not cracked"
        }
    }

    private var statusColor: Color {
        switch gameLogic.gameResult {
        case .playing:
            return .white.opacity(0.6)
        case .won:
            return Color(red: 0.2, green: 0.8, blue: 0.4)
        case .lost:
            return Color(red: 0.9, green: 0.3, blue: 0.3)
        }
    }

    // MARK: - Secret Code View

    private var secretCodeView: some View {
        HStack(spacing: 8) {
            ForEach(0..<MastermindGameLogic.codeLength, id: \.self) { index in
                if showingSecretCode || gameLogic.gameResult != .playing {
                    // Show actual code
                    Circle()
                        .fill(gameLogic.secretCode[index].color)
                        .frame(width: 36, height: 36)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.3), lineWidth: 1)
                        )
                        .shadow(color: gameLogic.secretCode[index].color.opacity(0.5), radius: 4)
                } else {
                    // Hidden code
                    Circle()
                        .fill(Color.white.opacity(0.1))
                        .frame(width: 36, height: 36)
                        .overlay(
                            Text("?")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(.white.opacity(0.3))
                        )
                }
            }

            // Peek button
            if gameLogic.gameResult == .playing {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showingSecretCode.toggle()
                    }
                }) {
                    Image(systemName: showingSecretCode ? "eye.fill" : "eye.slash")
                        .font(.system(size: 14))
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding(.leading, 8)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 20)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.05))
        )
    }

    // MARK: - Current Guess Row

    private var currentGuessRow: some View {
        HStack(spacing: 12) {
            // Guess slots
            HStack(spacing: 8) {
                ForEach(0..<MastermindGameLogic.codeLength, id: \.self) { index in
                    Button(action: {
                        if gameLogic.currentGuess[index] != nil {
                            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                                gameLogic.removeColor(at: index)
                            }
                        }
                    }) {
                        Circle()
                            .fill(gameLogic.currentGuess[index]?.color ?? Color.white.opacity(0.1))
                            .frame(width: 44, height: 44)
                            .overlay(
                                Circle()
                                    .stroke(
                                        gameLogic.currentGuess[index] != nil
                                            ? Color.white.opacity(0.3)
                                            : Color.white.opacity(0.2),
                                        lineWidth: 2
                                    )
                            )
                            .shadow(
                                color: gameLogic.currentGuess[index]?.color.opacity(0.4) ?? Color.clear,
                                radius: 4
                            )
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()

            // Submit button
            Button(action: {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    gameLogic.submitGuess()
                }
            }) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(
                        gameLogic.isGuessComplete
                            ? Color(red: 0.2, green: 0.8, blue: 0.4)
                            : Color.white.opacity(0.2)
                    )
            }
            .disabled(!gameLogic.isGuessComplete)

            // Feedback placeholder
            feedbackView(black: 0, white: 0, isPlaceholder: true)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color(red: 0.48, green: 0.17, blue: 0.50).opacity(0.5), lineWidth: 1)
                )
        )
    }

    // MARK: - Guess Row

    private func guessRow(_ guess: MastermindGuess) -> some View {
        HStack(spacing: 12) {
            // Guess colors
            HStack(spacing: 8) {
                ForEach(0..<guess.colors.count, id: \.self) { index in
                    Circle()
                        .fill(guess.colors[index].color)
                        .frame(width: 44, height: 44)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.2), lineWidth: 1)
                        )
                }
            }

            Spacer()

            // Empty space for alignment
            Circle()
                .fill(Color.clear)
                .frame(width: 36, height: 36)

            // Feedback pegs
            feedbackView(black: guess.blackPegs, white: guess.whitePegs, isPlaceholder: false)
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.03))
        )
    }

    // MARK: - Feedback View

    private func feedbackView(black: Int, white: Int, isPlaceholder: Bool) -> some View {
        let totalPegs = MastermindGameLogic.codeLength
        let emptyPegs = totalPegs - black - white

        // Colors: Gold for exact match, Silver for color-only match
        let exactMatchColor = Color(red: 0.85, green: 0.65, blue: 0.13) // Gold
        let colorMatchColor = Color(red: 0.75, green: 0.75, blue: 0.75) // Silver/Light gray

        return LazyVGrid(columns: [
            GridItem(.fixed(14), spacing: 4),
            GridItem(.fixed(14), spacing: 4)
        ], spacing: 4) {
            ForEach(0..<black, id: \.self) { _ in
                Circle()
                    .fill(isPlaceholder ? Color.white.opacity(0.1) : exactMatchColor)
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.4), lineWidth: 0.5)
                    )
                    .shadow(color: exactMatchColor.opacity(0.5), radius: 2)
            }
            ForEach(0..<white, id: \.self) { _ in
                Circle()
                    .fill(isPlaceholder ? Color.white.opacity(0.1) : colorMatchColor)
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.3), lineWidth: 0.5)
                    )
            }
            ForEach(0..<emptyPegs, id: \.self) { _ in
                Circle()
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 12, height: 12)
            }
        }
        .frame(width: 36, height: 36)
    }

    // MARK: - Color Palette

    private var colorPalette: some View {
        HStack(spacing: 12) {
            ForEach(MastermindColor.allCases) { color in
                Button(action: {
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) {
                        gameLogic.selectColor(color)
                    }
                }) {
                    Circle()
                        .fill(color.color)
                        .frame(width: 48, height: 48)
                        .overlay(
                            Circle()
                                .stroke(Color.white.opacity(0.3), lineWidth: 2)
                        )
                        .shadow(color: color.color.opacity(0.5), radius: 6)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
        )
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        HStack(spacing: 16) {
            // Clear button
            if gameLogic.gameResult == .playing {
                Button(action: {
                    withAnimation(.spring()) {
                        gameLogic.clearCurrentGuess()
                    }
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "xmark.circle")
                            .font(.system(size: 14, weight: .bold))
                        Text("Clear")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundColor(.white.opacity(0.7))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.white.opacity(0.1))
                    )
                }
            }

            // Difficulty picker
            Menu {
                ForEach(MastermindDifficulty.allCases, id: \.self) { diff in
                    Button(action: {
                        gameLogic.difficulty = diff
                        gameLogic.newGame()
                    }) {
                        HStack {
                            Text(diff.rawValue)
                            if gameLogic.difficulty == diff {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 14, weight: .bold))
                    Text(gameLogic.difficulty.rawValue)
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.white.opacity(0.1))
                )
            }

            // New Game button
            Button(action: {
                withAnimation(.spring()) {
                    showingSecretCode = false
                    gameLogic.newGame()
                }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 16, weight: .bold))
                    Text("New")
                        .font(.system(size: 16, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
            .buttonStyle(.glass)
        }
    }
}

#if DEBUG
struct MastermindView_Previews: PreviewProvider {
    static var previews: some View {
        MastermindView()
    }
}
#endif
