//
//  TicTacToeView.swift
//  SwiftUI2048
//
//  Main view for the Tic-Tac-Toe game.
//

// TODO: [Compass] Replace all hardcoded colors with Color.Compass.* tokens
// TODO: [Compass] Replace system fonts with Font.Compass.* (Playfair Display headlines, Montserrat labels, Lato body)
// TODO: [Compass] Replace hardcoded spacing with CGFloat.Compass.* (xxs/xs/sm/md/base/lg/xl)
// TODO: [Compass] Replace hardcoded corner radii with CGFloat.CompassRadius.* (xs/sm/md/lg/xl)
// TODO: [Compass] Replace shadows with .compassShadow(.sm/.md/.lg/.xl) navy-based
// TODO: [Compass] Replace .spring() animations with Animation.Compass.* (standard/snappy/expressive/smooth/micro)
// TODO: [Compass] Make dark-only background adaptive for light/dark mode
// TODO: [Compass] Add .sensoryFeedback haptics on player moves, wins, draws, and game restart

import SwiftUI

struct TicTacToeView: View {
    @StateObject private var gameLogic = TicTacToeGameLogic()

    var body: some View {
        ZStack {
            // Background (matching other games)
            LinearGradient( // TODO: [Compass] -> Color.Compass.surfacePrimary (adaptive light/dark)
                gradient: Gradient(colors: [
                    Color(red: 0.10, green: 0.12, blue: 0.16), // TODO: [Compass] hardcoded dark color
                    Color(red: 0.15, green: 0.17, blue: 0.22)  // TODO: [Compass] hardcoded dark color
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .edgesIgnoringSafeArea(.all)

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, 8) // TODO: [Compass] -> .padding(.top, .Compass.sm)
                    .padding(.bottom, 16) // TODO: [Compass] -> .padding(.bottom, .Compass.base)

                Spacer()

                // Turn indicator
                turnIndicator
                    .padding(.bottom, 20)

                // Game Board
                gameBoard
                    .padding(.horizontal, 20)

                Spacer()

                // Game result or reset button
                bottomView
                    .padding(.bottom, 32)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Player Score (You)
            VStack(alignment: .leading, spacing: 2) {
                Text("YOU")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] -> Font.Compass.eyebrow (11pt Montserrat)
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] -> Color.Compass.textSecondary
                Text("\(gameLogic.playerScore)")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] -> Font.Compass.sectionTitle (28pt Playfair Display)
                    .foregroundColor(Player.x.color) // TODO: [Compass] -> Color.Compass.terracotta
                    .shadow(color: Player.x.color.opacity(0.5), radius: 8, x: 0, y: 0)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("TicTacToe")
                .font(Font.system(size: 32).weight(.black)) // TODO: [Compass] -> Font.Compass.sectionTitle (28pt Playfair Display) or custom 32pt
                .foregroundColor(.white) // TODO: [Compass] -> Color.Compass.textPrimary
                .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 10, x: 0, y: 0) // TODO: [Compass] -> .compassShadow(.md)

            Spacer()

            // AI Score
            VStack(alignment: .trailing, spacing: 2) {
                Text("AI")
                    .font(.system(size: 10, weight: .bold)) // TODO: [Compass] -> Font.Compass.eyebrow
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] -> Color.Compass.textSecondary
                Text("\(gameLogic.aiScore)")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] -> Font.Compass.sectionTitle
                    .foregroundColor(Player.o.color) // TODO: [Compass] -> Color.Compass.coral
                    .shadow(color: Player.o.color.opacity(0.5), radius: 8, x: 0, y: 0)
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
                        .frame(width: 12, height: 12)
                        .shadow(color: gameLogic.currentPlayer.color.opacity(0.8), radius: 4)

