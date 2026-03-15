//
//  ReversiView.swift
//  SwiftUI2048
//
//  Main view for the Reversi (Othello) game.
//  Uses Compass Design System tokens for all visual styling.
//

import SwiftUI

struct ReversiView: View {
    @State private var gameLogic = ReversiGameLogic()

    var body: some View {
        ZStack {
            // Background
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
                    .padding(.horizontal, .Compass.base)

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
            // Black (You) Score
            VStack(alignment: .leading, spacing: .Compass.xxs) {
                HStack(spacing: .Compass.xs) {
                    Circle()
                        .fill(Color.Compass.interactiveSecondary)
                        .frame(width: 14, height: 14)
                        .overlay(Circle().stroke(Color.Compass.borderSubtle, lineWidth: 1))
                    Text("YOU")
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textSecondary)
                }
                Text("\(gameLogic.blackCount)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("Reversi")
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .compassShadow(.md)

            Spacer()

            // White (AI) Score
            VStack(alignment: .trailing, spacing: .Compass.xxs) {
                HStack(spacing: .Compass.xs) {
                    Text("AI")
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textSecondary)
                    Circle()
                        .fill(Color.Compass.surfaceWarm)
                        .frame(width: 14, height: 14)
                        .compassShadow(.sm)
                }
                Text("\(gameLogic.whiteCount)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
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
                        .overlay(Circle().stroke(Color.Compass.borderSubtle, lineWidth: 1))

                    Text(gameLogic.currentPlayer == .black ? "Your turn" : "AI thinking...")
                        .font(.Compass.body)
                        .foregroundStyle(Color.Compass.textPrimary)
                }
            } else {
                Text(resultText)
                    .font(.Compass.cardTitle)
                    .foregroundStyle(resultColor)
                    .shadow(color: resultColor.opacity(0.5), radius: 8)
            }
        }
    }

    private var resultText: String {
        switch gameLogic.gameResult {
        case .won(let player):
            return player == .black ? "You Won!" : "AI Won!"
        case .draw:
            return "It's a Draw!"
        case .playing:
            return ""
        }
    }

    private var resultColor: Color {
        switch gameLogic.gameResult {
        case .won(let player):
            return player == .black ? Color.Compass.statusSuccess : Color.Compass.statusError
        case .draw, .playing:
            return Color.Compass.textPrimary
        }
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let cellSize = size / CGFloat(ReversiGameLogic.size)

            ZStack {
                // Board background (olive felt)
                RoundedRectangle(cornerRadius: .CompassRadius.sm)
                    .fill(Color.Compass.olive)
                    .compassShadow(.lg)

                // Grid lines
                VStack(spacing: 0) {
                    ForEach(0..<ReversiGameLogic.size, id: \.self) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<ReversiGameLogic.size, id: \.self) { col in
                                cellView(row: row, col: col, size: cellSize)
                            }
                        }
                    }
                }
            }
            .frame(width: size, height: size)
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func cellView(row: Int, col: Int, size: CGFloat) -> some View {
        let player = gameLogic.board[row][col]
        let isValid = gameLogic.showValidMoves && gameLogic.isValidMoveForCurrentPlayer(row: row, col: col)
        let isLastMove = gameLogic.lastMove?.row == row && gameLogic.lastMove?.col == col

        return Button(action: {
            withAnimation(Animation.Compass.expressive) {
                gameLogic.makeMove(row: row, col: col)
            }
        }) {
            ZStack {
                // Cell background with border
                Rectangle()
                    .fill(Color.Compass.olive.opacity(0.85))
                    .overlay(
                        Rectangle()
                            .stroke(Color.Compass.borderSubtle, lineWidth: 0.5)
                    )

                // Valid move indicator
                if isValid && gameLogic.currentPlayer == .black {
                    Circle()
                        .fill(Color.Compass.interactivePrimary.opacity(0.2))
                        .frame(width: size * 0.3, height: size * 0.3)
                }

                // Disc
                if player != .none {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: player == .black
                                    ? [Color.Compass.interactiveSecondary, Color.Compass.interactiveSecondary.opacity(0.7)]
                                    : [Color.Compass.surfaceWarm, Color.Compass.surfaceWarm.opacity(0.85)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: size * 0.8, height: size * 0.8)
                        .compassShadow(.sm)
                        .overlay(
                            Circle()
                                .stroke(
                                    isLastMove ? Color.Compass.gold : Color.clear,
                                    lineWidth: 2
                                )
                        )
                }
            }
        }
        .frame(width: size, height: size)
        .buttonStyle(.plain)
        .disabled(gameLogic.currentPlayer != .black || gameLogic.gameResult != .playing)
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        HStack(spacing: .Compass.base) {
            // Toggle valid moves
            Button(action: {
                gameLogic.showValidMoves.toggle()
            }) {
                HStack(spacing: .Compass.xs) {
                    Image(systemName: gameLogic.showValidMoves ? "eye.fill" : "eye.slash")
                        .font(.Compass.bodySmall)
                    Text("Hints")
                        .font(.Compass.bodySmall)
                }
                .foregroundStyle(gameLogic.showValidMoves ? Color.Compass.textPrimary : Color.Compass.textSecondary)
                .padding(.horizontal, .Compass.base)
                .padding(.vertical, .Compass.md)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.sm)
                        .fill(Color.Compass.surfaceElevated)
                )
            }

            // Difficulty picker
            Menu {
                ForEach(ReversiDifficulty.allCases, id: \.self) { diff in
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
                HStack(spacing: .Compass.xs) {
                    Image(systemName: "brain")
                        .font(.Compass.bodySmall)
                    Text(gameLogic.difficulty.rawValue)
                        .font(.Compass.bodySmall)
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
                withAnimation(Animation.Compass.snappy) {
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
    ReversiView()
}
