//
//  QuoridorView.swift
//  SwiftUI2048
//
//  Main view for Quoridor board game.
//

// TODO: [Compass] Migrate to Compass Design System (Mediterranean-inspired)
// ─── Colors ───
// - Background gradient → Color.Compass.surfacePrimary (replace hardcoded RGB 0.10/0.12/0.16 → 0.15/0.17/0.22)
// - Board background Color(red: 0.8, green: 0.7, blue: 0.6) → Color.Compass.terracotta (warm sandstone board)
// - Cell color Color(red: 0.75, green: 0.65, blue: 0.55) → Color.Compass.surfaceElevated (natural tile)
// - Wall color Color(red: 0.4, green: 0.25, blue: 0.15) → Color.Compass.terracotta.opacity(0.9) (dark terracotta walls)
// - Wall preview Color.yellow.opacity(0.5) → Color.Compass.gold.opacity(0.5) (Mediterranean gold)
// - Valid move green → Color.Compass.olive (olive grove green)
// - Win color Color(red: 0.2, green: 0.8, blue: 0.4) → Color.Compass.olive
// - Loss color Color(red: 0.9, green: 0.3, blue: 0.3) → Color.Compass.coral
// - Title shadow Color(red: 0.6, green: 0.4, blue: 0.2) → Color.Compass.terracotta
// - .white.opacity(0.5) labels → Color.Compass.textSecondary
// - .white text → Color.Compass.textPrimary
// - Color.white.opacity(0.1) surfaces → Color.Compass.borderDefault
// - Color.yellow instruction text → Color.Compass.gold
// - Color.green.opacity(0.3) valid moves → Color.Compass.olive.opacity(0.3)
// ─── Typography ───
// - .system(size: 28).weight(.black) title → Font.Compass.sectionTitle
// - .system(size: 20).weight(.black) score → Font.Compass.cardTitle (22pt)
// - .system(size: 10, weight: .bold) labels → Font.Compass.eyebrow
// - .system(size: 16, weight: .semibold) status → Font.Compass.body
// - .system(size: 14, weight: .bold) buttons → Font.Compass.body (17pt)
// - .system(size: 12, weight: .medium) instruction → Font.Compass.caption
// ─── Spacing ───
// - padding(.top, 8) → .padding(.top, CGFloat.Compass.sm)
// - padding(.bottom, 12) → .padding(.bottom, CGFloat.Compass.md)
// - padding(.horizontal, 16) → .padding(.horizontal, CGFloat.Compass.base)
// - padding(.bottom, 32) → .padding(.bottom, CGFloat.Compass.xl + CGFloat.Compass.sm)
// - HStack spacing: 16 → CGFloat.Compass.base
// - HStack spacing: 6 → CGFloat.Compass.xs + CGFloat.Compass.xxs
// - HStack spacing: 4 → CGFloat.Compass.xs
// - HStack spacing: 8 → CGFloat.Compass.sm
// ─── Radii ───
// - cornerRadius: 8 → CGFloat.CompassRadius.sm
// - cornerRadius: 10 → CGFloat.CompassRadius.md
// ─── Shadows ───
// - .shadow(color: .black.opacity(0.4), radius: 10) → .compassShadow(.lg)
// - .shadow(color: .black.opacity(0.3), radius: 2) → .compassShadow(.sm)
// - .shadow(color: .black.opacity(0.4), radius: 4) → .compassShadow(.md)
// ─── Animations ───
// - .spring(response: 0.3, dampingFraction: 0.6) → Animation.Compass.snappy
// - .spring() → Animation.Compass.standard
// ─── Haptics ───
// - Add .sensoryFeedback(.impact, trigger:) on pawn moves
// - Add .sensoryFeedback(.success, trigger:) on win
// - Add .sensoryFeedback(.error, trigger:) on invalid wall placement
// - Add .sensoryFeedback(.selection, trigger:) on action toggle (move/wall)

import SwiftUI

struct QuoridorView: View {
    @State private var gameLogic = QuoridorGameLogic()

