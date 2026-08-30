//
//  MastermindView.swift
//  SwiftUI2048
//
//  Main view for the Mastermind code-breaking game.
//  Uses Compass Design System tokens for all visual styling.
//

import SwiftUI

struct MastermindView: View {
    @State private var gameLogic = MastermindGameLogic()
    @State private var showingSecretCode = false

    var body: some View {
        ZStack {
            Color.Compass.surfacePrimary
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, .Compass.sm)
                    .padding(.bottom, .Compass.md)

                // Secret code (hidden or revealed)
                secretCodeView
                    .padding(.bottom, .Compass.md)

                // Game board with guesses
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: .Compass.sm) {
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
                        .padding(.horizontal, .Compass.base)
                    }
                }

                Spacer()

                // Color palette
                if gameLogic.gameResult == .playing {
                    colorPalette
                        .padding(.bottom, .Compass.sm)
                }

                // Bottom controls
                bottomView
                    .padding(.bottom, .Compass.xxl)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Stats
            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text("STREAK")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.currentStreak)")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            VStack(spacing: .Compass.xxs) {
                Text("Codebreaker")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .compassShadow(.lg)

                Text(statusText)
                    .font(.Compass.eyebrow)
                    .foregroundStyle(statusColor)
            }

            Spacer()

            // Games won
            VStack(alignment: .trailing, spacing: .Compass.xxs) {
                Text("WON")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.gamesWon)")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, .Compass.base)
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
            return Color.Compass.textSecondary
        case .won:
            return Color.Compass.olive
        case .lost:
            return Color.Compass.coral
        }
    }

    // MARK: - Secret Code View

    private var secretCodeView: some View {
        HStack(spacing: .Compass.sm) {
            ForEach(0..<MastermindGameLogic.codeLength, id: \.self) { index in
                if showingSecretCode || gameLogic.gameResult != .playing {
                    // Show actual code
                    Circle()
                        .fill(gameLogic.secretCode[index].color)
                        .frame(width: 36, height: 36)
                        .overlay(
                            Circle()
                                .stroke(Color.Compass.borderDefault, lineWidth: 1)
                        )
                        .compassShadow(.sm)
                } else {
                    // Hidden code
                    Circle()
                        .fill(Color.Compass.surfaceElevated)
                        .frame(width: 36, height: 36)
                        .overlay(
                            Text("?")
                                .font(.Compass.body)
                                .foregroundStyle(Color.Compass.textSecondary)
                        )
                }
            }

            // Peek button
            if gameLogic.gameResult == .playing {
                Button(action: {
                    withAnimation(Animation.Compass.snappy) {
                        showingSecretCode.toggle()
                    }
                }) {
                    Image(systemName: showingSecretCode ? "eye.fill" : "eye.slash")
                        .font(.Compass.bodySmall)
                        .foregroundStyle(Color.Compass.textSecondary)
                }
                .padding(.leading, .Compass.sm)
            }
        }
        .padding(.vertical, .Compass.md)
        .padding(.horizontal, .Compass.lg)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceElevated)
        )
    }

    // MARK: - Current Guess Row

    private var currentGuessRow: some View {
        HStack(spacing: .Compass.md) {
            // Guess slots
            HStack(spacing: .Compass.sm) {
                ForEach(0..<MastermindGameLogic.codeLength, id: \.self) { index in
                    Button(action: {
                        if gameLogic.currentGuess[index] != nil {
                            withAnimation(Animation.Compass.snappy) {
                                gameLogic.removeColor(at: index)
                            }
                        }
                    }) {
                        Circle()
                            .fill(gameLogic.currentGuess[index]?.color ?? Color.Compass.surfaceElevated)
                            .frame(width: 44, height: 44)
                            .overlay(
                                Circle()
                                    .stroke(
                                        gameLogic.currentGuess[index] != nil
                                            ? Color.Compass.borderDefault
                                            : Color.Compass.borderSubtle,
                                        lineWidth: 2
                                    )
                            )
                            .compassShadow(.sm)
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()

            // Submit button
            Button(action: {
                withAnimation(Animation.Compass.standard) {
                    gameLogic.submitGuess()
                }
            }) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(
                        gameLogic.isGuessComplete
                            ? Color.Compass.olive
                            : Color.Compass.textTertiary
                    )
            }
            .disabled(!gameLogic.isGuessComplete)

            // Feedback placeholder
            feedbackView(perfect: 0, almostPerfect: 0, isPlaceholder: true)
                .accessibilityLabel(Text("Feedback: 0 Perfect, 0 Almost-Perfect"))
        }
        .padding(.vertical, .Compass.sm)
        .padding(.horizontal, .Compass.md)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceElevated)
                .overlay(
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .stroke(Color.Compass.interactivePrimary.opacity(0.5), lineWidth: 1)
                )
        )
    }

    // MARK: - Guess Row

    private func guessRow(_ guess: MastermindGuess) -> some View {
        HStack(spacing: .Compass.md) {
            // Guess colors
            HStack(spacing: .Compass.sm) {
                ForEach(0..<guess.colors.count, id: \.self) { index in
                    Circle()
                        .fill(guess.colors[index].color)
                        .frame(width: 44, height: 44)
                        .overlay(
                            Circle()
                                .stroke(Color.Compass.borderSubtle, lineWidth: 1)
                        )
                }
            }

            Spacer()

            // Empty space for alignment
            Circle()
                .fill(Color.clear)
                .frame(width: 36, height: 36)

            // Feedback pegs
            feedbackView(perfect: guess.perfectPegs, almostPerfect: guess.almostPerfectPegs, isPlaceholder: false)
                .accessibilityLabel(Text("Feedback: \(guess.perfectPegs) Perfect, \(guess.almostPerfectPegs) Almost-Perfect"))
        }
        .padding(.vertical, .Compass.sm)
        .padding(.horizontal, .Compass.md)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceSecondary)
        )
    }

    // MARK: - Feedback View

    private func feedbackView(perfect: Int, almostPerfect: Int, isPlaceholder: Bool) -> some View {
        let totalPegs = MastermindGameLogic.codeLength
        let emptyPegs = totalPegs - perfect - almostPerfect

        let perfectColor = Color.Compass.olive
        let almostPerfectColor = Color.Compass.gold

        return LazyVGrid(columns: [
            GridItem(.fixed(14), spacing: .Compass.xs),
            GridItem(.fixed(14), spacing: .Compass.xs)
        ], spacing: .Compass.xs) {
            ForEach(0..<perfect, id: \.self) { _ in
                Circle()
                    .fill(isPlaceholder ? Color.Compass.surfaceElevated : perfectColor)
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(Color.Compass.borderDefault, lineWidth: 0.5)
                    )
                    .compassShadow(.sm)
            }
            ForEach(0..<almostPerfect, id: \.self) { _ in
                Circle()
                    .fill(isPlaceholder ? Color.Compass.surfaceElevated : almostPerfectColor)
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(Color.Compass.borderSubtle, lineWidth: 0.5)
                    )
            }
            ForEach(0..<emptyPegs, id: \.self) { _ in
                Circle()
                    .fill(Color.Compass.surfaceElevated)
                    .frame(width: 12, height: 12)
            }
        }
        .frame(width: 36, height: 36)
    }

    // MARK: - Color Palette

    private var colorPalette: some View {
        HStack(spacing: .Compass.md) {
            ForEach(MastermindColor.allCases) { color in
                Button(action: {
                    withAnimation(Animation.Compass.snappy) {
                        gameLogic.selectColor(color)
                    }
                }) {
                    Circle()
                        .fill(color.color)
                        .frame(width: 48, height: 48)
                        .overlay(
                            Circle()
                                .stroke(Color.Compass.borderDefault, lineWidth: 2)
                        )
                        .compassShadow(.md)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, .Compass.md)
        .padding(.horizontal, .Compass.base)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.lg)
                .fill(Color.Compass.surfaceElevated)
        )
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        HStack(spacing: .Compass.base) {
            // Clear button
            if gameLogic.gameResult == .playing {
                Button(action: {
                    withAnimation(Animation.Compass.standard) {
                        gameLogic.clearCurrentGuess()
                    }
                }) {
                    HStack(spacing: .Compass.xs) {
                        Image(systemName: "xmark.circle")
                            .font(.Compass.body)
                        Text("Clear")
                            .font(.Compass.body)
                    }
                    .foregroundStyle(Color.Compass.textSecondary)
                    .padding(.horizontal, .Compass.base)
                    .padding(.vertical, .Compass.md)
                    .background(
                        RoundedRectangle(cornerRadius: .CompassRadius.sm)
                            .fill(Color.Compass.surfaceElevated)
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
                HStack(spacing: .Compass.xs) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.Compass.body)
                    Text(gameLogic.difficulty.rawValue)
                        .font(.Compass.body)
                }
                .foregroundStyle(Color.Compass.textPrimary)
                .padding(.horizontal, .Compass.base)
                .padding(.vertical, .Compass.md)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.sm)
                        .fill(Color.Compass.surfaceElevated)
                )
            }

            // New Game button
            Button(action: {
                withAnimation(Animation.Compass.standard) {
                    showingSecretCode = false
                    gameLogic.newGame()
                }
            }) {
                HStack(spacing: .Compass.sm) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.Compass.body)
                    Text("New")
                        .font(.Compass.body)
                }
                .foregroundStyle(Color.Compass.textPrimary)
                .padding(.horizontal, .Compass.lg)
                .padding(.vertical, .Compass.md)
            }
            .buttonStyle(.glass)
        }
    }
}

#Preview {
    MastermindView()
}
