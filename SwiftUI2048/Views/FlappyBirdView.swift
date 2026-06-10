//
//  FlappyBirdView.swift
//  SwiftUI2048
//
//  Main view for the Flappy Bird game.
//

import SwiftUI

struct FlappyBirdView: View {
    @StateObject private var gameLogic = FlappyBirdGameLogic()
    @State private var gameAreaSize: CGSize = .zero

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background gradient
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color.Compass.surfacePrimary,
                        Color.Compass.surfaceSecondary
                    ]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .edgesIgnoringSafeArea(.all)

                VStack(spacing: 0) {
                    // Header
                    headerView
                        .padding(.top, .Compass.sm)
                        .padding(.bottom, .Compass.sm)

                    // Game Area
                    gameAreaView
                        .padding(.horizontal, .Compass.sm)
                        .padding(.bottom, .Compass.base)
                }

                // Game Over Overlay
                if case .gameOver(let score, let highScore) = gameLogic.gameState {
                    GameOverOverlayView(
                        score: score,
                        highScore: highScore,
                        onRestart: {
                            withAnimation(.Compass.standard) {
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
            .onDisappear {
                gameLogic.pauseGame()
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Current Score
            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text("SCORE")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.score)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .compassShadow(.md)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("Flappy")
                .font(.Compass.heroTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .compassShadow(.lg)

            Spacer()

            // Best Score
            VStack(alignment: .trailing, spacing: .Compass.xxs) {
                Text("BEST")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.highScore)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .compassShadow(.md)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, .Compass.base)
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
                .cornerRadius(.CompassRadius.md)

                // Parallax scrolling background layers
                ParallaxBackgroundView(
                    scrollOffset: gameLogic.scrollOffset,
                    gameWidth: geo.size.width,
                    gameHeight: geo.size.height
                )
                .cornerRadius(.CompassRadius.md)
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
                    .cornerRadius(.CompassRadius.xs)
                    .padding(.horizontal, .Compass.sm)
                    .padding(.bottom, .Compass.sm)
                }

                // Pipes
                ForEach(gameLogic.pipes) { pipe in
                    PipePairView(pipe: pipe, gameHeight: geo.size.height)
                }

                // Bird
                BirdView(bird: gameLogic.bird)

                // Ready state instruction
                if gameLogic.gameState == .ready {
                    VStack(spacing: .Compass.base) {
                        Text("Tap to Start")
                            .font(.Compass.cardTitle)
                            .foregroundStyle(Color.Compass.textPrimary)
                            .compassShadow(.md)

                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 36))
                            .foregroundStyle(Color.Compass.textTertiary)
                            .compassShadow(.md)
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                let generator = UIImpactFeedbackGenerator(style: .light)
                generator.impactOccurred()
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
