//
//  WordleView.swift
//  SwiftUI2048
//
//  Main view for the Wordle game.
//

// TODO: [Compass Design System] Migration needed:
// - Background gradient → Color.Compass.surfacePrimary (adaptive light/dark, replaces hardcoded dark gradient)
// - Header fonts → Font.Compass.heroTitle (34pt Playfair Display) for title, Font.Compass.eyebrow (11pt Montserrat) for labels
// - Score fonts → Font.Compass.sectionTitle (28pt Playfair Display) for streak/best values
// - Input field font → Font.Compass.body (17pt Lato)
// - Button font → Font.Compass.bodySmall (15pt Lato) or Font.Compass.body
// - All .foregroundColor(.white) → Color.Compass.textPrimary
// - All .foregroundColor(.white.opacity(0.5)) → Color.Compass.textTertiary
// - Input background Color.white.opacity(0.1) → Color.Compass.surfaceElevated
// - Input border Color.white.opacity(0.3) → Color.Compass.borderDefault
// - Hardcoded spacing values → CGFloat.Compass.* tokens (8→sm, 16→base, 20→lg, 32→xxl)
// - cornerRadius(8) → CGFloat.CompassRadius.sm
// - Purple shadow Color(red:0.61...) → .compassShadow(.md) navy-based
// - .easeInOut animation → Animation.Compass.standard or .smooth
// - Add haptic feedback on guess submission and game over
// - Support light/dark adaptive theming (remove dark-only assumption)

import SwiftUI

struct WordleView: View {
    @StateObject private var gameLogic = WordleGameLogic()
    @State private var showStats = false
    @State private var inputText: String = ""
    @FocusState private var isInputFocused: Bool

    var body: some View {
        ZStack {
            // TODO: [Compass] Replace hardcoded gradient → Color.Compass.surfacePrimary (adaptive)
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.10, green: 0.12, blue: 0.16), // TODO: [Compass] → Color.Compass.surfacePrimary
                    Color(red: 0.15, green: 0.17, blue: 0.22)  // TODO: [Compass] → Color.Compass.surfacePrimary
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .edgesIgnoringSafeArea(.all)

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, 8)   // TODO: [Compass] → CGFloat.Compass.sm
                    .padding(.bottom, 16) // TODO: [Compass] → CGFloat.Compass.base

                // Game Board
                WordleBoardView(gameLogic: gameLogic)
                    .frame(maxHeight: 400)
                    .padding(.horizontal, 20) // TODO: [Compass] → CGFloat.Compass.lg

                Spacer(minLength: 20) // TODO: [Compass] → CGFloat.Compass.lg

                // Input area
                inputView
                    .padding(.horizontal, 20) // TODO: [Compass] → CGFloat.Compass.lg
                    .padding(.bottom, 32)   // TODO: [Compass] → CGFloat.Compass.xxl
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
                .animation(.easeInOut(duration: 0.2), value: showStats) // TODO: [Compass] → Animation.Compass.standard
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
            VStack(alignment: .leading, spacing: 2) { // TODO: [Compass] spacing → CGFloat.Compass.xxs
                Text("STREAK")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow (11pt Montserrat)
                    .foregroundColor(.white.opacity(0.5))   // TODO: [Compass] → Color.Compass.textTertiary
                Text("\(WordleStatisticsManager.shared.getStatistics().currentStreak)")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] → Font.Compass.sectionTitle (28pt Playfair Display)
                    .foregroundColor(.white)                     // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 8, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.md) navy-based
            }
            .frame(width: 70, alignment: .leading)
            .onTapGesture { showStats = true }

            Spacer()

            // Title (matching Flappy Bird style)
            Text("Wordle")
                .font(Font.system(size: 36).weight(.black)) // TODO: [Compass] → Font.Compass.heroTitle (34pt Playfair Display)
                .foregroundColor(.white)                     // TODO: [Compass] → Color.Compass.textPrimary
                .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 10, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.lg) navy-based

            Spacer()

            // Best streak
            VStack(alignment: .trailing, spacing: 2) { // TODO: [Compass] spacing → CGFloat.Compass.xxs
                Text("BEST")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow (11pt Montserrat)
                    .foregroundColor(.white.opacity(0.5))   // TODO: [Compass] → Color.Compass.textTertiary
                Text("\(WordleStatisticsManager.shared.getStatistics().maxStreak)")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] → Font.Compass.sectionTitle (28pt Playfair Display)
                    .foregroundColor(.white)                     // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 8, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.md) navy-based
            }
            .frame(width: 70, alignment: .trailing)
            .onTapGesture { showStats = true }
        }
        .padding(.horizontal, 16) // TODO: [Compass] → CGFloat.Compass.base
    }

    private var inputView: some View {
        VStack(spacing: 16) { // TODO: [Compass] → CGFloat.Compass.base
            // Text input field
            HStack(spacing: 8) { // TODO: [Compass] → CGFloat.Compass.sm
                TextField("Enter 5-letter word", text: $inputText)
                    .font(.system(size: 20, weight: .bold))   // TODO: [Compass] → Font.Compass.body (17pt Lato)
                    .foregroundColor(.white)                    // TODO: [Compass] → Color.Compass.textPrimary
                    .padding(.horizontal, 16)                  // TODO: [Compass] → CGFloat.Compass.base
                    .padding(.vertical, 12)                    // TODO: [Compass] → CGFloat.Compass.md
                    .background(
                        RoundedRectangle(cornerRadius: 8)      // TODO: [Compass] → CGFloat.CompassRadius.sm
                            .fill(Color.white.opacity(0.1))    // TODO: [Compass] → Color.Compass.surfaceElevated
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)      // TODO: [Compass] → CGFloat.CompassRadius.sm
                            .stroke(Color.white.opacity(0.3), lineWidth: 1) // TODO: [Compass] → Color.Compass.borderDefault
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
                            .font(.system(size: 20))   // TODO: [Compass] → Font.Compass.body (17pt Lato)
                            .foregroundColor(.white)    // TODO: [Compass] → Color.Compass.textPrimary
                            .frame(width: 44, height: 44)
                            .glassEffect()
                    }
                }

                // Submit button
                Button(action: submitGuess) {
                    Text("GUESS")
                        .font(.system(size: 16, weight: .bold)) // TODO: [Compass] → Font.Compass.bodySmall (15pt Lato)
                        .foregroundColor(.white)                 // TODO: [Compass] → Color.Compass.textPrimary
                        .padding(.horizontal, 20)                // TODO: [Compass] → CGFloat.Compass.lg
                        .padding(.vertical, 12)                  // TODO: [Compass] → CGFloat.Compass.md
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