                    Text(gameLogic.currentPlayer == .x ? "Your turn" : "AI thinking...")
                        .font(.system(size: 16, weight: .semibold)) // TODO: [Compass] -> Font.Compass.body (17pt Lato)
                        .foregroundColor(.white.opacity(0.8)) // TODO: [Compass] -> Color.Compass.textPrimary
                }
            } else {
                Text(resultText)
                    .font(.system(size: 20, weight: .bold)) // TODO: [Compass] -> Font.Compass.cardTitle (22pt Playfair Display)
                    .foregroundColor(resultColor) // TODO: [Compass] -> Color.Compass.statusSuccess / statusError based on result
                    .shadow(color: resultColor.opacity(0.5), radius: 8)
            }
        }
    }

    private var resultText: String {
        switch gameLogic.gameResult {
        case .won(let player):
            return player == .x ? "You Won!" : "AI Won!"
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
        case .draw:
            return .white
        case .playing:
            return .white
        }
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        VStack(spacing: 8) { // TODO: [Compass] -> CGFloat.Compass.sm
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 8) { // TODO: [Compass] -> CGFloat.Compass.sm
                    ForEach(0..<3, id: \.self) { col in
                        TicTacToeCellView(
                            player: gameLogic.board[row][col],
                            isWinningCell: isWinningCell(row: row, col: col),
                            isPlayable: gameLogic.gameResult == .playing &&
                                        gameLogic.currentPlayer == .x &&
                                        gameLogic.board[row][col] == .none
                        ) {
                            gameLogic.makeMove(row: row, col: col)
                        }
                    }
                }
            }
        }
        .padding(16) // TODO: [Compass] -> CGFloat.Compass.base
        .background(
            RoundedRectangle(cornerRadius: 16) // TODO: [Compass] -> CGFloat.CompassRadius.lg (20)
                .fill(Color.white.opacity(0.05)) // TODO: [Compass] -> Color.Compass.surfaceElevated
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16) // TODO: [Compass] -> CGFloat.CompassRadius.lg
                .stroke(Color.white.opacity(0.1), lineWidth: 1) // TODO: [Compass] -> Color.Compass.borderSubtle
        )
    }

    private func isWinningCell(row: Int, col: Int) -> Bool {
        guard let line = gameLogic.winningLine else { return false }
        return line.contains { $0.row == row && $0.col == col }
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        Button(action: {
            withAnimation(.spring()) { // TODO: [Compass] -> Animation.Compass.snappy
                gameLogic.newGame()
            }
        }) {
            HStack(spacing: 8) { // TODO: [Compass] -> CGFloat.Compass.sm
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 18, weight: .bold)) // TODO: [Compass] -> Font.Compass.body
                Text(gameLogic.gameResult == .playing ? "Restart" : "Play Again")
                    .font(.system(size: 16, weight: .bold)) // TODO: [Compass] -> Font.Compass.body (17pt Lato)
            }
            .foregroundColor(.white) // TODO: [Compass] -> Color.Compass.textPrimary
            .padding(.horizontal, 24) // TODO: [Compass] -> CGFloat.Compass.xl
            .padding(.vertical, 12) // TODO: [Compass] -> CGFloat.Compass.md
        }
        .buttonStyle(.glass)
    }
}

// MARK: - Cell View

struct TicTacToeCellView: View {
    let player: Player
    let isWinningCell: Bool
    let isPlayable: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                // Background
                RoundedRectangle(cornerRadius: 12) // TODO: [Compass] -> CGFloat.CompassRadius.md
                    .fill(cellBackground)
                    .frame(width: 90, height: 90)

                // Border
                RoundedRectangle(cornerRadius: 12) // TODO: [Compass] -> CGFloat.CompassRadius.md
                    .stroke(borderColor, lineWidth: isWinningCell ? 3 : 1) // TODO: [Compass] borderColor -> Color.Compass.borderDefault / borderSubtle
                    .frame(width: 90, height: 90)

                // Player symbol
                if player != .none {
                    Text(player.rawValue)
                        .font(.system(size: 48, weight: .black)) // TODO: [Compass] -> custom Playfair Display at 48pt
                        .foregroundColor(player.color) // TODO: [Compass] -> Color.Compass.terracotta / .coral per player
                        .shadow(color: player.color.opacity(0.5), radius: isWinningCell ? 10 : 4) // TODO: [Compass] -> .compassShadow(.md/.lg)
                        .scaleEffect(isWinningCell ? 1.1 : 1.0)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(!isPlayable)
        .opacity(isPlayable ? 1.0 : (player == .none ? 0.5 : 1.0))
    }

    private var cellBackground: some ShapeStyle {
        if isWinningCell {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [player.color.opacity(0.3), player.color.opacity(0.1)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        } else {
            return AnyShapeStyle(Color.white.opacity(0.05)) // TODO: [Compass] -> Color.Compass.surfaceElevated
        }
    }

    private var borderColor: Color {
        if isWinningCell {
            return player.color
        } else if isPlayable {
            return Color.white.opacity(0.3) // TODO: [Compass] -> Color.Compass.borderDefault
        } else {
            return Color.white.opacity(0.1) // TODO: [Compass] -> Color.Compass.borderSubtle
        }
    }
}

#if DEBUG
struct TicTacToeView_Previews: PreviewProvider {
    static var previews: some View {
        TicTacToeView()
    }
}
#endif
