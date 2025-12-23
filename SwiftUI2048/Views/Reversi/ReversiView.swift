//
//  ReversiView.swift
//  SwiftUI2048
//
//  Main view for the Reversi (Othello) game.
//

import SwiftUI

struct ReversiView: View {
    @StateObject private var gameLogic = ReversiGameLogic()

    var body: some View {
        ZStack {
            // Background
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
                    .padding(.bottom, 12)

                // Turn indicator
                turnIndicator
                    .padding(.bottom, 16)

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
                        .fill(ReversiPlayer.black.color)
                        .frame(width: 14, height: 14)
                        .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1))
                    Text("YOU")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.5))
                }
                Text("\(gameLogic.blackCount)")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(.white)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            Text("Reversi")
                .font(Font.system(size: 28).weight(.black))
                .foregroundColor(.white)
                .shadow(color: Color(red: 0.0, green: 0.5, blue: 0.3, opacity: 0.5), radius: 10)

            Spacer()

            // White (AI) Score
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 4) {
                    Text("AI")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.5))
                    Circle()
                        .fill(ReversiPlayer.white.color)
                        .frame(width: 14, height: 14)
                        .shadow(color: Color.black.opacity(0.3), radius: 2)
                }
                Text("\(gameLogic.whiteCount)")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(.white)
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
                        .overlay(Circle().stroke(Color.white.opacity(0.3), lineWidth: 1))

                    Text(gameLogic.currentPlayer == .black ? "Your turn" : "AI thinking...")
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
            return player == .black ? Color(red: 0.2, green: 0.8, blue: 0.4) : Color(red: 0.9, green: 0.3, blue: 0.3)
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
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(red: 0.0, green: 0.4, blue: 0.2))
                    .shadow(color: Color.black.opacity(0.4), radius: 10, x: 0, y: 5)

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
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                gameLogic.makeMove(row: row, col: col)
            }
        }) {
            ZStack {
                // Cell background with border
                Rectangle()
                    .fill(Color(red: 0.0, green: 0.35, blue: 0.18))
                    .overlay(
                        Rectangle()
                            .stroke(Color.black.opacity(0.3), lineWidth: 0.5)
                    )

                // Valid move indicator
                if isValid && gameLogic.currentPlayer == .black {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: size * 0.3, height: size * 0.3)
                }

                // Disc
                if player != .none {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: player == .black
                                    ? [Color(red: 0.2, green: 0.2, blue: 0.2), Color.black]
                                    : [Color.white, Color(red: 0.85, green: 0.85, blue: 0.85)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: size * 0.8, height: size * 0.8)
                        .shadow(color: Color.black.opacity(0.4), radius: 3, x: 1, y: 2)
                        .overlay(
                            Circle()
                                .stroke(
                                    isLastMove ? Color.yellow : Color.clear,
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
                .foregroundColor(.white.opacity(gameLogic.showValidMoves ? 1.0 : 0.5))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.white.opacity(0.1))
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
                        .font(.system(size: 14, weight: .bold))
                    Text(gameLogic.difficulty.rawValue)
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.white.opacity(0.1))
                )
            }

            // New Game button
            Button(action: {
                withAnimation(.spring()) {
                    gameLogic.newGame()
                }
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 16, weight: .bold))
                    Text("New")
                        .font(.system(size: 16, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
            .buttonStyle(.glass)
        }
    }
}

#if DEBUG
struct ReversiView_Previews: PreviewProvider {
    static var previews: some View {
        ReversiView()
    }
}
#endif
