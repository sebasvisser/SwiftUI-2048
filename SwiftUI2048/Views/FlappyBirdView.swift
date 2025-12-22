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
                // Background (matching 2048/Wordle)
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
                        .padding(.bottom, 8)

                    // Game Area
                    gameAreaView
                        .padding(.horizontal, 8)
                        .padding(.bottom, 16)
                }

                // Game Over Overlay
                if case .gameOver(let score, let highScore) = gameLogic.gameState {
                    GameOverOverlayView(
                        score: score,
                        highScore: highScore,
                        onRestart: {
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
            VStack(alignment: .leading, spacing: 2) {
                Text("SCORE")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(gameLogic.score)")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(.white)
                    .shadow(color: Color.flappyScoreGlow, radius: 8, x: 0, y: 0)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("Flappy")
                .font(Font.system(size: 36).weight(.black))
                .foregroundColor(.white)
                .shadow(color: Color.flappyScoreGlow, radius: 10, x: 0, y: 0)

            Spacer()

            // Best Score
            VStack(alignment: .trailing, spacing: 2) {
                Text("BEST")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(gameLogic.highScore)")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(.white)
                    .shadow(color: Color.flappyScoreGlow, radius: 8, x: 0, y: 0)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, 16)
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
                .cornerRadius(12)

                // Parallax scrolling background layers
                ParallaxBackgroundView(
                    scrollOffset: gameLogic.scrollOffset,
                    gameWidth: geo.size.width,
                    gameHeight: geo.size.height
                )
                .cornerRadius(12)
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
                    .cornerRadius(2)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 8)
                }

                // Pipes
                ForEach(gameLogic.pipes) { pipe in
                    PipePairView(pipe: pipe, gameHeight: geo.size.height)
                }

                // Bird
                BirdView(bird: gameLogic.bird)

                // Ready state instruction
                if gameLogic.gameState == .ready {
                    VStack(spacing: 16) {
                        Text("Tap to Start")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.white)
                            .shadow(color: Color.flappyScoreGlow, radius: 6)

                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 36))
                            .foregroundColor(.white.opacity(0.7))
                            .shadow(color: Color.flappyScoreGlow, radius: 6)
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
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
