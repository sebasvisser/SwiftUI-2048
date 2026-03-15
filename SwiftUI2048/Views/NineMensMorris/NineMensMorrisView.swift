//
//  NineMensMorrisView.swift
//  SwiftUI2048
//
//  Main view for Nine Men's Morris (Mill) board game.
//

import SwiftUI

struct NineMensMorrisView: View {
    @State private var gameLogic = NineMensMorrisGameLogic()

    var body: some View {
        ZStack {
            Color.Compass.surfacePrimary
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, .Compass.sm)
                    .padding(.bottom, .Compass.md)

                // Status indicator
                statusView
                    .padding(.bottom, .Compass.base)

                // Game Board
                gameBoard
                    .padding(.horizontal, .Compass.base)

                Spacer()

                // Piece count
                pieceCountView
                    .padding(.bottom, .Compass.base)

                // Bottom controls
                bottomView
                    .padding(.bottom, .Compass.xxl)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Player wins
            VStack(alignment: .leading, spacing: .Compass.xxs) {
                HStack(spacing: .Compass.xs) {
                    Circle()
                        .fill(Color.Compass.surfaceElevated)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color.Compass.borderDefault, lineWidth: 1))
                    Text("YOU")
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textSecondary)
                }
                Text("\(gameLogic.playerWins)")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            VStack(spacing: .Compass.xxs) {
                Text("Morris")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .compassShadow(.lg)

                Text("Nine Men's")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
            }

            Spacer()

            // AI wins
            VStack(alignment: .trailing, spacing: .Compass.xxs) {
                HStack(spacing: .Compass.xs) {
                    Text("AI")
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textSecondary)
                    Circle()
                        .fill(Color.Compass.interactiveSecondary)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color.Compass.borderDefault, lineWidth: 1))
                }
                Text("\(gameLogic.aiWins)")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, .Compass.base)
    }

    // MARK: - Status View

    private var statusView: some View {
        Group {
            if gameLogic.gameResult == .playing {
                VStack(spacing: .Compass.xs) {
                    if gameLogic.mustRemovePiece {
                        Text("Remove opponent's piece!")
                            .font(.Compass.body)
                            .foregroundStyle(Color.Compass.coral)
                    } else {
                        Text(gameLogic.currentPlayer == .player ? "Your turn" : "AI thinking...")
                            .font(.Compass.body)
                            .foregroundStyle(Color.Compass.textPrimary)
                    }

                    Text(phaseText)
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textSecondary)
                }
            } else {
                Text(resultText)
                    .font(.Compass.cardTitle)
                    .foregroundStyle(resultColor)
                    .compassShadow(.lg)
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
                ? Color.Compass.olive
                : Color.Compass.coral
        }
        return Color.Compass.textPrimary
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
                // Board background - warm sand/stone
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .fill(Color.Compass.surfaceWarm)
                    .compassShadow(.lg)

                // Draw the three squares
                Group {
                    // Outer square
                    Rectangle()
                        .stroke(Color.Compass.interactiveSecondary, lineWidth: 3)
                        .frame(width: outerSize, height: outerSize)

                    // Middle square
                    Rectangle()
                        .stroke(Color.Compass.interactiveSecondary, lineWidth: 3)
                        .frame(width: middleSize, height: middleSize)

                    // Inner square
                    Rectangle()
                        .stroke(Color.Compass.interactiveSecondary, lineWidth: 3)
                        .frame(width: innerSize, height: innerSize)

                    // Cross lines connecting squares
                    // Top
                    Path { path in
                        path.move(to: CGPoint(x: size/2, y: padding))
                        path.addLine(to: CGPoint(x: size/2, y: padding + (outerSize - innerSize)/2))
                    }
                    .stroke(Color.Compass.interactiveSecondary, lineWidth: 3)

                    // Bottom
                    Path { path in
                        path.move(to: CGPoint(x: size/2, y: size - padding))
                        path.addLine(to: CGPoint(x: size/2, y: size - padding - (outerSize - innerSize)/2))
                    }
                    .stroke(Color.Compass.interactiveSecondary, lineWidth: 3)

                    // Left
                    Path { path in
                        path.move(to: CGPoint(x: padding, y: size/2))
                        path.addLine(to: CGPoint(x: padding + (outerSize - innerSize)/2, y: size/2))
                    }
                    .stroke(Color.Compass.interactiveSecondary, lineWidth: 3)

                    // Right
                    Path { path in
                        path.move(to: CGPoint(x: size - padding, y: size/2))
                        path.addLine(to: CGPoint(x: size - padding - (outerSize - innerSize)/2, y: size/2))
                    }
                    .stroke(Color.Compass.interactiveSecondary, lineWidth: 3)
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
            withAnimation(Animation.Compass.standard) {
                gameLogic.handleTap(at: index)
            }
        }) {
            ZStack {
                // Position indicator
                if piece == nil {
                    Circle()
                        .fill(Color.Compass.borderStrong)
                        .frame(width: 16, height: 16)

                    if isValid && !gameLogic.mustRemovePiece {
                        Circle()
                            .stroke(Color.Compass.olive.opacity(0.6), lineWidth: 2)
                            .frame(width: 24, height: 24)
                    }
                }

                // Piece
                if let player = piece {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: player == .player
                                    ? [Color.white, Color.Compass.surfaceElevated]
                                    : [Color.Compass.interactiveSecondary, Color.Compass.interactiveSecondary.opacity(0.7)],
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: 20
                            )
                        )
                        .frame(width: 36, height: 36)
                        .compassShadow(.sm)
                        .overlay(
                            Circle()
                                .stroke(
                                    isSelected ? Color.Compass.gold :
                                    isInMill ? Color.Compass.olive :
                                    (isValid && gameLogic.mustRemovePiece) ? Color.Compass.coral :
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
        .sensoryFeedback(.impact, trigger: gameLogic.board.map { $0?.rawValue ?? -1 })
    }

    // MARK: - Piece Count View

    private var pieceCountView: some View {
        HStack(spacing: .Compass.xxxl) {
            VStack(spacing: .Compass.xs) {
                Text("Your pieces")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                HStack(spacing: .Compass.xs) {
                    ForEach(0..<gameLogic.playerPieceCount, id: \.self) { _ in
                        Circle()
                            .fill(Color.Compass.surfaceElevated)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(Color.Compass.borderDefault, lineWidth: 0.5))
                    }
                }
            }

            VStack(spacing: .Compass.xs) {
                Text("AI pieces")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                HStack(spacing: .Compass.xs) {
                    ForEach(0..<gameLogic.aiPieceCount, id: \.self) { _ in
                        Circle()
                            .fill(Color.Compass.interactiveSecondary)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(Color.Compass.borderDefault, lineWidth: 0.5))
                    }
                }
            }
        }
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        HStack(spacing: .Compass.base) {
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
                        .font(.Compass.body)
                    Text(gameLogic.difficulty.rawValue)
                        .font(.Compass.body)
                }
                .foregroundStyle(Color.Compass.textPrimary)
                .padding(.horizontal, .Compass.base)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.sm)
                        .fill(Color.Compass.surfaceElevated)
                )
            }

            // New Game button
            Button(action: {
                withAnimation(Animation.Compass.standard) {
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
    NineMensMorrisView()
}
