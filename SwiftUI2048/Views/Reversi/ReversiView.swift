//
//  ReversiView.swift
//  SwiftUI2048
//
//  Main view for the Reversi (Othello) game.
//

// TODO: [Compass] Replace all hardcoded colors with Color.Compass.* tokens
// TODO: [Compass] Replace system fonts with Font.Compass.* (Playfair Display headlines, Montserrat labels, Lato body)
// TODO: [Compass] Replace hardcoded spacing with CGFloat.Compass.* (xxs/xs/sm/md/base/lg/xl)
// TODO: [Compass] Replace hardcoded corner radii with CGFloat.CompassRadius.* (xs/sm/md/lg/xl)
// TODO: [Compass] Replace shadows with .compassShadow(.sm/.md/.lg/.xl) navy-based
// TODO: [Compass] Replace .spring() animations with Animation.Compass.* (standard/snappy/expressive/smooth/micro)
// TODO: [Compass] Make dark-only background adaptive for light/dark mode
// TODO: [Compass] Add .sensoryFeedback haptics on disc placement, flips, wins, and game restart
// TODO: [Compass] Board green felt (0.0, 0.4, 0.2) -> Color.Compass.olive (Mediterranean olive board)
// TODO: [Compass] Cell green (0.0, 0.35, 0.18) -> slightly darker Color.Compass.olive variant

import SwiftUI

