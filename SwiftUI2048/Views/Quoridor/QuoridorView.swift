//
//  QuoridorView.swift
//  SwiftUI2048
//
//  Main view for Quoridor board game.
//

import SwiftUI

struct QuoridorView: View {
    @State private var gameLogic = QuoridorGameLogic()

    var body: some View {
        ZStack {
            // Background
            Color.Compass.surfacePrimary
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, CGFloat.Compass.sm)
                    .padding(.bottom, CGFloat.Compass.md)

                // Status indicator
                statusView
                    .padding(.bottom, CGFloat.Compass.md)

                // Game Board
                gameBoard
                    .padding(.horizontal, CGFloat.Compass.base)

                Spacer()

                // Action buttons
                actionButtons
                    .padding(.bottom, CGFloat.Compass.md)

                // Bottom controls
                bottomView
                    .padding(.bottom, CGFloat.Compass.xl + CGFloat.Compass.sm)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Player info
            VStack(alignment: .leading, spacing: CGFloat.Compass.xxs) {
                HStack(spacing: CGFloat.Compass.xs) {
                    Circle()
                        .fill(QuoridorPlayer.player.color)
                        .frame(width: 12, height: 12)
                    Text("YOU")
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textSecondary)
                }
                HStack(spacing: CGFloat.Compass.xs) {
                    Image(systemName: "rectangle.portrait")
                        .font(.system(size: 10))
                    Text("\(gameLogic.playerWallsRemaining)")
                        .font(.Compass.cardTitle)
                }
                .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            VStack(spacing: CGFloat.Compass.xxs) {
                Text("Quoridor")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .compassShadow(.lg)
            }

            Spacer()

            // AI info
            VStack(alignment: .trailing, spacing: CGFloat.Compass.xxs) {
                HStack(spacing: CGFloat.Compass.xs) {
                    Text("AI")
                        .font(.Compass.eyebrow)
                        .foregroundStyle(Color.Compass.textSecondary)
                    Circle()
                        .fill(QuoridorPlayer.ai.color)
                        .frame(width: 12, height: 12)
                }
                HStack(spacing: CGFloat.Compass.xs) {
                    Text("\(gameLogic.aiWallsRemaining)")
                        .font(.Compass.cardTitle)
                    Image(systemName: "rectangle.portrait")
                        .font(.system(size: 10))
                }
                .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, CGFloat.Compass.base)
    }

    // MARK: - Status View

