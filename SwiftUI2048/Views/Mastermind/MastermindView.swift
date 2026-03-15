//
//  MastermindView.swift
//  SwiftUI2048
//
//  Main view for the Mastermind code-breaking game.
//

// MARK: - Compass Design System Migration TODOs
//
// TODO: [Compass] Replace all hardcoded colors with Color.Compass.* tokens:
//   - Background gradient → Color.Compass.surfacePrimary
//   - .white.opacity(0.5/0.6) labels → Color.Compass.textSecondary
//   - .white text → Color.Compass.textPrimary
//   - .white.opacity(0.05/0.08/0.1) surfaces → Color.Compass.surfaceElevated
//   - .white.opacity(0.1/0.2/0.3) borders → Color.Compass.borderDefault
//   - Purple shadow Color(red:0.48,green:0.17,blue:0.50) → Color.Compass.interactivePrimary
//   - Green success Color(red:0.2,green:0.8,blue:0.4) → Color.Compass.olive
//   - Red error Color(red:0.9,green:0.3,blue:0.3) → Color.Compass.coral
//   - Orange feedback Color(red:0.96,green:0.63,blue:0.38) → Color.Compass.terracotta
//
// TODO: [Compass] Replace all hardcoded fonts with Font.Compass.* tokens:
//   - .system(size:28).weight(.black) title → Font.Compass.sectionTitle
//   - .system(size:24).weight(.black) stats → Font.Compass.cardTitle
//   - .system(size:10/12,weight:.bold) labels → Font.Compass.eyebrow
//   - .system(size:14/16,weight:.bold) buttons → Font.Compass.body
//   - .system(size:18,weight:.bold) "?" → Font.Compass.body
//
// TODO: [Compass] Replace hardcoded spacing with CGFloat.Compass.* tokens:
//   - padding(.top, 8) → .padding(.top, .Compass.sm)
//   - padding(.bottom, 12) → .padding(.bottom, .Compass.md)
//   - padding(.bottom, 32) → .padding(.bottom, 2 * .Compass.base)
//   - padding(.horizontal, 16) → .padding(.horizontal, .Compass.base)
//   - padding(.horizontal, 20) → .padding(.horizontal, .Compass.lg)
//   - spacing: 8 → .Compass.sm, spacing: 12 → .Compass.md, spacing: 16 → .Compass.base
//
// TODO: [Compass] Replace hardcoded corner radii with CGFloat.CompassRadius.* tokens:
//   - cornerRadius: 10 → .CompassRadius.sm
//   - cornerRadius: 12 → .CompassRadius.md
//   - cornerRadius: 16 → .CompassRadius.lg
//
// TODO: [Compass] Replace shadows with .compassShadow() modifier:
//   - .shadow(color:..., radius: 4) → .compassShadow(.sm)
//   - .shadow(color:..., radius: 6) → .compassShadow(.md)
//   - .shadow(color:..., radius: 10) → .compassShadow(.lg)
//
// TODO: [Compass] Replace animations with Animation.Compass.* tokens:
//   - .spring(response:0.2, dampingFraction:0.6) → Animation.Compass.snappy
//   - .spring(response:0.3, dampingFraction:0.6) → Animation.Compass.standard
//   - .spring() → Animation.Compass.standard
//   - .easeInOut(duration:0.2) → Animation.Compass.snappy
//
// TODO: [Compass] Add haptic feedback (.sensoryFeedback):
//   - On color selection → .sensoryFeedback(.selection)
//   - On guess submission → .sensoryFeedback(.impact)
//   - On win → .sensoryFeedback(.success)
//   - On loss → .sensoryFeedback(.error)
//   - On clear guess → .sensoryFeedback(.warning)
//
// TODO: [Compass/Theme] Mastermind peg colors could adopt Mediterranean palette:
//   - Red peg → Color.Compass.coral (sun-bleached terracotta)
//   - Orange peg → Color.Compass.terracotta (warm clay)
//   - Yellow peg → Color.Compass.gold (Mediterranean sunlight)
//   - Green peg → Color.Compass.olive (olive grove green)
//   - Blue peg → Aegean blue from Color.Compass.interactivePrimary
//   - Purple peg → deep Mediterranean twilight variant
//

import SwiftUI

struct MastermindView: View {
    @State private var gameLogic = MastermindGameLogic()
    @State private var showingSecretCode = false

