//
//  FlappyBirdView.swift
//  SwiftUI2048
//
//  Main view for the Flappy Bird game.
//

// TODO: [Compass Design System] Migrate this file to Compass tokens:
// - Replace hardcoded colors with Color.Compass.* (surfacePrimary, textPrimary, etc.)
// - Replace system fonts with Font.Compass.* (Playfair Display headlines, Montserrat labels)
// - Replace hardcoded spacing with CGFloat.Compass.* (sm=8, base=16, etc.)
// - Replace hardcoded corner radii with CGFloat.CompassRadius.*
// - Replace shadows with .compassShadow(.md/.lg) navy-based
// - Replace animations with Animation.Compass.* (standard, snappy, expressive)
// - Add haptic feedback on flap, score, and game over events

import SwiftUI

struct FlappyBirdView: View {
    @StateObject private var gameLogic = FlappyBirdGameLogic()
    @State private var gameAreaSize: CGSize = .zero

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // TODO: [Compass] Replace with Color.Compass.surfacePrimary gradient
                // Background (matching 2048/Wordle)
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 0.10, green: 0.12, blue: 0.16), // TODO: [Compass] → Color.Compass.surfacePrimary
                        Color(red: 0.15, green: 0.17, blue: 0.22)  // TODO: [Compass] → Color.Compass.surfaceSecondary
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .edgesIgnoringSafeArea(.all)

                VStack(spacing: 0) {
                    // Header
                    headerView
                        .padding(.top, 8)   // TODO: [Compass] → CGFloat.Compass.sm
                        .padding(.bottom, 8) // TODO: [Compass] → CGFloat.Compass.sm

                    // Game Area
                    gameAreaView
                        .padding(.horizontal, 8)  // TODO: [Compass] → CGFloat.Compass.sm
                        .padding(.bottom, 16)      // TODO: [Compass] → CGFloat.Compass.base
                }

                // Game Over Overlay
                if case .gameOver(let score, let highScore) = gameLogic.gameState {
                    GameOverOverlayView(
                        score: score,
                        highScore: highScore,
                        onRestart: {
                            // TODO: [Compass] Replace with Animation.Compass.standard
                            withAnimation(.easeInOut(duration: 0.3)) {
                                gameLogic.restartGame()
                            }
                        }
                    )
                }
            }
            .onAppear {
                let gameHeight = geometry.size.height - 80
                gameLogic.setGameArea(
                    width: geometry.size.width - 16,
                    height: gameHeight
                )
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Current Score
            VStack(alignment: .leading, spacing: 2) { // TODO: [Compass] spacing → CGFloat.Compass.xxs
                Text("SCORE")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.labelSmall (Montserrat)
                    .foregroundColor(.white.opacity(0.5))    // TODO: [Compass] → Color.Compass.textSecondary
                Text("\(gameLogic.score)")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] → Font.Compass.headlineLarge (Playfair Display)
                    .foregroundColor(.white)                     // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color.flappyScoreGlow, radius: 8, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.md)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("Flappy")
                .font(Font.system(size: 36).weight(.black)) // TODO: [Compass] → Font.Compass.displayMedium (Playfair Display)
                .foregroundColor(.white)                     // TODO: [Compass] → Color.Compass.textPrimary
                .shadow(color: Color.flappyScoreGlow, radius: 10, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.lg)

            Spacer()

            // Best Score
            VStack(alignment: .trailing, spacing: 2) { // TODO: [Compass] spacing → CGFloat.Compass.xxs
                Text("BEST")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.labelSmall (Montserrat)
                    .foregroundColor(.white.opacity(0.5))    // TODO: [Compass] → Color.Compass.textSecondary
                Text("\(gameLogic.highScore)")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] → Font.Compass.headlineLarge (Playfair Display)
                    .foregroundColor(.white)                     // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color.flappyScoreGlow, radius: 8, x: 0, y: 0) // TODO: [Compass] → .compassShadow(.md)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, 16) // TODO: [Compass] → CGFloat.Compass.base
    }

    // MARK: - Game Area View

    private var gameAreaView: some View {
        GeometryReader { geo in
            ZStack {
                // Game container background
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color.flappyGameBgStart,
                        Color.flappyGameBgEnd
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .cornerRadius(12) // TODO: [Compass] → CGFloat.CompassRadius.md

                // Parallax scrolling background layers
                ParallaxBackgroundView(
                    scrollOffset: gameLogic.scrollOffset,
                    gameWidth: geo.size.width,
                    gameHeight: geo.size.height
                )
                .cornerRadius(12) // TODO: [Compass] → CGFloat.CompassRadius.md
                .clipped()

                // Ground indicator
                VStack {
                    Spacer()
                    LinearGradient(
                        gradient: Gradient(colors: [
                            Color.groundGradientStart,
                            Color.groundGradientEnd
                        ]),
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 4)
                    .cornerRadius(2)              // TODO: [Compass] → CGFloat.CompassRadius.xs
                    .padding(.horizontal, 8)      // TODO: [Compass] → CGFloat.Compass.sm
                    .padding(.bottom, 8)           // TODO: [Compass] → CGFloat.Compass.sm
                }

                // Pipes
                ForEach(gameLogic.pipes) { pipe in
                    PipePairView(pipe: pipe, gameHeight: geo.size.height)
                }

                // Bird
                BirdView(bird: gameLogic.bird)

                // Ready state instruction
                if gameLogic.gameState == .ready {
                    VStack(spacing: 16) { // TODO: [Compass] spacing → CGFloat.Compass.base
                        Text("Tap to Start")
                            .font(.system(size: 24, weight: .bold)) // TODO: [Compass] → Font.Compass.headlineMedium (Playfair Display)
                            .foregroundColor(.white)                 // TODO: [Compass] → Color.Compass.textPrimary
                            .shadow(color: Color.flappyScoreGlow, radius: 6) // TODO: [Compass] → .compassShadow(.md)

                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 36))                // TODO: [Compass] → Font.Compass.iconLarge
                            .foregroundColor(.white.opacity(0.7))   // TODO: [Compass] → Color.Compass.textTertiary
                            .shadow(color: Color.flappyScoreGlow, radius: 6) // TODO: [Compass] → .compassShadow(.md)
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                // TODO: [Compass] Add haptic feedback on flap (UIImpactFeedbackGenerator .light)
                gameLogic.flap()
            }
            .onAppear {
                gameLogic.setGameArea(width: geo.size.width, height: geo.size.height)
            }
        }
    }
}

#if DEBUG
struct FlappyBirdView_Previews: PreviewProvider {
    static var previews: some View {
        FlappyBirdView()
    }
}
#endif
