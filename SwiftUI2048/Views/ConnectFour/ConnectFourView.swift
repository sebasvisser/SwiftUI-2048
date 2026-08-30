//
//  ConnectFourView.swift
//  SwiftUI2048
//
//  Main view for the Connect Four game.
//

import SwiftUI

struct ConnectFourView: View {
    @State private var gameLogic = ConnectFourGameLogic()
    @State private var hoverColumn: Int? = nil

    var body: some View {
        ZStack {
            Color.Compass.surfacePrimary
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, .Compass.sm)
                    .padding(.bottom, .Compass.md)

                // Turn indicator
                turnIndicator
                    .padding(.bottom, .Compass.base)

                // Game Board
                gameBoard
                    .padding(.horizontal, .Compass.md)

                Spacer()

                // Bottom controls
                bottomView
                    .padding(.bottom, .Compass.xxl)
            }
        }
        .sensoryFeedback(.impact, trigger: gameLogic.currentPlayer)
        .sensoryFeedback(.success, trigger: gameLogic.gameResult == .won(.red))
        .sensoryFeedback(.error, trigger: gameLogic.gameResult == .won(.yellow))
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Player Score
            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text("YOU")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.playerWins)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.coral)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("Drop Four")
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .compassShadow(.md)

            Spacer()

            // AI Score
            VStack(alignment: .trailing, spacing: .Compass.xxs) {
                Text("AI")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.aiWins)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.gold)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, .Compass.base)
    }

    // MARK: - Turn Indicator

    private var turnIndicator: some View {
        Group {
            if gameLogic.gameResult == .playing {
                HStack(spacing: .Compass.sm) {
                    Circle()
                        .fill(gameLogic.currentPlayer.color)
                        .frame(width: 14, height: 14)
                        .shadow(color: gameLogic.currentPlayer.color.opacity(0.8), radius: 4)

                    Text(gameLogic.currentPlayer == .red ? "Your turn" : "AI thinking...")
                        .font(.Compass.body)
                        .foregroundStyle(Color.Compass.textPrimary)
                }
            } else {
                Text(resultText)
                    .font(.Compass.cardTitle)
                    .foregroundStyle(resultColor)
                    .compassShadow(.md)
            }
        }
    }

    private var resultText: String {
        switch gameLogic.gameResult {
        case .won(let player):
            return player == .red ? "You Won!" : "AI Won!"
        case .draw:
            return "It's a Draw!"
        case .playing:
            return ""
        }
    }

    private var resultColor: Color {
        switch gameLogic.gameResult {
        case .won(let player):
            return player == .red ? Color.Compass.statusSuccess : Color.Compass.statusError
        case .draw, .playing:
            return Color.Compass.textPrimary
        }
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        GeometryReader { geometry in
            let cellSize = min(
                (geometry.size.width - .Compass.xxl) / CGFloat(ConnectFourGameLogic.cols),
                (geometry.size.height - .Compass.lg) / CGFloat(ConnectFourGameLogic.rows)
            )

            VStack(spacing: 0) {
                // Drop zone indicators - match grid spacing and padding
                HStack(spacing: .Compass.xs) {
                    ForEach(0..<ConnectFourGameLogic.cols, id: \.self) { col in
                        dropIndicator(column: col, size: cellSize - .Compass.sm)
                    }
                }
                .padding(.horizontal, .Compass.sm)
                .frame(height: 20)

                // Board frame
                ZStack {
                    // Navy frame background
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .fill(Color.Compass.interactiveSecondary)

                    // Grid of cells
                    VStack(spacing: .Compass.xs) {
                        ForEach(0..<ConnectFourGameLogic.rows, id: \.self) { row in
                            HStack(spacing: .Compass.xs) {
                                ForEach(0..<ConnectFourGameLogic.cols, id: \.self) { col in
                                    cellView(row: row, col: col, size: cellSize - .Compass.sm)
                                }
                            }
                        }
                    }
                    .padding(.Compass.sm)
                }
                .frame(
                    width: cellSize * CGFloat(ConnectFourGameLogic.cols) + .Compass.base,
                    height: cellSize * CGFloat(ConnectFourGameLogic.rows) + .Compass.base
                )
                .compassShadow(.lg)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(CGFloat(ConnectFourGameLogic.cols) / (CGFloat(ConnectFourGameLogic.rows) + 0.5), contentMode: .fit)
    }

    private func dropIndicator(column: Int, size: CGFloat) -> some View {
        Button(action: {
            if gameLogic.currentPlayer == .red && gameLogic.gameResult == .playing {
                withAnimation(.Compass.expressive) {
                    gameLogic.dropDisc(in: column)
                }
            }
        }) {
            ZStack {
                if gameLogic.canDrop(in: column) && gameLogic.currentPlayer == .red && gameLogic.gameResult == .playing {
                    // Ghost disc preview
                    Circle()
                        .fill(Color.Compass.coral.opacity(0.3))
                        .frame(width: size * 0.7, height: size * 0.7)

                    // Drop arrow
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color.Compass.textTertiary)
                }
            }
        }
        .frame(width: size, height: 20)
        .buttonStyle(.plain)
        .disabled(gameLogic.currentPlayer != .red || !gameLogic.canDrop(in: column))
    }

    private func cellView(row: Int, col: Int, size: CGFloat) -> some View {
        let player = gameLogic.board[row][col]
        let isWinning = gameLogic.winningCells.contains { $0.row == row && $0.col == col }

        return Button(action: {
            if gameLogic.currentPlayer == .red && gameLogic.gameResult == .playing {
                withAnimation(.Compass.expressive) {
                    gameLogic.dropDisc(in: col)
                }
            }
        }) {
            ZStack {
                // Cell background (hole)
                Circle()
                    .fill(Color.Compass.surfacePrimary)
                    .frame(width: size, height: size)

                // Disc
                if player != .none {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    player.color,
                                    player.color.opacity(0.7)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: size * 0.85, height: size * 0.85)
                        .compassShadow(.sm)
                        .overlay(
                            // Highlight
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.white.opacity(0.4), Color.clear],
                                        startPoint: .topLeading,
                                        endPoint: .center
                                    )
                                )
                                .frame(width: size * 0.6, height: size * 0.6)
                                .offset(x: -size * 0.1, y: -size * 0.1)
                        )
                        .scaleEffect(isWinning ? 1.05 : 1.0)
                        .shadow(color: isWinning ? player.color.opacity(0.8) : .clear, radius: 8)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(gameLogic.currentPlayer != .red || gameLogic.gameResult != .playing)
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        HStack(spacing: .Compass.base) {
            // Difficulty picker
            Menu {
                ForEach(ConnectFourDifficulty.allCases, id: \.self) { diff in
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
                HStack(spacing: .Compass.xs + 2) {
                    Image(systemName: "brain")
                        .font(.Compass.bodySmall)
                    Text(gameLogic.difficulty.rawValue)
                        .font(.Compass.bodySmall)
                }
                .foregroundStyle(Color.Compass.textPrimary)
                .padding(.horizontal, .Compass.base)
                .padding(.vertical, .Compass.sm + 2)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.sm)
                        .fill(Color.Compass.surfaceElevated)
                )
            }

            // New Game button
            Button(action: {
                withAnimation(.Compass.snappy) {
                    gameLogic.newGame()
                }
            }) {
                HStack(spacing: .Compass.sm) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.Compass.body)
                    Text(gameLogic.gameResult == .playing ? "Restart" : "Play Again")
                        .font(.Compass.body)
                }
                .foregroundStyle(Color.Compass.textPrimary)
                .padding(.horizontal, .Compass.lg)
                .padding(.vertical, .Compass.md)
            }
            .buttonStyle(.glass)
        }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: gameLogic.board)
    }
}

#Preview {
    ConnectFourView()
}
