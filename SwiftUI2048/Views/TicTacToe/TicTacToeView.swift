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
            Color.Compass.surfacePrimary
                .edgesIgnoringSafeArea(.all)

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, .Compass.sm)
                    .padding(.bottom, .Compass.base)

                Spacer()

                // Turn indicator
                turnIndicator
                    .padding(.bottom, .Compass.lg)

                // Game Board
                gameBoard
                    .padding(.horizontal, .Compass.lg)

                Spacer()

                // Game result or reset button
                bottomView
                    .padding(.bottom, .Compass.xxl)
            }
        }
        .sensoryFeedback(.impact, trigger: gameLogic.currentPlayer)
        .sensoryFeedback(.success, trigger: gameLogic.gameResult == .won(.x))
        .sensoryFeedback(.error, trigger: gameLogic.gameResult == .won(.o))
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Player Score (You)
            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text("YOU")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.playerScore)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Player.x.color)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("TicTacToe")
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .compassShadow(.md)

            Spacer()

            // AI Score
            VStack(alignment: .trailing, spacing: .Compass.xxs) {
                Text("AI")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.aiScore)")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Player.o.color)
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
                        .frame(width: 12, height: 12)
                        .shadow(color: gameLogic.currentPlayer.color.opacity(0.8), radius: 4)

                    Text(gameLogic.currentPlayer == .x ? "Your turn" : "AI thinking...")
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
            return player == .x ? Color.Compass.statusSuccess : Color.Compass.statusError
        case .draw:
            return Color.Compass.textPrimary
        case .playing:
            return Color.Compass.textPrimary
        }
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        VStack(spacing: .Compass.sm) {
            ForEach(0..<3, id: \.self) { row in
                HStack(spacing: .Compass.sm) {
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
        .padding(.Compass.base)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.lg)
                .fill(Color.Compass.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: .CompassRadius.lg)
                .stroke(Color.Compass.borderSubtle, lineWidth: 1)
        )
        .compassShadow(.md)
    }

    private func isWinningCell(row: Int, col: Int) -> Bool {
        guard let line = gameLogic.winningLine else { return false }
        return line.contains { $0.row == row && $0.col == col }
    }

    // MARK: - Bottom View

    private var bottomView: some View {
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
            .padding(.horizontal, .Compass.xl)
            .padding(.vertical, .Compass.md)
        }
        .buttonStyle(.glass)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: gameLogic.board)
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
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .fill(cellBackground)
                    .frame(width: 90, height: 90)

                // Border
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .stroke(borderColor, lineWidth: isWinningCell ? 3 : 1)
                    .frame(width: 90, height: 90)

                // Player symbol
                if player != .none {
                    Text(player.rawValue)
                        .font(.system(size: 48, weight: .black, design: .serif))
                        .foregroundStyle(player.color)
                        .compassShadow(isWinningCell ? .lg : .md)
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
            return AnyShapeStyle(Color.Compass.surfaceElevated)
        }
    }

    private var borderColor: Color {
        if isWinningCell {
            return player.color
        } else if isPlayable {
            return Color.Compass.borderDefault
        } else {
            return Color.Compass.borderSubtle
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
