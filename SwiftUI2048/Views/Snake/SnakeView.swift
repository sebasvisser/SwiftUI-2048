//
//  SnakeView.swift
//  SwiftUI2048
//
//  Main view for the Snake game.
//

import SwiftUI

struct SnakeView: View {
    @State private var gameLogic = SnakeGameLogic()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.Compass.surfacePrimary
                .ignoresSafeArea()

            VStack(spacing: 0) {
                headerView
                    .padding(.top, .Compass.sm)
                    .padding(.bottom, .Compass.md)

                statusLine
                    .padding(.bottom, .Compass.base)

                boardView
                    .padding(.horizontal, .Compass.base)

                Spacer()

                directionPad
                    .padding(.bottom, .Compass.md)

                bottomView
                    .padding(.bottom, .Compass.xxl)
            }

            if gameLogic.gameState == .gameOver {
                SnakeGameOverView(
                    score: gameLogic.score,
                    highScore: gameLogic.highScore,
                    onRestart: {
                        if reduceMotion {
                            gameLogic.startGame()
                        } else {
                            withAnimation(.Compass.standard) {
                                gameLogic.startGame()
                            }
                        }
                    }
                )
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: gameLogic.score)
        .sensoryFeedback(.error, trigger: gameLogic.gameState == .gameOver)
        .onDisappear {
            gameLogic.pauseGame()
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text("SCORE")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.score)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.olive)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            .frame(width: 70, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Score \(gameLogic.score)")

            Spacer()

            Text("Snake")
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .compassShadow(.md)
                .accessibilityAddTraits(.isHeader)

            Spacer()

            VStack(alignment: .trailing, spacing: .Compass.xxs) {
                Text("BEST")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.highScore)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.gold)
            }
            .frame(width: 70, alignment: .trailing)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Best score \(gameLogic.highScore)")
        }
        .padding(.horizontal, .Compass.base)
    }

    // MARK: - Status

    private var statusLine: some View {
        Group {
            switch gameLogic.gameState {
            case .ready:
                Label("Tap the board or press play to start", systemImage: "play.circle")
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textSecondary)
            case .playing:
                Label("Swipe or use the arrows to steer", systemImage: "hand.draw")
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.textSecondary)
            case .gameOver:
                Label("Game over", systemImage: "xmark.circle")
                    .font(.Compass.bodySmall)
                    .foregroundStyle(Color.Compass.statusError)
            }
        }
    }

    // MARK: - Board

    private var boardView: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let cell = side / CGFloat(SnakeGameLogic.cols)

            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .fill(Color.Compass.surfaceSecondary)
                    .overlay(
                        RoundedRectangle(cornerRadius: .CompassRadius.md)
                            .stroke(Color.Compass.borderDefault, lineWidth: 1)
                    )

                // Food
                Circle()
                    .fill(Color.Compass.coral)
                    .frame(width: cell * 0.7, height: cell * 0.7)
                    .offset(
                        x: CGFloat(gameLogic.food.col) * cell + cell * 0.15,
                        y: CGFloat(gameLogic.food.row) * cell + cell * 0.15
                    )

                // Snake
                ForEach(Array(gameLogic.snake.enumerated()), id: \.offset) { index, segment in
                    RoundedRectangle(cornerRadius: cell * 0.3)
                        .fill(index == 0 ? Color.Compass.oliveDeep : Color.Compass.olive)
                        .frame(width: cell * 0.9, height: cell * 0.9)
                        .offset(
                            x: CGFloat(segment.col) * cell + cell * 0.05,
                            y: CGFloat(segment.row) * cell + cell * 0.05
                        )
                }
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onTapGesture {
                if gameLogic.gameState == .ready {
                    gameLogic.startGame()
                }
            }
            .gesture(
                DragGesture(minimumDistance: 12)
                    .onEnded { value in
                        let dx = value.translation.width
                        let dy = value.translation.height
                        if abs(dx) > abs(dy) {
                            gameLogic.changeDirection(dx > 0 ? .right : .left)
                        } else {
                            gameLogic.changeDirection(dy > 0 ? .down : .up)
                        }
                    }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Snake board")
            .accessibilityValue("Score \(gameLogic.score), snake length \(gameLogic.snake.count)")
        }
        .aspectRatio(1, contentMode: .fit)
    }

    // MARK: - Direction Pad

    private var directionPad: some View {
        VStack(spacing: .Compass.xs) {
            directionButton(.up, icon: "chevron.up", label: "Up")

            HStack(spacing: .Compass.xxl + .Compass.base) {
                directionButton(.left, icon: "chevron.left", label: "Left")
                directionButton(.right, icon: "chevron.right", label: "Right")
            }

            directionButton(.down, icon: "chevron.down", label: "Down")
        }
    }

    private func directionButton(_ direction: SnakeDirection, icon: String, label: String) -> some View {
        Button(action: {
            if gameLogic.gameState == .ready {
                gameLogic.startGame()
            }
            gameLogic.changeDirection(direction)
        }) {
            Image(systemName: icon)
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .frame(width: 48, height: 40)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.sm)
                        .fill(Color.Compass.surfaceElevated)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: .CompassRadius.sm)
                        .stroke(Color.Compass.borderSubtle, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .sensoryFeedback(.selection, trigger: gameLogic.direction)
    }

    // MARK: - Bottom Controls

    private var bottomView: some View {
        Button(action: {
            if gameLogic.gameState == .playing {
                gameLogic.newGame()
            } else {
                gameLogic.startGame()
            }
        }) {
            HStack(spacing: .Compass.sm) {
                Image(systemName: gameLogic.gameState == .playing ? "arrow.counterclockwise" : "play.fill")
                    .font(.Compass.body)
                Text(gameLogic.gameState == .playing ? "Restart" : "Play")
                    .font(.Compass.body)
            }
            .foregroundStyle(Color.Compass.textPrimary)
            .padding(.horizontal, .Compass.lg)
            .padding(.vertical, .Compass.md)
        }
        .buttonStyle(.glass)
        .accessibilityLabel(gameLogic.gameState == .playing ? "Restart game" : "Play")
    }
}

