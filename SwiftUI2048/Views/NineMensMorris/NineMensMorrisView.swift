//
//  NineMensMorrisView.swift
//  SwiftUI2048
//
//  Main view for Nine Men's Morris (Mill) board game.
//

// MARK: - Compass Design System Migration TODOs
//
// TODO: [Compass] Replace all hardcoded colors with Color.Compass.* tokens:
//   - Background gradient → Color.Compass.surfacePrimary
//   - .white.opacity(0.5/0.6) labels → Color.Compass.textSecondary
//   - .white text → Color.Compass.textPrimary
//   - Green win Color(red:0.2,green:0.8,blue:0.4) → Color.Compass.olive
//   - Red loss Color(red:0.9,green:0.3,blue:0.3) → Color.Compass.coral
//   - Color.yellow (selection) → Color.Compass.gold
//   - Color.green (mill/valid) → Color.Compass.olive
//   - Color.red (removal target) → Color.Compass.coral
//   - Color.gray borders → Color.Compass.borderDefault
//
// TODO: [Compass] Replace all hardcoded fonts with Font.Compass.* tokens:
//   - .system(size:28).weight(.black) → Font.Compass.sectionTitle
//   - .system(size:24).weight(.black) → Font.Compass.cardTitle
//   - .system(size:10/12,weight:.bold/.medium) → Font.Compass.eyebrow
//   - .system(size:14/16,weight:.bold/semibold) → Font.Compass.body
//   - .system(size:20,weight:.bold) → Font.Compass.cardTitle
//
// TODO: [Compass] Replace hardcoded spacing with CGFloat.Compass.* tokens:
//   - spacing: 4 → .Compass.xs, spacing: 8 → .Compass.sm
//   - spacing: 12 → .Compass.md, spacing: 16 → .Compass.base
//   - padding(.top, 8) → .Compass.sm, padding(.bottom, 12) → .Compass.md
//   - padding(.bottom, 16) → .Compass.base, padding(.bottom, 32) → 2 * .Compass.base
//   - spacing: 40 → 2 * .Compass.lg
//
// TODO: [Compass] Replace hardcoded corner radii with CGFloat.CompassRadius.* tokens:
//   - cornerRadius: 10 → .CompassRadius.sm
//   - cornerRadius: 12 → .CompassRadius.md
//
// TODO: [Compass] Replace shadows with .compassShadow() modifier:
//   - .shadow(color:.black.opacity(0.4), radius:10) → .compassShadow(.lg)
//   - .shadow(color:.black.opacity(0.4), radius:3) → .compassShadow(.sm)
//   - .shadow(color:resultColor.opacity(0.5), radius:8) → .compassShadow(.lg)
//
// TODO: [Compass] Replace animations with Animation.Compass.* tokens:
//   - .spring(response:0.3, dampingFraction:0.6) → Animation.Compass.standard
//   - .spring() → Animation.Compass.standard
//
// TODO: [Compass] Add haptic feedback (.sensoryFeedback):
//   - On piece placement → .sensoryFeedback(.impact)
//   - On piece movement → .sensoryFeedback(.selection)
//   - On mill formed → .sensoryFeedback(.success)
//   - On piece removal → .sensoryFeedback(.impact(.heavy))
//   - On win → .sensoryFeedback(.success)
//   - On loss → .sensoryFeedback(.error)
//
// TODO: [Compass/Theme] Replace felt/stone board theme with Mediterranean palette:
//   - Board beige Color(red:0.7,green:0.6,blue:0.5) → warm Aegean sand:
//     Use Color.Compass.gold with sandy warmth, or a light terracotta
//   - Line stroke Color(red:0.3,green:0.25,blue:0.2) → deep navy/Aegean:
//     Use a dark variant of Color.Compass.interactivePrimary
//   - Empty position Color(red:0.5,green:0.4,blue:0.3) → sun-bleached stone dots
//   - Player white pieces → marble white with Aegean blue accent
//   - AI dark pieces → deep Mediterranean navy / volcanic stone
//   - Consider the board as a sun-worn plaza grid carved in Santorini stone
//

import SwiftUI

struct NineMensMorrisView: View {
    @State private var gameLogic = NineMensMorrisGameLogic()

