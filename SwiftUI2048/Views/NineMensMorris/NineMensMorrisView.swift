//
//  NineMensMorrisView.swift
//  SwiftUI2048
//
//  Main view for Nine Men's Morris (Mill) board game.
//

import SwiftUI

struct NineMensMorrisView: View {
    @StateObject private var gameLogic = NineMensMorrisGameLogic()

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

                // Status indicator
                statusView
                    .padding(.bottom, 16)

                // Game Board
                gameBoard
                    .padding(.horizontal, 16)

                Spacer()

                // Piece count
                pieceCountView
                    .padding(.bottom, 16)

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
                HStack(spacing: 4) {
                    Circle()
                        .fill(MorrisPlayer.player.color)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color.gray, lineWidth: 1))
                    Text("YOU")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.5))
                }
                Text("\(gameLogic.playerWins)")
                    .font(Font.system(size: 24).weight(.black))
                    .foregroundColor(.white)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            VStack(spacing: 2) {
                Text("Morris")
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(.white)
                    .shadow(color: Color(red: 0.6, green: 0.5, blue: 0.3, opacity: 0.5), radius: 10)

                Text("Nine Men's")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.6))
            }

            Spacer()

            // AI wins
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 4) {
                    Text("AI")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.5))
                    Circle()
                        .fill(MorrisPlayer.ai.color)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color.gray, lineWidth: 1))
                }
                Text("\(gameLogic.aiWins)")
                    .font(Font.system(size: 24).weight(.black))
                    .foregroundColor(.white)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Status View

    private var statusView: some View {
        Group {
            if gameLogic.gameResult == .playing {
                VStack(spacing: 4) {
                    if gameLogic.mustRemovePiece {
                        Text("Remove opponent's piece!")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(Color(red: 0.9, green: 0.3, blue: 0.3))
                    } else {
                        Text(gameLogic.currentPlayer == .player ? "Your turn" : "AI thinking...")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white.opacity(0.8))
                    }

                    Text(phaseText)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                }
            } else {
                Text(resultText)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(resultColor)
                    .shadow(color: resultColor.opacity(0.5), radius: 8)
            }
        }
    }

    private var phaseText: String {
        switch gameLogic.gamePhase {
        case .placement:
            return "Placement phase"
        case .movement:
            return "Movement phase"
        case .flying(let player):
            return player == .player ? "You can fly!" : "AI can fly!"
        }
    }

    private var resultText: String {
        if case .won(let player) = gameLogic.gameResult {
            return player == .player ? "You Won!" : "AI Won!"
        }
        return ""
    }

    private var resultColor: Color {
        if case .won(let player) = gameLogic.gameResult {
            return player == .player
                ? Color(red: 0.2, green: 0.8, blue: 0.4)
                : Color(red: 0.9, green: 0.3, blue: 0.3)
        }
        return .white
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let padding: CGFloat = 30
            let outerSize = size - padding * 2
            let middleSize = outerSize * 0.66
            let innerSize = outerSize * 0.33

            ZStack {
                // Board background
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(red: 0.7, green: 0.6, blue: 0.5))
                    .shadow(color: Color.black.opacity(0.4), radius: 10, x: 0, y: 5)

                // Draw the three squares
                Group {
                    // Outer square
                    Rectangle()
                        .stroke(Color(red: 0.3, green: 0.25, blue: 0.2), lineWidth: 3)
                        .frame(width: outerSize, height: outerSize)

                    // Middle square
                    Rectangle()
                        .stroke(Color(red: 0.3, green: 0.25, blue: 0.2), lineWidth: 3)
                        .frame(width: middleSize, height: middleSize)

                    // Inner square
                    Rectangle()
                        .stroke(Color(red: 0.3, green: 0.25, blue: 0.2), lineWidth: 3)
                        .frame(width: innerSize, height: innerSize)

                    // Cross lines connecting squares
                    // Top
                    Path { path in
                        path.move(to: CGPoint(x: size/2, y: padding))
                        path.addLine(to: CGPoint(x: size/2, y: padding + (outerSize - innerSize)/2))
                    }
                    .stroke(Color(red: 0.3, green: 0.25, blue: 0.2), lineWidth: 3)

                    // Bottom
                    Path { path in
                        path.move(to: CGPoint(x: size/2, y: size - padding))
                        path.addLine(to: CGPoint(x: size/2, y: size - padding - (outerSize - innerSize)/2))
                    }
                    .stroke(Color(red: 0.3, green: 0.25, blue: 0.2), lineWidth: 3)

                    // Left
                    Path { path in
                        path.move(to: CGPoint(x: padding, y: size/2))
                        path.addLine(to: CGPoint(x: padding + (outerSize - innerSize)/2, y: size/2))
                    }
                    .stroke(Color(red: 0.3, green: 0.25, blue: 0.2), lineWidth: 3)

                    // Right
                    Path { path in
                        path.move(to: CGPoint(x: size - padding, y: size/2))
                        path.addLine(to: CGPoint(x: size - padding - (outerSize - innerSize)/2, y: size/2))
                    }
                    .stroke(Color(red: 0.3, green: 0.25, blue: 0.2), lineWidth: 3)
                }

                // Draw positions
                ForEach(0..<24, id: \.self) { index in
                    let pos = getPosition(for: index, size: size, padding: padding, outerSize: outerSize)
                    positionView(at: index, position: pos)
                }
            }
            .frame(width: size, height: size)
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func getPosition(for index: Int, size: CGFloat, padding: CGFloat, outerSize: CGFloat) -> CGPoint {
        let ring = index / 8
        let pos = index % 8

        let ringSize: CGFloat
        switch ring {
        case 0: ringSize = outerSize
        case 1: ringSize = outerSize * 0.66
        default: ringSize = outerSize * 0.33
        }

        let offset = (outerSize - ringSize) / 2
        let x: CGFloat
        let y: CGFloat

        switch pos {
        case 0: x = padding + offset; y = padding + offset
        case 1: x = size / 2; y = padding + offset
        case 2: x = size - padding - offset; y = padding + offset
        case 3: x = size - padding - offset; y = size / 2
        case 4: x = size - padding - offset; y = size - padding - offset
        case 5: x = size / 2; y = size - padding - offset
        case 6: x = padding + offset; y = size - padding - offset
        case 7: x = padding + offset; y = size / 2
        default: x = 0; y = 0
        }

        return CGPoint(x: x, y: y)
    }

    private func positionView(at index: Int, position: CGPoint) -> some View {
        let piece = gameLogic.board[index]
        let isSelected = gameLogic.selectedPosition == index
        let isInMill = gameLogic.lastMill?.contains(index) ?? false
        let isValid = gameLogic.currentPlayer == .player && gameLogic.isValidMove(position: index)

        return Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                gameLogic.handleTap(at: index)
            }
        }) {
            ZStack {
                // Position indicator
                if piece == nil {
                    Circle()
                        .fill(Color(red: 0.5, green: 0.4, blue: 0.3))
                        .frame(width: 16, height: 16)

                    if isValid && !gameLogic.mustRemovePiece {
                        Circle()
                            .stroke(Color.green.opacity(0.6), lineWidth: 2)
                            .frame(width: 24, height: 24)
                    }
                }

                // Piece
                if let player = piece {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: player == .player
                                    ? [Color.white, Color(white: 0.85)]
                                    : [Color(white: 0.3), Color(white: 0.1)],
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: 20
                            )
                        )
                        .frame(width: 36, height: 36)
                        .shadow(color: Color.black.opacity(0.4), radius: 3, x: 1, y: 2)
                        .overlay(
                            Circle()
                                .stroke(
                                    isSelected ? Color.yellow :
                                    isInMill ? Color.green :
                                    (isValid && gameLogic.mustRemovePiece) ? Color.red :
                                    Color.clear,
                                    lineWidth: 3
                                )
                        )
                        .scaleEffect(isSelected ? 1.1 : 1.0)
                }
            }
        }
        .position(position)
        .buttonStyle(.plain)
        .disabled(gameLogic.currentPlayer != .player || gameLogic.gameResult != .playing)
    }

    // MARK: - Piece Count View

    private var pieceCountView: some View {
        HStack(spacing: 40) {
            VStack(spacing: 4) {
                Text("Your pieces")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
                HStack(spacing: 4) {
                    ForEach(0..<gameLogic.playerPieceCount, id: \.self) { _ in
                        Circle()
                            .fill(MorrisPlayer.player.color)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(Color.gray.opacity(0.5), lineWidth: 0.5))
                    }
                }
            }

            VStack(spacing: 4) {
                Text("AI pieces")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
                HStack(spacing: 4) {
                    ForEach(0..<gameLogic.aiPieceCount, id: \.self) { _ in
                        Circle()
                            .fill(MorrisPlayer.ai.color)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(Color.gray.opacity(0.5), lineWidth: 0.5))
                    }
                }
            }
        }
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        HStack(spacing: 16) {
            // Difficulty picker
            Menu {
                ForEach(MorrisDifficulty.allCases, id: \.self) { diff in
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
struct NineMensMorrisView_Previews: PreviewProvider {
    static var previews: some View {
        NineMensMorrisView()
    }
}
#endif