// MARK: - Game Over Modal

struct SnakeGameOverView: View {
    let score: Int
    let highScore: Int
    let onRestart: () -> Void

    var body: some View {
        ZStack {
            Color.Compass.navyDeep.opacity(0.6)
                .ignoresSafeArea()

            VStack(spacing: .Compass.lg) {
                Text("Game Over")
                    .font(.Compass.heroTitle)
                    .foregroundStyle(Color.Compass.textPrimary)

                VStack(spacing: .Compass.xs) {
                    Text("SCORE")
                        .font(.Compass.eyebrow)
                        .tracking(1.5)
                        .foregroundStyle(Color.Compass.textSecondary)
                    Text("\(score)")
                        .font(.Compass.display)
                        .foregroundStyle(Color.Compass.textPrimary)
                }

                if score >= highScore && score > 0 {
                    Label("New high score!", systemImage: "trophy.fill")
                        .font(.Compass.captionStrong)
                        .foregroundStyle(Color.Compass.gold)
                }

                Button(action: onRestart) {
                    HStack(spacing: .Compass.sm) {
                        Image(systemName: "arrow.counterclockwise")
                        Text("Play Again")
                    }
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textOnAccent)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, .Compass.base)
                    .background(
                        RoundedRectangle(cornerRadius: .CompassRadius.md)
                            .fill(Color.Compass.interactivePrimary)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Play again")
            }
            .padding(.horizontal, .Compass.xxl)
            .padding(.vertical, .Compass.xl)
            .frame(width: 300)
            .background(
                RoundedRectangle(cornerRadius: .CompassRadius.xl)
                    .fill(Color.Compass.surfaceElevated)
            )
            .overlay(
                RoundedRectangle(cornerRadius: .CompassRadius.xl)
                    .stroke(Color.Compass.borderSubtle, lineWidth: 1)
            )
            .compassShadow(.xl)
        }
    }
}

#Preview {
    SnakeView()
}
