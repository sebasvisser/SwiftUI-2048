//
//  ConnectFourView.swift
//  SwiftUI2048
//
//  Main view for the Connect Four game.
//

// TODO: [Compass] Replace all hardcoded colors with Color.Compass.* tokens
// TODO: [Compass] Replace system fonts with Font.Compass.* (Playfair Display headlines, Montserrat labels, Lato body)
// TODO: [Compass] Replace hardcoded spacing with CGFloat.Compass.* (xxs/xs/sm/md/base/lg/xl)
// TODO: [Compass] Replace hardcoded corner radii with CGFloat.CompassRadius.* (xs/sm/md/lg/xl)
// TODO: [Compass] Replace shadows with .compassShadow(.sm/.md/.lg/.xl) navy-based
// TODO: [Compass] Replace .spring() animations with Animation.Compass.* (standard/snappy/expressive/smooth/micro)
// TODO: [Compass] Make dark-only background adaptive for light/dark mode
// TODO: [Compass] Add .sensoryFeedback haptics on disc drops, wins, draws, and game restart
// TODO: [Compass] Board frame blue (0.12, 0.35, 0.69) -> Color.Compass.surfaceElevated or a Mediterranean navy/terracotta board

import SwiftUI

struct ConnectFourView: View {
    @State private var gameLogic = ConnectFourGameLogic()
    @State private var hoverColumn: Int? = nil