    var body: some View {
        ZStack {
            // TODO: [Compass] Replace with Color.Compass.surfacePrimary gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.10, green: 0.12, blue: 0.16),
                    Color(red: 0.15, green: 0.17, blue: 0.22)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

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
            // TODO: [Compass] spacing: 2 → .Compass.xxs
            VStack(alignment: .leading, spacing: 2) {
                Text("STREAK")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textSecondary
                Text("\(gameLogic.currentStreak)")
                    .font(Font.system(size: 24).weight(.black)) // TODO: [Compass] → Font.Compass.cardTitle
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            // TODO: [Compass] spacing: 2 → .Compass.xxs
            VStack(spacing: 2) {
                Text("Mastermind")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] → Font.Compass.sectionTitle
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color(red: 0.48, green: 0.17, blue: 0.50, opacity: 0.5), radius: 10) // TODO: [Compass] → .compassShadow(.lg)

                Text(statusText)
                    .font(.system(size: 12, weight: .medium)) // TODO: [Compass] → Font.Compass.eyebrow
                    .foregroundColor(statusColor)
            }

            Spacer()

            // Games won
            // TODO: [Compass] spacing: 2 → .Compass.xxs
            VStack(alignment: .trailing, spacing: 2) {
                Text("WON")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textSecondary
                Text("\(gameLogic.gamesWon)")
                    .font(Font.system(size: 24).weight(.black)) // TODO: [Compass] → Font.Compass.cardTitle
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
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

    // TODO: [Compass] Replace hardcoded status colors with Compass tokens
    private var statusColor: Color {
        switch gameLogic.gameResult {
        case .playing:
            return .white.opacity(0.6) // TODO: [Compass] → Color.Compass.textSecondary
        case .won:
            return Color(red: 0.2, green: 0.8, blue: 0.4) // TODO: [Compass] → Color.Compass.olive
        case .lost:
            return Color(red: 0.9, green: 0.3, blue: 0.3) // TODO: [Compass] → Color.Compass.coral
        }
    }

    // MARK: - Secret Code View

    // TODO: [Compass] spacing: 8 → .Compass.sm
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
                        .fill(Color.white.opacity(0.1)) // TODO: [Compass] → Color.Compass.surfaceElevated
                        .frame(width: 36, height: 36)
                        .overlay(
                            Text("?")
                                .font(.system(size: 18, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                                .foregroundColor(.white.opacity(0.3)) // TODO: [Compass] → Color.Compass.textSecondary
                        )
                }
            }

            // Peek button
            if gameLogic.gameResult == .playing {
                Button(action: {
                    withAnimation(.easeInOut(duration: 0.2)) { // TODO: [Compass] → Animation.Compass.snappy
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
        .padding(.vertical, 12) // TODO: [Compass] → .Compass.md
        .padding(.horizontal, 20) // TODO: [Compass] → .Compass.lg
        .background(
            RoundedRectangle(cornerRadius: 12) // TODO: [Compass] → .CompassRadius.md
                .fill(Color.white.opacity(0.05)) // TODO: [Compass] → Color.Compass.surfaceElevated
        )
    }

    // MARK: - Current Guess Row

    // TODO: [Compass] Add .sensoryFeedback(.selection) on color removal tap
    private var currentGuessRow: some View {
        HStack(spacing: 12) { // TODO: [Compass] → .Compass.md
            // Guess slots
            HStack(spacing: 8) { // TODO: [Compass] → .Compass.sm
                ForEach(0..<MastermindGameLogic.codeLength, id: \.self) { index in
                    Button(action: {
                        if gameLogic.currentGuess[index] != nil {
                            withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) { // TODO: [Compass] → Animation.Compass.snappy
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
            // TODO: [Compass] Add .sensoryFeedback(.impact) on submit, .sensoryFeedback(.success) on win, .sensoryFeedback(.error) on loss
            Button(action: {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { // TODO: [Compass] → Animation.Compass.standard
                    gameLogic.submitGuess()
                }
            }) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(
                        gameLogic.isGuessComplete
                            ? Color(red: 0.2, green: 0.8, blue: 0.4) // TODO: [Compass] → Color.Compass.olive
                            : Color.white.opacity(0.2) // TODO: [Compass] → Color.Compass.textSecondary
                    )
            }
            .disabled(!gameLogic.isGuessComplete)

            // Feedback placeholder
            feedbackView(perfect: 0, almostPerfect: 0, isPlaceholder: true)
                .accessibilityLabel(Text("Feedback: 0 Perfect, 0 Almost-Perfect"))
        }
        .padding(.vertical, 8) // TODO: [Compass] → .Compass.sm
        .padding(.horizontal, 12) // TODO: [Compass] → .Compass.md
        .background(
            RoundedRectangle(cornerRadius: 12) // TODO: [Compass] → .CompassRadius.md
                .fill(Color.white.opacity(0.08)) // TODO: [Compass] → Color.Compass.surfaceElevated
                .overlay(
                    RoundedRectangle(cornerRadius: 12) // TODO: [Compass] → .CompassRadius.md
                        .stroke(Color(red: 0.48, green: 0.17, blue: 0.50).opacity(0.5), lineWidth: 1) // TODO: [Compass] → Color.Compass.interactivePrimary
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
            feedbackView(perfect: guess.perfectPegs, almostPerfect: guess.almostPerfectPegs, isPlaceholder: false)
                .accessibilityLabel(Text("Feedback: \(guess.perfectPegs) Perfect, \(guess.almostPerfectPegs) Almost-Perfect"))
        }
        .padding(.vertical, 8) // TODO: [Compass] → .Compass.sm
        .padding(.horizontal, 12) // TODO: [Compass] → .Compass.md
        .background(
            RoundedRectangle(cornerRadius: 12) // TODO: [Compass] → .CompassRadius.md
                .fill(Color.white.opacity(0.03)) // TODO: [Compass] → Color.Compass.surfaceElevated
        )
    }

    // MARK: - Feedback View

    private func feedbackView(perfect: Int, almostPerfect: Int, isPlaceholder: Bool) -> some View {
        let totalPegs = MastermindGameLogic.codeLength
        let emptyPegs = totalPegs - perfect - almostPerfect

        // Colors: Green for Perfect pegs, Orange for Almost-Perfect pegs
        let perfectColor = Color(red: 0.2, green: 0.8, blue: 0.4) // TODO: [Compass] → Color.Compass.olive
        let almostPerfectColor = Color(red: 0.96, green: 0.63, blue: 0.38) // TODO: [Compass] → Color.Compass.terracotta

        return LazyVGrid(columns: [
            GridItem(.fixed(14), spacing: 4),
            GridItem(.fixed(14), spacing: 4)
        ], spacing: 4) {
            ForEach(0..<perfect, id: \.self) { _ in
                Circle()
                    .fill(isPlaceholder ? Color.white.opacity(0.1) : perfectColor)
                    .frame(width: 12, height: 12)
                    .overlay(
                        Circle()
                            .stroke(Color.white.opacity(0.4), lineWidth: 0.5)
                    )
                    .shadow(color: perfectColor.opacity(0.5), radius: 2)
            }
            ForEach(0..<almostPerfect, id: \.self) { _ in
                Circle()
                    .fill(isPlaceholder ? Color.white.opacity(0.1) : almostPerfectColor)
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

    // TODO: [Compass] Add .sensoryFeedback(.selection) on color pick
    private var colorPalette: some View {
        HStack(spacing: 12) { // TODO: [Compass] → .Compass.md
            ForEach(MastermindColor.allCases) { color in
                Button(action: {
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.6)) { // TODO: [Compass] → Animation.Compass.snappy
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
                        .shadow(color: color.color.opacity(0.5), radius: 6) // TODO: [Compass] → .compassShadow(.md)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 12) // TODO: [Compass] → .Compass.md
        .padding(.horizontal, 16) // TODO: [Compass] → .Compass.base
        .background(
            RoundedRectangle(cornerRadius: 16) // TODO: [Compass] → .CompassRadius.lg
                .fill(Color.white.opacity(0.05)) // TODO: [Compass] → Color.Compass.surfaceElevated
        )
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        HStack(spacing: 16) {
            // Clear button
            // TODO: [Compass] Add .sensoryFeedback(.warning) on clear
            if gameLogic.gameResult == .playing {
                Button(action: {
                    withAnimation(.spring()) { // TODO: [Compass] → Animation.Compass.standard
                        gameLogic.clearCurrentGuess()
                    }
                }) {
                    HStack(spacing: 6) { // TODO: [Compass] → spacing not in scale, use .Compass.sm - .Compass.xs
                        Image(systemName: "xmark.circle")
                            .font(.system(size: 14, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                        Text("Clear")
                            .font(.system(size: 14, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                    }
                    .foregroundColor(.white.opacity(0.7)) // TODO: [Compass] → Color.Compass.textSecondary
                    .padding(.horizontal, 16) // TODO: [Compass] → .Compass.base
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 10) // TODO: [Compass] → .CompassRadius.sm
                            .fill(Color.white.opacity(0.1)) // TODO: [Compass] → Color.Compass.surfaceElevated
                    )
                }
            }

            // Difficulty picker
            // TODO: [Compass] Style menu label with Compass tokens below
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
                        .font(.system(size: 14, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                    Text(gameLogic.difficulty.rawValue)
                        .font(.system(size: 14, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                }
                .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                .padding(.horizontal, 16) // TODO: [Compass] → .Compass.base
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10) // TODO: [Compass] → .CompassRadius.sm
                        .fill(Color.white.opacity(0.1)) // TODO: [Compass] → Color.Compass.surfaceElevated
                )
            }

            // New Game button
            Button(action: {
                withAnimation(.spring()) { // TODO: [Compass] → Animation.Compass.standard
                    showingSecretCode = false
                    gameLogic.newGame()
                }
            }) {
                HStack(spacing: 8) { // TODO: [Compass] → .Compass.sm
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 16, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                    Text("New")
                        .font(.system(size: 16, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                }
                .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                .padding(.horizontal, 20) // TODO: [Compass] → .Compass.lg
                .padding(.vertical, 12) // TODO: [Compass] → .Compass.md
            }
            .buttonStyle(.glass)
        }
    }
}

#Preview {
    MastermindView()
}
