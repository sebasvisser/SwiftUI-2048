//
//  TicTacToeView.swift
//  SwiftUI2048
//
//  Main view for the Tic-Tac-Toe game.
//

import SwiftUI

struct TicTacToeView: View {
    @StateObject private var gameLogic = TicTacToeGameLogic()

    var body: some View {
        ZStack {
            // Background (matching other games)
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
                    .padding(.bottom, 16)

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
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(gameLogic.playerScore)")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(Player.x.color)
                    .shadow(color: Player.x.color.opacity(0.5), radius: 8, x: 0, y: 0)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("TicTacToe")
                .font(Font.system(size: 32).weight(.black))
                .foregroundColor(.white)
                .shadow(color: Color(red: 0.61, green: 0.15, blue: 0.69, opacity: 0.5), radius: 10, x: 0, y: 0)

            Spacer()

            // AI Score
            VStack(alignment: .trailing, spacing: 2) {
                Text("AI")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(gameLogic.aiScore)")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(Player.o.color)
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
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))
                }
            } else {
                Text(resultText)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(resultColor)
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
        VStack(spacing: 8) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: 8) {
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
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }

    private func isWinningCell(row: Int, col: Int) -> Bool {
        guard let line = gameLogic.winningLine else { return false }
        return line.contains { $0.row == row && $0.col == col }
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        Button(action: {
            withAnimation(.spring()) {
                gameLogic.newGame()
            }
        }) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 18, weight: .bold))
                Text(gameLogic.gameResult == .playing ? "Restart" : "Play Again")
                    .font(.system(size: 16, weight: .bold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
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
                RoundedRectangle(cornerRadius: 12)
                    .fill(cellBackground)
                    .frame(width: 90, height: 90)

                // Border
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: isWinningCell ? 3 : 1)
                    .frame(width: 90, height: 90)

                // Player symbol
                if player != .none {
                    Text(player.rawValue)
                        .font(.system(size: 48, weight: .black))
                        .foregroundColor(player.color)
                        .shadow(color: player.color.opacity(0.5), radius: isWinningCell ? 10 : 4)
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
            return AnyShapeStyle(Color.white.opacity(0.05))
        }
    }

    private var borderColor: Color {
        if isWinningCell {
            return player.color
        } else if isPlayable {
            return Color.white.opacity(0.3)
        } else {
            return Color.white.opacity(0.1)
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
