//
//  MancalaView.swift
//  SwiftUI2048
//
//  Main view for the Mancala (Kalah) board game.
//

import SwiftUI

struct MancalaView: View {
    @StateObject private var gameLogic = MancalaGameLogic()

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
                    .padding(.bottom, 16)

                // Turn indicator
                turnIndicator
                    .padding(.bottom, 16)

                // Game Board
                gameBoard
                    .padding(.horizontal, 8)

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
            // Player wins
            VStack(alignment: .leading, spacing: 2) {
                Text("YOUR WINS")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(gameLogic.playerWins)")
                    .font(Font.system(size: 24).weight(.black))
                    .foregroundColor(.white)
            }
            .frame(width: 80, alignment: .leading)

            Spacer()

            // Title
            Text("Mancala")
                .font(Font.system(size: 28).weight(.black))
                .foregroundColor(.white)
                .shadow(color: Color(red: 0.6, green: 0.4, blue: 0.2, opacity: 0.5), radius: 10)

            Spacer()

            // AI wins
            VStack(alignment: .trailing, spacing: 2) {
                Text("AI WINS")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(gameLogic.aiWins)")
                    .font(Font.system(size: 24).weight(.black))
                    .foregroundColor(.white)
            }
            .frame(width: 80, alignment: .trailing)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Turn Indicator

    private var turnIndicator: some View {
        Group {
            if gameLogic.gameResult == .playing {
                Text(gameLogic.currentPlayer == .player ? "Your turn" : "AI thinking...")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white.opacity(0.8))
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
                ? Color(red: 0.2, green: 0.8, blue: 0.4)
                : Color(red: 0.9, green: 0.3, blue: 0.3)
        case .draw, .playing:
            return .white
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
                // Board background (wooden look)
                RoundedRectangle(cornerRadius: 16)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.4, green: 0.28, blue: 0.18),
                                Color(red: 0.35, green: 0.22, blue: 0.12)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .shadow(color: Color.black.opacity(0.5), radius: 10, x: 0, y: 5)

                HStack(spacing: 8) {
                    // AI Store (left)
                    storeView(seeds: gameLogic.aiScore, isPlayer: false)
                        .frame(width: storeWidth, height: boardHeight - 32)

                    // Pits area
                    VStack(spacing: 12) {
                        // AI pits (top row, right to left: indices 12, 11, 10, 9, 8, 7)
                        HStack(spacing: 8) {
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
                        HStack(spacing: 8) {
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
                .padding(16)
            }
            .frame(width: boardWidth, height: boardHeight)
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
        .frame(height: 200)
    }

    private func storeView(seeds: Int, isPlayer: Bool) -> some View {
        ZStack {
            // Store pit (elongated)
            RoundedRectangle(cornerRadius: 25)
                .fill(Color(red: 0.25, green: 0.15, blue: 0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 25)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )

            VStack(spacing: 4) {
                Text(isPlayer ? "YOU" : "AI")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))

                Text("\(seeds)")
                    .font(.system(size: 28, weight: .black))
                    .foregroundColor(.white)
            }
        }
    }

    private func pitView(seeds: Int, index: Int, isPlayer: Bool, size: CGFloat) -> some View {
        let canPlay = isPlayer &&
            gameLogic.currentPlayer == .player &&
            gameLogic.gameResult == .playing &&
            seeds > 0

        return Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                gameLogic.makeMove(pitIndex: index)
            }
        }) {
            ZStack {
                // Pit background
                Circle()
                    .fill(Color(red: 0.22, green: 0.13, blue: 0.07))
                    .overlay(
                        Circle()
                            .stroke(
                                canPlay
                                    ? Color(red: 0.8, green: 0.6, blue: 0.3)
                                    : Color.white.opacity(0.1),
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
                                    Color(red: 0.8, green: 0.6, blue: 0.4),
                                    Color(red: 0.5, green: 0.35, blue: 0.2)
                                ],
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: size * 0.2
                            )
                        )
                        .frame(width: size * 0.25, height: size * 0.25)
                        .offset(seedOffset(index: i, count: count, size: size))
                        .shadow(color: Color.black.opacity(0.3), radius: 2, x: 1, y: 1)
                }
            } else {
                // Show count
                Text("\(count)")
                    .font(.system(size: size * 0.4, weight: .bold))
                    .foregroundColor(Color(red: 0.8, green: 0.6, blue: 0.4))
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
        HStack(spacing: 16) {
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
struct MancalaView_Previews: PreviewProvider {
    static var previews: some View {
        MancalaView()
    }
}
#endif
