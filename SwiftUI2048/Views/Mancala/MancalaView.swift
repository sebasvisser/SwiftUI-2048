//
//  MancalaView.swift
//  SwiftUI2048
//
//  Main view for the Mancala (Kalah) board game.
//

import SwiftUI

struct MancalaView: View {
    @State private var gameLogic = MancalaGameLogic()

    var body: some View {
        ZStack {
            Color.Compass.surfacePrimary
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, .Compass.sm)
                    .padding(.bottom, .Compass.base)

                // Turn indicator
                turnIndicator
                    .padding(.bottom, .Compass.base)

                // Game Board
                gameBoard
                    .padding(.horizontal, .Compass.sm)

                Spacer()

                // Bottom controls
                bottomView
                    .padding(.bottom, .Compass.xxl)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Player wins
            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text("YOUR WINS")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.playerWins)")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(width: 80, alignment: .leading)

            Spacer()

            // Title
            Text("Mancala")
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .compassShadow(.lg)

            Spacer()

            // AI wins
            VStack(alignment: .trailing, spacing: .Compass.xxs) {
                Text("AI WINS")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.aiWins)")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(width: 80, alignment: .trailing)
        }
        .padding(.horizontal, .Compass.base)
    }

    // MARK: - Turn Indicator

    private var turnIndicator: some View {
        Group {
            if gameLogic.gameResult == .playing {
                Text(gameLogic.currentPlayer == .player ? "Your turn" : "AI thinking...")
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.textPrimary)
            } else {
                Text(resultText)
                    .font(.Compass.cardTitle)
                    .foregroundStyle(resultColor)
                    .compassShadow(.lg)
            }
        }
    }

    private var resultText: String {
        switch gameLogic.gameResult {
        case .won(let player):
            return player == .player ? "You Won!" : "AI Won!"
        case .draw:
            return "It's a Draw!"
        case .playing:
            return ""
        }
    }

    private var resultColor: Color {
        switch gameLogic.gameResult {
        case .won(let player):
            return player == .player
                ? Color.Compass.olive
                : Color.Compass.coral
        case .draw, .playing:
            return Color.Compass.textPrimary
        }
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        GeometryReader { geometry in
            let boardWidth = geometry.size.width
            let boardHeight = min(geometry.size.height, 200)
            let storeWidth: CGFloat = 50
            let pitAreaWidth = boardWidth - (storeWidth * 2) - 32
            let pitWidth = pitAreaWidth / CGFloat(MancalaGameLogic.pitsPerSide) - 8

            ZStack {
                // Board background (terracotta Mediterranean)
                RoundedRectangle(cornerRadius: .CompassRadius.lg)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.Compass.terracotta,
                                Color.Compass.terracotta.opacity(0.85)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .compassShadow(.lg)

                HStack(spacing: .Compass.sm) {
                    // AI Store (left)
                    storeView(seeds: gameLogic.aiScore, isPlayer: false)
                        .frame(width: storeWidth, height: boardHeight - 32)

                    // Pits area
                    VStack(spacing: .Compass.md) {
                        // AI pits (top row, right to left: indices 12, 11, 10, 9, 8, 7)
                        HStack(spacing: .Compass.sm) {
                            ForEach((0..<MancalaGameLogic.pitsPerSide).reversed(), id: \.self) { i in
                                let pitIndex = MancalaGameLogic.pitsPerSide + 1 + i
                                pitView(
                                    seeds: gameLogic.pits.count > pitIndex ? gameLogic.pits[pitIndex] : 0,
                                    index: pitIndex,
                                    isPlayer: false,
                                    size: pitWidth
                                )
                            }
                        }

                        // Player pits (bottom row, left to right: indices 0, 1, 2, 3, 4, 5)
                        HStack(spacing: .Compass.sm) {
                            ForEach(0..<MancalaGameLogic.pitsPerSide, id: \.self) { i in
                                pitView(
                                    seeds: gameLogic.pits.count > i ? gameLogic.pits[i] : 0,
                                    index: i,
                                    isPlayer: true,
                                    size: pitWidth
                                )
                            }
                        }
                    }

                    // Player Store (right)
                    storeView(seeds: gameLogic.playerScore, isPlayer: true)
                        .frame(width: storeWidth, height: boardHeight - 32)
                }
                .padding(.Compass.base)
            }
            .frame(width: boardWidth, height: boardHeight)
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
        .frame(height: 200)
    }

    private func storeView(seeds: Int, isPlayer: Bool) -> some View {
        ZStack {
            // Store pit (elongated) - darker terracotta shade
            RoundedRectangle(cornerRadius: .CompassRadius.xl)
                .fill(Color.Compass.terracotta.opacity(0.6))
                .overlay(
                    RoundedRectangle(cornerRadius: .CompassRadius.xl)
                        .stroke(Color.Compass.borderDefault, lineWidth: 1)
                )

            VStack(spacing: .Compass.xs) {
                Text(isPlayer ? "YOU" : "AI")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)

                Text("\(seeds)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
        }
    }

    private func pitView(seeds: Int, index: Int, isPlayer: Bool, size: CGFloat) -> some View {
        let canPlay = isPlayer &&
            gameLogic.currentPlayer == .player &&
            gameLogic.gameResult == .playing &&
            seeds > 0

        return Button(action: {
            withAnimation(Animation.Compass.standard) {
                gameLogic.makeMove(pitIndex: index)
            }
        }) {
            ZStack {
                // Pit background - darker terracotta hollow
                Circle()
                    .fill(Color.Compass.terracotta.opacity(0.45))
                    .overlay(
                        Circle()
                            .stroke(
                                canPlay
                                    ? Color.Compass.gold
                                    : Color.Compass.borderDefault,
                                lineWidth: canPlay ? 2 : 1
                            )
                    )

                // Seeds representation
                if seeds > 0 {
                    seedsView(count: seeds, size: size)
                }
            }
        }
        .frame(width: size, height: size)
        .buttonStyle(.plain)
        .disabled(!canPlay)
        .sensoryFeedback(.impact, trigger: gameLogic.pits)
    }

    private func seedsView(count: Int, size: CGFloat) -> some View {
        ZStack {
            if count <= 6 {
                // Show individual seeds
                ForEach(0..<min(count, 6), id: \.self) { i in
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color.Compass.gold,
                                    Color.Compass.terracotta
                                ],
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: size * 0.2
                            )
                        )
                        .frame(width: size * 0.25, height: size * 0.25)
                        .offset(seedOffset(index: i, count: count, size: size))
                        .compassShadow(.sm)
                }
            } else {
                // Show count
                Text("\(count)")
                    .font(.system(size: size * 0.4, weight: .bold))
                    .foregroundStyle(Color.Compass.gold)
            }
        }
    }

    private func seedOffset(index: Int, count: Int, size: CGFloat) -> CGSize {
        let radius = size * 0.25
        let positions: [(CGFloat, CGFloat)] = [
            (0, 0),
            (-radius, -radius * 0.5),
            (radius, -radius * 0.5),
            (-radius * 0.5, radius * 0.5),
            (radius * 0.5, radius * 0.5),
            (0, -radius)
        ]

        if index < positions.count {
            return CGSize(width: positions[index].0, height: positions[index].1)
        }
        return .zero
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        HStack(spacing: .Compass.base) {
            // Difficulty picker
            Menu {
                ForEach(MancalaDifficulty.allCases, id: \.self) { diff in
                    Button(action: {
                        gameLogic.difficulty = diff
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
                    Image(systemName: "brain")
                        .font(.Compass.body)
                    Text(gameLogic.difficulty.rawValue)
                        .font(.Compass.body)
                }
                .foregroundStyle(Color.Compass.textPrimary)
                .padding(.horizontal, .Compass.base)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.sm)
                        .fill(Color.Compass.surfaceElevated)
                )
            }

            // New Game button
            Button(action: {
                withAnimation(Animation.Compass.standard) {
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
    MancalaView()
}