    private var statusView: some View {
        Group {
            if gameLogic.gameResult == .playing {
                VStack(spacing: CGFloat.Compass.xs) {
                    HStack(spacing: CGFloat.Compass.sm) {
                        Circle()
                            .fill(gameLogic.currentPlayer.color)
                            .frame(width: 12, height: 12)
                        Text(gameLogic.currentPlayer == .player ? "Your turn" : "AI thinking...")
                            .font(.Compass.body)
                            .foregroundStyle(Color.Compass.textPrimary.opacity(0.8))
                    }

                    // Instruction text for wall placement
                    if gameLogic.currentPlayer == .player && gameLogic.selectedAction == .wall {
                        Text("Tap between cells to place a wall")
                            .font(.Compass.caption)
                            .foregroundStyle(Color.Compass.gold.opacity(0.8))
                    }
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
            let cellSize = size / CGFloat(QuoridorGameLogic.gridSize)
            let wallThickness: CGFloat = 6

            ZStack {
                // Board background
                RoundedRectangle(cornerRadius: .CompassRadius.sm)
                    .fill(Color.Compass.surfaceWarm)
                    .compassShadow(.lg)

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
                withAnimation(.Compass.snappy) {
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
                                .fill(Color.Compass.olive.opacity(0.3))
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
        return Color.Compass.surfaceElevated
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
                ? Color.Compass.gold.opacity(0.5)
                : Color.Compass.terracotta.opacity(0.9))
            .frame(
                width: wall.orientation == .horizontal ? length : thickness,
                height: wall.orientation == .vertical ? length : thickness
            )
            .position(x: x, y: y)
            .compassShadow(isPreview ? .sm : .sm)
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
            withAnimation(.Compass.snappy) {
                gameLogic.handleWallTap(row: row, col: col)
            }
        }) {
            Circle()
                .fill(Color.Compass.gold.opacity(0.3))
                .frame(width: cellSize * 0.5, height: cellSize * 0.5)
                .overlay(
                    Image(systemName: "plus")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color.Compass.textSecondary)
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
            .compassShadow(.md)
            .position(x: x, y: y)
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: CGFloat.Compass.base) {
            // Move button
            Button(action: {
                if gameLogic.selectedAction != .move {
                    gameLogic.toggleAction()
                }
            }) {
                HStack(spacing: CGFloat.Compass.xs + CGFloat.Compass.xxs) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.Compass.body)
                    Text("Move")
                        .font(.Compass.body)
                }
                .foregroundStyle(gameLogic.selectedAction == .move ? Color.Compass.textPrimary : Color.Compass.textSecondary)
                .padding(.horizontal, CGFloat.Compass.base)
                .padding(.vertical, CGFloat.Compass.sm + CGFloat.Compass.xxs)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .fill(gameLogic.selectedAction == .move
                            ? Color.Compass.interactivePrimary
                            : Color.Compass.borderDefault)
                )
            }

            // Wall button
            Button(action: {
                if gameLogic.selectedAction != .wall {
                    gameLogic.toggleAction()
                }
            }) {
                HStack(spacing: CGFloat.Compass.xs + CGFloat.Compass.xxs) {
                    Image(systemName: "rectangle.portrait")
                        .font(.Compass.body)
                    Text("Wall")
                        .font(.Compass.body)
                }
                .foregroundStyle(gameLogic.selectedAction == .wall ? Color.Compass.textPrimary : Color.Compass.textSecondary)
                .padding(.horizontal, CGFloat.Compass.base)
                .padding(.vertical, CGFloat.Compass.sm + CGFloat.Compass.xxs)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .fill(gameLogic.selectedAction == .wall
                            ? Color.Compass.terracotta.opacity(0.8)
                            : Color.Compass.borderDefault)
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
                        .font(.Compass.body)
                        .foregroundStyle(Color.Compass.textPrimary)
                        .padding(CGFloat.Compass.sm + CGFloat.Compass.xxs)
                        .background(
                            RoundedRectangle(cornerRadius: .CompassRadius.md)
                                .fill(Color.Compass.borderDefault)
                        )
                }
            }
        }
    }

    // MARK: - Bottom View

    private var bottomView: some View {
        HStack(spacing: CGFloat.Compass.base) {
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
                HStack(spacing: CGFloat.Compass.xs + CGFloat.Compass.xxs) {
                    Image(systemName: "brain")
                        .font(.Compass.body)
                    Text(gameLogic.difficulty.rawValue)
                        .font(.Compass.body)
                }
                .foregroundStyle(Color.Compass.textPrimary)
                .padding(.horizontal, CGFloat.Compass.base)
                .padding(.vertical, CGFloat.Compass.sm + CGFloat.Compass.xxs)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .fill(Color.Compass.borderDefault)
                )
            }

            // New Game button
            Button(action: {
                withAnimation(.Compass.standard) {
                    gameLogic.newGame()
                }
            }) {
                HStack(spacing: CGFloat.Compass.sm) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.Compass.body)
                    Text("New")
                        .font(.Compass.body)
                }
                .foregroundStyle(Color.Compass.textPrimary)
                .padding(.horizontal, CGFloat.Compass.lg)
                .padding(.vertical, CGFloat.Compass.md)
            }
            .buttonStyle(.glass)
        }
    }
}

#Preview {
    QuoridorView()
}