    var body: some View {
        ZStack {
            // TODO: [Compass] Replace with Color.Compass.surfacePrimary gradient
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.10, green: 0.12, blue: 0.16),
                    Color(red: 0.15, green: 0.17, blue: 0.22)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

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
            // TODO: [Compass] spacing: 2 → .Compass.xxs
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) { // TODO: [Compass] → .Compass.xs
                    Circle()
                        .fill(MorrisPlayer.player.color)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color.gray, lineWidth: 1)) // TODO: [Compass] → Color.Compass.borderDefault
                    Text("YOU")
                        .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow
                        .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textSecondary
                }
                Text("\(gameLogic.playerWins)")
                    .font(Font.system(size: 24).weight(.black)) // TODO: [Compass] → Font.Compass.cardTitle
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            // TODO: [Compass] spacing: 2 → .Compass.xxs
            VStack(spacing: 2) {
                Text("Morris")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] → Font.Compass.sectionTitle
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color(red: 0.6, green: 0.5, blue: 0.3, opacity: 0.5), radius: 10) // TODO: [Compass] → .compassShadow(.lg) with gold tint

                Text("Nine Men's")
                    .font(.system(size: 12, weight: .medium)) // TODO: [Compass] → Font.Compass.eyebrow
                    .foregroundColor(.white.opacity(0.6)) // TODO: [Compass] → Color.Compass.textSecondary
            }

            Spacer()

            // AI wins
            // TODO: [Compass] spacing: 2 → .Compass.xxs
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 4) { // TODO: [Compass] → .Compass.xs
                    Text("AI")
                        .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow
                        .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textSecondary
                    Circle()
                        .fill(MorrisPlayer.ai.color)
                        .frame(width: 12, height: 12)
                        .overlay(Circle().stroke(Color.gray, lineWidth: 1)) // TODO: [Compass] → Color.Compass.borderDefault
                }
                Text("\(gameLogic.aiWins)")
                    .font(Font.system(size: 24).weight(.black)) // TODO: [Compass] → Font.Compass.cardTitle
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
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
                            .font(.system(size: 16, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                            .foregroundColor(Color(red: 0.9, green: 0.3, blue: 0.3)) // TODO: [Compass] → Color.Compass.coral
                    } else {
                        Text(gameLogic.currentPlayer == .player ? "Your turn" : "AI thinking...")
                            .font(.system(size: 16, weight: .semibold)) // TODO: [Compass] → Font.Compass.body
                            .foregroundColor(.white.opacity(0.8)) // TODO: [Compass] → Color.Compass.textPrimary
                    }

                    Text(phaseText)
                        .font(.system(size: 12, weight: .medium)) // TODO: [Compass] → Font.Compass.eyebrow
                        .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textSecondary
                }
            } else {
                Text(resultText)
                    .font(.system(size: 20, weight: .bold)) // TODO: [Compass] → Font.Compass.cardTitle
                    .foregroundColor(resultColor)
                    .shadow(color: resultColor.opacity(0.5), radius: 8) // TODO: [Compass] → .compassShadow(.lg)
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

    // TODO: [Compass] Replace hardcoded result colors with Compass tokens
    private var resultColor: Color {
        if case .won(let player) = gameLogic.gameResult {
            return player == .player
                ? Color(red: 0.2, green: 0.8, blue: 0.4) // TODO: [Compass] → Color.Compass.olive
                : Color(red: 0.9, green: 0.3, blue: 0.3) // TODO: [Compass] → Color.Compass.coral
        }
        return .white // TODO: [Compass] → Color.Compass.textPrimary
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
                // TODO: [Compass/Theme] Replace beige felt with warm Aegean sand/Santorini stone:
                //   Use Color.Compass.gold (light sandy) or a warm sand variant
                RoundedRectangle(cornerRadius: 12) // TODO: [Compass] → .CompassRadius.md
                    .fill(Color(red: 0.7, green: 0.6, blue: 0.5)) // TODO: [Compass] → warm sand from Compass palette
                    .shadow(color: Color.black.opacity(0.4), radius: 10, x: 0, y: 5) // TODO: [Compass] → .compassShadow(.lg)

                // Draw the three squares
                Group {
                    // TODO: [Compass/Theme] Replace brown line strokes with deep Aegean navy:
                    //   Color(red:0.3,green:0.25,blue:0.2) → dark variant of Color.Compass.interactivePrimary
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

    // TODO: [Compass] Add .sensoryFeedback(.impact) on placement, .sensoryFeedback(.selection) on move
    // TODO: [Compass] Add .sensoryFeedback(.success) on mill formed, .sensoryFeedback(.impact(.heavy)) on removal
    private func positionView(at index: Int, position: CGPoint) -> some View {
        let piece = gameLogic.board[index]
        let isSelected = gameLogic.selectedPosition == index
        let isInMill = gameLogic.lastMill?.contains(index) ?? false
        let isValid = gameLogic.currentPlayer == .player && gameLogic.isValidMove(position: index)

        return Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { // TODO: [Compass] → Animation.Compass.standard
                gameLogic.handleTap(at: index)
            }
        }) {
            ZStack {
                // Position indicator
                if piece == nil {
                    Circle()
                        .fill(Color(red: 0.5, green: 0.4, blue: 0.3)) // TODO: [Compass/Theme] → sun-bleached stone dot
                        .frame(width: 16, height: 16)

                    if isValid && !gameLogic.mustRemovePiece {
                        Circle()
                            .stroke(Color.green.opacity(0.6), lineWidth: 2) // TODO: [Compass] → Color.Compass.olive
                            .frame(width: 24, height: 24)
                    }
                }

                // Piece
                // TODO: [Compass/Theme] Player pieces: marble white with Aegean blue accent
                // TODO: [Compass/Theme] AI pieces: deep Mediterranean navy / volcanic stone
                if let player = piece {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: player == .player
                                    ? [Color.white, Color(white: 0.85)] // TODO: [Compass] → marble white tones
                                    : [Color(white: 0.3), Color(white: 0.1)], // TODO: [Compass] → deep navy tones
                                center: .topLeading,
                                startRadius: 0,
                                endRadius: 20
                            )
                        )
                        .frame(width: 36, height: 36)
                        .shadow(color: Color.black.opacity(0.4), radius: 3, x: 1, y: 2) // TODO: [Compass] → .compassShadow(.sm)
                        .overlay(
                            Circle()
                                .stroke(
                                    isSelected ? Color.yellow : // TODO: [Compass] → Color.Compass.gold
                                    isInMill ? Color.green : // TODO: [Compass] → Color.Compass.olive
                                    (isValid && gameLogic.mustRemovePiece) ? Color.red : // TODO: [Compass] → Color.Compass.coral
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
        HStack(spacing: 40) { // TODO: [Compass] → 2 * .Compass.lg
            VStack(spacing: 4) { // TODO: [Compass] → .Compass.xs
                Text("Your pieces")
                    .font(.system(size: 12, weight: .medium)) // TODO: [Compass] → Font.Compass.eyebrow
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textSecondary
                HStack(spacing: 4) { // TODO: [Compass] → .Compass.xs
                    ForEach(0..<gameLogic.playerPieceCount, id: \.self) { _ in
                        Circle()
                            .fill(MorrisPlayer.player.color)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(Color.gray.opacity(0.5), lineWidth: 0.5)) // TODO: [Compass] → Color.Compass.borderDefault
                    }
                }
            }

            VStack(spacing: 4) { // TODO: [Compass] → .Compass.xs
                Text("AI pieces")
                    .font(.system(size: 12, weight: .medium)) // TODO: [Compass] → Font.Compass.eyebrow
                    .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textSecondary
                HStack(spacing: 4) { // TODO: [Compass] → .Compass.xs
                    ForEach(0..<gameLogic.aiPieceCount, id: \.self) { _ in
                        Circle()
                            .fill(MorrisPlayer.ai.color)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(Color.gray.opacity(0.5), lineWidth: 0.5)) // TODO: [Compass] → Color.Compass.borderDefault
                    }
                }
            }
        }
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        HStack(spacing: 16) { // TODO: [Compass] → .Compass.base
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
                        .font(.system(size: 14, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                    Text(gameLogic.difficulty.rawValue)
                        .font(.system(size: 14, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                }
                .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                .padding(.horizontal, 16) // TODO: [Compass] → .Compass.base
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10) // TODO: [Compass] → .CompassRadius.sm
                        .fill(Color.white.opacity(0.1)) // TODO: [Compass] → Color.Compass.surfaceElevated
                )
            }

            // New Game button
            Button(action: {
                withAnimation(.spring()) { // TODO: [Compass] → Animation.Compass.standard
                    gameLogic.newGame()
                }
            }) {
                HStack(spacing: 8) { // TODO: [Compass] → .Compass.sm
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 16, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                    Text("New")
                        .font(.system(size: 16, weight: .bold)) // TODO: [Compass] → Font.Compass.body
                }
                .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                .padding(.horizontal, 20) // TODO: [Compass] → .Compass.lg
                .padding(.vertical, 12) // TODO: [Compass] → .Compass.md
            }
            .buttonStyle(.glass)
        }
    }
}

#Preview {
    NineMensMorrisView()
}