    var body: some View {
        ZStack {
            // Background
            LinearGradient( // TODO: [Compass] -> Color.Compass.surfacePrimary (adaptive light/dark)
                gradient: Gradient(colors: [
                    Color(red: 0.10, green: 0.12, blue: 0.16), // TODO: [Compass] hardcoded dark color
                    Color(red: 0.15, green: 0.17, blue: 0.22)  // TODO: [Compass] hardcoded dark color
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, 8) // TODO: [Compass] -> CGFloat.Compass.sm
                    .padding(.bottom, 12) // TODO: [Compass] -> CGFloat.Compass.md

                // Turn indicator
                turnIndicator
                    .padding(.bottom, 16) // TODO: [Compass] -> CGFloat.Compass.base

                // Game Board
                gameBoard
                    .padding(.horizontal, 12)

                Spacer()

                // Bottom controls
                bottomView
                    .padding(.bottom, 32)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Player Score
            VStack(alignment: .leading, spacing: 2) {
                Text("YOU")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] -> Font.Compass.eyebrow (11pt Montserrat)
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] -> Color.Compass.textSecondary
                Text("\(gameLogic.playerWins)")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] -> Font.Compass.sectionTitle (28pt Playfair Display)
                    .foregroundColor(ConnectFourPlayer.red.color) // TODO: [Compass] -> Color.Compass.terracotta (Mediterranean red)
                    .shadow(color: ConnectFourPlayer.red.color.opacity(0.5), radius: 8)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("Connect 4")
                .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] -> Font.Compass.sectionTitle (28pt Playfair Display)
                .foregroundColor(.white) // TODO: [Compass] -> Color.Compass.textPrimary
                .shadow(color: Color(red: 0.12, green: 0.35, blue: 0.69, opacity: 0.5), radius: 10) // TODO: [Compass] -> .compassShadow(.md)

            Spacer()

            // AI Score
            VStack(alignment: .trailing, spacing: 2) {
                Text("AI")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] -> Font.Compass.eyebrow
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] -> Color.Compass.textSecondary
                Text("\(gameLogic.aiWins)")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] -> Font.Compass.sectionTitle
                    .foregroundColor(ConnectFourPlayer.yellow.color) // TODO: [Compass] -> Color.Compass.gold (Mediterranean gold)
                    .shadow(color: ConnectFourPlayer.yellow.color.opacity(0.5), radius: 8)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Turn Indicator

    private var turnIndicator: some View {
        Group {
            if gameLogic.gameResult == .playing {
                HStack(spacing: 8) {
                    Circle()
                        .fill(gameLogic.currentPlayer.color)
                        .frame(width: 14, height: 14)
                        .shadow(color: gameLogic.currentPlayer.color.opacity(0.8), radius: 4)

                    Text(gameLogic.currentPlayer == .red ? "Your turn" : "AI thinking...")
                        .font(.system(size: 16, weight: .semibold)) // TODO: [Compass] -> Font.Compass.body (17pt Lato)
                        .foregroundColor(.white.opacity(0.8)) // TODO: [Compass] -> Color.Compass.textPrimary
                }
            } else {
                Text(resultText)
                    .font(.system(size: 20, weight: .bold)) // TODO: [Compass] -> Font.Compass.cardTitle (22pt Playfair Display)
                    .foregroundColor(resultColor) // TODO: [Compass] -> Color.Compass.statusSuccess / statusError
                    .shadow(color: resultColor.opacity(0.5), radius: 8) // TODO: [Compass] -> .compassShadow(.md)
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
            return player.color
        case .draw, .playing:
            return .white
        }
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        GeometryReader { geometry in
            let cellSize = min(
                (geometry.size.width - 32) / CGFloat(ConnectFourGameLogic.cols),
                (geometry.size.height - 20) / CGFloat(ConnectFourGameLogic.rows)
            )

            VStack(spacing: 0) {
                // Drop zone indicators - match grid spacing and padding
                HStack(spacing: 4) {
                    ForEach(0..<ConnectFourGameLogic.cols, id: \.self) { col in
                        dropIndicator(column: col, size: cellSize - 8)
                    }
                }
                .padding(.horizontal, 8)
                .frame(height: 20)

                // Board frame
                ZStack {
                    // Blue frame background
                    RoundedRectangle(cornerRadius: 12) // TODO: [Compass] -> CGFloat.CompassRadius.md
                        .fill(Color(red: 0.12, green: 0.35, blue: 0.69)) // TODO: [Compass] -> Color.Compass.interactivePrimary or Mediterranean navy board frame

                    // Grid of cells
                    VStack(spacing: 4) {
                        ForEach(0..<ConnectFourGameLogic.rows, id: \.self) { row in
                            HStack(spacing: 4) {
                                ForEach(0..<ConnectFourGameLogic.cols, id: \.self) { col in
                                    cellView(row: row, col: col, size: cellSize - 8)
                                }
                            }
                        }
                    }
                    .padding(8)
                }
                .frame(
                    width: cellSize * CGFloat(ConnectFourGameLogic.cols) + 16,
                    height: cellSize * CGFloat(ConnectFourGameLogic.rows) + 16
                )
                .shadow(color: Color.black.opacity(0.3), radius: 10, x: 0, y: 5) // TODO: [Compass] -> .compassShadow(.lg)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(CGFloat(ConnectFourGameLogic.cols) / (CGFloat(ConnectFourGameLogic.rows) + 0.5), contentMode: .fit)
    }

    private func dropIndicator(column: Int, size: CGFloat) -> some View {
        Button(action: {
            if gameLogic.currentPlayer == .red && gameLogic.gameResult == .playing {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { // TODO: [Compass] -> Animation.Compass.expressive
                    gameLogic.dropDisc(in: column)
                }
            }
        }) {
            ZStack {
                if gameLogic.canDrop(in: column) && gameLogic.currentPlayer == .red && gameLogic.gameResult == .playing {
                    // Ghost disc preview
                    Circle()
                        .fill(ConnectFourPlayer.red.color.opacity(0.3)) // TODO: [Compass] -> Color.Compass.terracotta.opacity(0.3)
                        .frame(width: size * 0.7, height: size * 0.7)

                    // Drop arrow
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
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
                withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) { // TODO: [Compass] -> Animation.Compass.expressive
                    gameLogic.dropDisc(in: col)
                }
            }
        }) {
            ZStack {
                // Cell background (hole)
                Circle()
                    .fill(Color(red: 0.08, green: 0.10, blue: 0.14)) // TODO: [Compass] -> Color.Compass.surfacePrimary (board hole color)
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
                        .shadow(color: Color.black.opacity(0.3), radius: 2, x: 0, y: 2) // TODO: [Compass] -> .compassShadow(.sm)
                        .overlay(
                            // Highlight
                            Circle()
                                .fill(
                                    LinearGradient( // TODO: [Compass] disc highlight - keep as decorative or use Compass token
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
        HStack(spacing: 16) {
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
                HStack(spacing: 6) {
                    Image(systemName: "brain")
                        .font(.system(size: 14, weight: .bold)) // TODO: [Compass] -> Font.Compass.bodySmall (15pt Lato)
                    Text(gameLogic.difficulty.rawValue)
                        .font(.system(size: 14, weight: .bold)) // TODO: [Compass] -> Font.Compass.bodySmall
                }
                .foregroundColor(.white) // TODO: [Compass] -> Color.Compass.textPrimary
                .padding(.horizontal, 16) // TODO: [Compass] -> CGFloat.Compass.base
                .padding(.vertical, 10) // TODO: [Compass] -> CGFloat.Compass.sm or .md
                .background(
                    RoundedRectangle(cornerRadius: 10) // TODO: [Compass] -> CGFloat.CompassRadius.sm (8) or .md (12)
                        .fill(Color.white.opacity(0.1)) // TODO: [Compass] -> Color.Compass.surfaceElevated
                )
            }

            // New Game button
            Button(action: {
                withAnimation(.spring()) { // TODO: [Compass] -> Animation.Compass.snappy
                    gameLogic.newGame()
                }
            }) {
                HStack(spacing: 8) { // TODO: [Compass] -> CGFloat.Compass.sm
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 16, weight: .bold)) // TODO: [Compass] -> Font.Compass.body
                    Text(gameLogic.gameResult == .playing ? "Restart" : "Play Again")
                        .font(.system(size: 16, weight: .bold)) // TODO: [Compass] -> Font.Compass.body (17pt Lato)
                }
                .foregroundColor(.white) // TODO: [Compass] -> Color.Compass.textPrimary
                .padding(.horizontal, 20) // TODO: [Compass] -> CGFloat.Compass.lg
                .padding(.vertical, 12) // TODO: [Compass] -> CGFloat.Compass.md
            }
            .buttonStyle(.glass)
        }
    }
}

#Preview {
    ConnectFourView()
}