struct ReversiView: View {
    @State private var gameLogic = ReversiGameLogic()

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
                    .padding(.horizontal, 16)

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
            // Black (You) Score
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(ReversiPlayer.black.color) // TODO: [Compass] -> Color.Compass.terracotta (Mediterranean dark piece)
                        .frame(width: 14, height: 14)
                        .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1)) // TODO: [Compass] -> Color.Compass.borderSubtle
                    Text("YOU")
                        .font(.system(size: 10, weight: .bold)) // TODO: [Compass] -> Font.Compass.eyebrow (11pt Montserrat)
                        .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] -> Color.Compass.textSecondary
                }
                Text("\(gameLogic.blackCount)")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] -> Font.Compass.sectionTitle (28pt Playfair Display)
                    .foregroundColor(.white) // TODO: [Compass] -> Color.Compass.textPrimary
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("Reversi")
                .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] -> Font.Compass.sectionTitle (28pt Playfair Display)
                .foregroundColor(.white) // TODO: [Compass] -> Color.Compass.textPrimary
                .shadow(color: Color(red: 0.0, green: 0.5, blue: 0.3, opacity: 0.5), radius: 10) // TODO: [Compass] -> .compassShadow(.md)

            Spacer()

            // White (AI) Score
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 4) {
                    Text("AI")
                        .font(.system(size: 10, weight: .bold)) // TODO: [Compass] -> Font.Compass.eyebrow
                        .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] -> Color.Compass.textSecondary
                    Circle()
                        .fill(ReversiPlayer.white.color) // TODO: [Compass] -> Color.Compass.gold (Mediterranean light piece)
                        .frame(width: 14, height: 14)
                        .shadow(color: Color.black.opacity(0.3), radius: 2) // TODO: [Compass] -> .compassShadow(.sm)
                }
                Text("\(gameLogic.whiteCount)")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] -> Font.Compass.sectionTitle
                    .foregroundColor(.white) // TODO: [Compass] -> Color.Compass.textPrimary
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
                        .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1)) // TODO: [Compass] -> Color.Compass.borderSubtle

                    Text(gameLogic.currentPlayer == .black ? "Your turn" : "AI thinking...")
                        .font(.system(size: 16, weight: .semibold)) // TODO: [Compass] -> Font.Compass.body (17pt Lato)
                        .foregroundColor(.white.opacity(0.8)) // TODO: [Compass] -> Color.Compass.textPrimary
                }
            } else {
                Text(resultText)
                    .font(.system(size: 20, weight: .bold)) // TODO: [Compass] -> Font.Compass.cardTitle (22pt Playfair Display)
                    .foregroundColor(resultColor) // TODO: [Compass] -> Color.Compass.statusSuccess / statusError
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
            return player == .black ? Color(red: 0.2, green: 0.8, blue: 0.4) : Color(red: 0.9, green: 0.3, blue: 0.3) // TODO: [Compass] -> Color.Compass.statusSuccess / .statusError
        case .draw, .playing:
            return .white
        }
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let cellSize = size / CGFloat(ReversiGameLogic.size)

            ZStack {
                // Board background (green felt)
                RoundedRectangle(cornerRadius: 8) // TODO: [Compass] -> CGFloat.CompassRadius.sm
                    .fill(Color(red: 0.0, green: 0.4, blue: 0.2)) // TODO: [Compass] -> Color.Compass.olive (Mediterranean olive board felt)
                    .shadow(color: Color.black.opacity(0.4), radius: 10, x: 0, y: 5) // TODO: [Compass] -> .compassShadow(.lg)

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
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { // TODO: [Compass] -> Animation.Compass.expressive
                gameLogic.makeMove(row: row, col: col)
            }
        }) {
            ZStack {
                // Cell background with border
                Rectangle()
                    .fill(Color(red: 0.0, green: 0.35, blue: 0.18)) // TODO: [Compass] -> slightly darker Color.Compass.olive variant
                    .overlay(
                        Rectangle()
                            .stroke(Color.black.opacity(0.3), lineWidth: 0.5) // TODO: [Compass] -> Color.Compass.borderSubtle
                    )

                // Valid move indicator
                if isValid && gameLogic.currentPlayer == .black {
                    Circle()
                        .fill(Color.white.opacity(0.2)) // TODO: [Compass] -> Color.Compass.interactivePrimary.opacity(0.2)
                        .frame(width: size * 0.3, height: size * 0.3)
                }

                // Disc
                if player != .none {
                    Circle()
                        .fill(
                            LinearGradient( // TODO: [Compass] disc colors -> Mediterranean themed: terracotta/coral for black, gold/cream for white
                                colors: player == .black
                                    ? [Color(red: 0.2, green: 0.2, blue: 0.2), Color.black] // TODO: [Compass] -> Color.Compass.terracotta gradient
                                    : [Color.white, Color(red: 0.85, green: 0.85, blue: 0.85)], // TODO: [Compass] -> Color.Compass.gold gradient
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: size * 0.8, height: size * 0.8)
                        .shadow(color: Color.black.opacity(0.4), radius: 3, x: 1, y: 2) // TODO: [Compass] -> .compassShadow(.sm)
                        .overlay(
                            Circle()
                                .stroke(
                                    isLastMove ? Color.yellow : Color.clear, // TODO: [Compass] -> Color.Compass.gold for last move highlight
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
        HStack(spacing: 16) {
            // Toggle valid moves
            Button(action: {
                gameLogic.showValidMoves.toggle()
            }) {
                HStack(spacing: 6) {
                    Image(systemName: gameLogic.showValidMoves ? "eye.fill" : "eye.slash")
                        .font(.system(size: 14, weight: .bold))
                    Text("Hints")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundColor(.white.opacity(gameLogic.showValidMoves ? 1.0 : 0.5)) // TODO: [Compass] -> Color.Compass.textPrimary / .textSecondary
                .padding(.horizontal, 16) // TODO: [Compass] -> CGFloat.Compass.base
                .padding(.vertical, 10) // TODO: [Compass] -> CGFloat.Compass.sm or .md
                .background(
                    RoundedRectangle(cornerRadius: 10) // TODO: [Compass] -> CGFloat.CompassRadius.sm or .md
                        .fill(Color.white.opacity(0.1)) // TODO: [Compass] -> Color.Compass.surfaceElevated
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
                    RoundedRectangle(cornerRadius: 10) // TODO: [Compass] -> CGFloat.CompassRadius.sm or .md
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
                    Text("New")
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
    ReversiView()
}