    var body: some View {
        ZStack {
            // Background
            // TODO: [Compass] → Color.Compass.surfacePrimary gradient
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
                    .padding(.bottom, 12)

                // Game Board
                gameBoard
                    .padding(.horizontal, 16)

                Spacer()

                // Action buttons
                actionButtons
                    .padding(.bottom, 12)

                // Bottom controls
                bottomView
                    .padding(.bottom, 32)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Player info
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Circle()
                        .fill(QuoridorPlayer.player.color)
                        .frame(width: 12, height: 12)
                    Text("YOU")
                        .font(.system(size: 10, weight: .bold)) // TODO: [Compass] → Font.Compass.eyebrow
                        .foregroundColor(.white.opacity(0.5)) // TODO: [Compass] → Color.Compass.textSecondary
                }
                HStack(spacing: 4) {
                    Image(systemName: "rectangle.portrait")
                        .font(.system(size: 10))
                    Text("\(gameLogic.playerWallsRemaining)")
                        .font(Font.system(size: 20).weight(.black))
                }
                .foregroundColor(.white)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            VStack(spacing: 2) {
                Text("Quoridor")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] → Font.Compass.sectionTitle
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color(red: 0.6, green: 0.4, blue: 0.2, opacity: 0.5), radius: 10) // TODO: [Compass] → Color.Compass.terracotta shadow, .compassShadow(.lg)
            }

            Spacer()

            // AI info
            VStack(alignment: .trailing, spacing: 2) {
                HStack(spacing: 4) {
                    Text("AI")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.5))
                    Circle()
                        .fill(QuoridorPlayer.ai.color)
                        .frame(width: 12, height: 12)
                }
                HStack(spacing: 4) {
                    Text("\(gameLogic.aiWallsRemaining)")
                        .font(Font.system(size: 20).weight(.black))
                    Image(systemName: "rectangle.portrait")
                        .font(.system(size: 10))
                }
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
                    HStack(spacing: 8) {
                        Circle()
                            .fill(gameLogic.currentPlayer.color)
                            .frame(width: 12, height: 12)
                        Text(gameLogic.currentPlayer == .player ? "Your turn" : "AI thinking...")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white.opacity(0.8))
                    }

                    // Instruction text for wall placement
                    if gameLogic.currentPlayer == .player && gameLogic.selectedAction == .wall {
                        Text("Tap between cells to place a wall")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.yellow.opacity(0.8))
                    }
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
        if case .won(let player) = gameLogic.gameResult {
            return player == .player ? "You Won!" : "AI Won!"
        }
        return ""
    }

    private var resultColor: Color {
        if case .won(let player) = gameLogic.gameResult {
            return player == .player
                ? Color(red: 0.2, green: 0.8, blue: 0.4) // TODO: [Compass] → Color.Compass.olive
                : Color(red: 0.9, green: 0.3, blue: 0.3) // TODO: [Compass] → Color.Compass.coral
        }
        return .white
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let cellSize = size / CGFloat(QuoridorGameLogic.gridSize)
            let wallThickness: CGFloat = 6

            ZStack {
                // Board background
                // TODO: [Compass] → cornerRadius: CGFloat.CompassRadius.sm, fill: Color.Compass.terracotta, .compassShadow(.lg)
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(red: 0.8, green: 0.7, blue: 0.6))
                    .shadow(color: Color.black.opacity(0.4), radius: 10, x: 0, y: 5)

                // Grid cells
                VStack(spacing: 0) {
                    ForEach(0..<QuoridorGameLogic.gridSize, id: \.self) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<QuoridorGameLogic.gridSize, id: \.self) { col in
                                cellView(row: row, col: col, cellSize: cellSize)
                            }
                        }
                    }
                }

                // Wall placement zones (tap targets)
                if gameLogic.selectedAction == .wall && gameLogic.currentPlayer == .player && gameLogic.gameResult == .playing {
                    ForEach(0..<(QuoridorGameLogic.gridSize - 1), id: \.self) { row in
                        ForEach(0..<(QuoridorGameLogic.gridSize - 1), id: \.self) { col in
                            wallPlacementZone(row: row, col: col, cellSize: cellSize)
                        }
                    }
                }

                // Walls
                ForEach(Array(gameLogic.walls), id: \.self) { wall in
                    wallView(wall: wall, cellSize: cellSize, thickness: wallThickness, isPreview: false)
                }

                // Preview wall
                if let preview = gameLogic.previewWall,
                   gameLogic.selectedAction == .wall {
                    wallView(wall: preview, cellSize: cellSize, thickness: wallThickness, isPreview: true)
                }

                // Pawns
                pawnView(position: gameLogic.playerPosition, player: .player, cellSize: cellSize)
                pawnView(position: gameLogic.aiPosition, player: .ai, cellSize: cellSize)
            }
            .frame(width: size, height: size)
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func cellView(row: Int, col: Int, cellSize: CGFloat) -> some View {
        let position = Position(row: row, col: col)
        let isValidMove = gameLogic.selectedAction == .move && gameLogic.isValidPlayerMove(to: position)

        return Button(action: {
            if gameLogic.selectedAction == .move {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { // TODO: [Compass] → Animation.Compass.snappy
                    gameLogic.handleCellTap(row: row, col: col)
                }
            }
        }) {
            Rectangle()
                .fill(cellColor(row: row))
                .frame(width: cellSize, height: cellSize)
                .overlay(
                    Rectangle()
                        .stroke(Color.black.opacity(0.1), lineWidth: 0.5)
                )
                .overlay(
                    Group {
                        if isValidMove {
                            Circle()
                                .fill(Color.green.opacity(0.3))
                                .frame(width: cellSize * 0.4, height: cellSize * 0.4)
                        }
                    }
                )
        }
        .buttonStyle(.plain)
        .disabled(gameLogic.currentPlayer != .player || gameLogic.gameResult != .playing)
    }

    private func cellColor(row: Int) -> Color {
        if row == 0 {
            return QuoridorPlayer.ai.color.opacity(0.2)
        } else if row == QuoridorGameLogic.gridSize - 1 {
            return QuoridorPlayer.player.color.opacity(0.2)
        }
        return Color(red: 0.75, green: 0.65, blue: 0.55) // TODO: [Compass] → Color.Compass.surfaceElevated
    }

    private func wallView(wall: Wall, cellSize: CGFloat, thickness: CGFloat, isPreview: Bool) -> some View {
        let length = cellSize * 2 - thickness

        let x: CGFloat
        let y: CGFloat

        if wall.orientation == .horizontal {
            x = CGFloat(wall.col) * cellSize + cellSize
            y = CGFloat(wall.row + 1) * cellSize
        } else {
            x = CGFloat(wall.col + 1) * cellSize
            y = CGFloat(wall.row) * cellSize + cellSize
        }

        return RoundedRectangle(cornerRadius: thickness / 2)
            .fill(isPreview
                ? Color.yellow.opacity(0.5) // TODO: [Compass] → Color.Compass.gold.opacity(0.5)
                : Color(red: 0.4, green: 0.25, blue: 0.15)) // TODO: [Compass] → Color.Compass.terracotta.opacity(0.9)
            .frame(
                width: wall.orientation == .horizontal ? length : thickness,
                height: wall.orientation == .vertical ? length : thickness
            )
            .position(x: x, y: y)
            .shadow(color: Color.black.opacity(isPreview ? 0 : 0.3), radius: 2, x: 1, y: 1)
            .onTapGesture {
                if gameLogic.selectedAction == .wall {
                    gameLogic.handleWallTap(row: wall.row, col: wall.col)
                }
            }
    }

    private func wallPlacementZone(row: Int, col: Int, cellSize: CGFloat) -> some View {
        // Position at the intersection between cells
        let x = CGFloat(col + 1) * cellSize
        let y = CGFloat(row + 1) * cellSize

        return Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                gameLogic.handleWallTap(row: row, col: col)
            }
        }) {
            Circle()
                .fill(Color.yellow.opacity(0.3))
                .frame(width: cellSize * 0.5, height: cellSize * 0.5)
                .overlay(
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.6))
                )
        }
        .buttonStyle(.plain)
        .position(x: x, y: y)
    }

    private func pawnView(position: Position, player: QuoridorPlayer, cellSize: CGFloat) -> some View {
        let x = CGFloat(position.col) * cellSize + cellSize / 2
        let y = CGFloat(position.row) * cellSize + cellSize / 2

        return Circle()
            .fill(
                RadialGradient(
                    colors: [
                        player.color,
                        player.color.opacity(0.7)
                    ],
                    center: .topLeading,
                    startRadius: 0,
                    endRadius: cellSize * 0.4
                )
            )
            .frame(width: cellSize * 0.7, height: cellSize * 0.7)
            .shadow(color: Color.black.opacity(0.4), radius: 4, x: 2, y: 2)
            .position(x: x, y: y)
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: 16) {
            // Move button
            Button(action: {
                if gameLogic.selectedAction != .move {
                    gameLogic.toggleAction()
                }
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: 14, weight: .bold))
                    Text("Move")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundColor(gameLogic.selectedAction == .move ? .white : .white.opacity(0.5))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(gameLogic.selectedAction == .move
                            ? QuoridorPlayer.player.color.opacity(0.6) // TODO: [Compass] → Color.Compass.interactivePrimary
                            : Color.white.opacity(0.1)) // TODO: [Compass] → Color.Compass.borderDefault
                )
            }

            // Wall button
            Button(action: {
                if gameLogic.selectedAction != .wall {
                    gameLogic.toggleAction()
                }
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "rectangle.portrait")
                        .font(.system(size: 14, weight: .bold))
                    Text("Wall")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundColor(gameLogic.selectedAction == .wall ? .white : .white.opacity(0.5))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(gameLogic.selectedAction == .wall
                            ? Color(red: 0.4, green: 0.25, blue: 0.15).opacity(0.8) // TODO: [Compass] → Color.Compass.terracotta.opacity(0.8)
                            : Color.white.opacity(0.1)) // TODO: [Compass] → Color.Compass.borderDefault
                )
            }
            .disabled(gameLogic.playerWallsRemaining == 0)

            // Orientation toggle (only when wall selected)
            if gameLogic.selectedAction == .wall {
                Button(action: {
                    gameLogic.toggleWallOrientation()
                }) {
                    Image(systemName: gameLogic.wallOrientation == .horizontal
                        ? "arrow.left.and.right"
                        : "arrow.up.and.down")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.white.opacity(0.1))
                        )
                }
            }
        }
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        HStack(spacing: 16) {
            // Difficulty picker
            Menu {
                ForEach(QuoridorDifficulty.allCases, id: \.self) { diff in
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

#Preview {
    QuoridorView()
}
