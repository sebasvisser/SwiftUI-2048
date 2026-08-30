//
//  LabyrinthView.swift
//  SwiftUI2048
//
//  Main view for Labyrinth sliding maze game.
//

import SwiftUI

struct LabyrinthView: View {
    @State private var gameLogic = LabyrinthGameLogic()

    var body: some View {
        ZStack {
            // Background
            Color.Compass.surfacePrimary
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                headerView
                    .padding(.top, CGFloat.Compass.sm)
                    .padding(.bottom, CGFloat.Compass.sm)

                // Status
                statusView
                    .padding(.bottom, CGFloat.Compass.sm)

                // Main board - full width
                gameBoard
                    .padding(.horizontal, CGFloat.Compass.md)

                // Spare tile and treasure progress
                HStack(spacing: CGFloat.Compass.lg) {
                    spareTileView

                    treasureProgress
                }
                .padding(.vertical, CGFloat.Compass.sm)

                Spacer(minLength: 0)

                // Controls
                bottomControls
                    .padding(.bottom, CGFloat.Compass.xl + CGFloat.Compass.sm)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Player treasures
            VStack(alignment: .leading, spacing: CGFloat.Compass.xxs) {
                Text("YOU")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                HStack(spacing: CGFloat.Compass.xxs) {
                    ForEach(0..<4, id: \.self) { i in
                        Circle()
                            .fill(i < gameLogic.playerTreasures.count
                                ? Color.Compass.olive
                                : Color.Compass.borderDefault)
                            .frame(width: 8, height: 8)
                    }
                }
            }
            .frame(width: 60, alignment: .leading)

            Spacer()

            // Title
            VStack(spacing: CGFloat.Compass.xxs) {
                Text("Shiftmaze")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .compassShadow(.lg)
            }

            Spacer()

            // AI treasures
            VStack(alignment: .trailing, spacing: CGFloat.Compass.xxs) {
                Text("AI")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                HStack(spacing: CGFloat.Compass.xxs) {
                    ForEach(0..<4, id: \.self) { i in
                        Circle()
                            .fill(i < gameLogic.aiTreasures.count
                                ? Color.Compass.coral
                                : Color.Compass.borderDefault)
                            .frame(width: 8, height: 8)
                    }
                }
            }
            .frame(width: 60, alignment: .trailing)
        }
        .padding(.horizontal, CGFloat.Compass.base)
    }

    // MARK: - Status View

    private var statusView: some View {
        Group {
            if case .won(let isPlayer) = gameLogic.gameResult {
                Text(isPlayer ? "You Won!" : "AI Won!")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(isPlayer ? Color.Compass.olive : Color.Compass.coral)
                    .compassShadow(.md)
            } else if gameLogic.isPlayerTurn {
                if gameLogic.hasShiftedThisTurn {
                    Text("Tap to move")
                        .font(.Compass.caption)
                        .foregroundStyle(Color.Compass.textPrimary.opacity(0.8))
                } else {
                    Text("Slide a row or column")
                        .font(.Compass.caption)
                        .foregroundStyle(Color.Compass.textPrimary.opacity(0.8))
                }
            } else {
                Text("AI thinking...")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textSecondary)
            }
        }
    }

    // MARK: - Spare Tile View

    private var spareTileView: some View {
        VStack(spacing: CGFloat.Compass.sm) {
            Text("SPARE")
                .font(.Compass.eyebrow)
                .foregroundStyle(Color.Compass.textSecondary)

            TileView(tile: gameLogic.spareTile, cellSize: 50, isReachable: false, isTarget: false)
                .onTapGesture {
                    withAnimation(.Compass.snappy) {
                        gameLogic.rotateSpareTile()
                    }
                }

            Button(action: {
                withAnimation(.Compass.snappy) {
                    gameLogic.rotateSpareTile()
                }
            }) {
                Image(systemName: "arrow.clockwise")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .padding(CGFloat.Compass.sm)
                    .background(
                        Circle()
                            .fill(Color.Compass.borderDefault)
                    )
            }
        }
        .padding(CGFloat.Compass.sm)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceElevated)
        )
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        GeometryReader { geometry in
            let boardSize = min(geometry.size.width, geometry.size.height)
            let cellSize = boardSize / CGFloat(LabyrinthGameLogic.gridSize + 1)  // Extra for arrows

            ZStack {
                // Board background
                RoundedRectangle(cornerRadius: .CompassRadius.sm)
                    .fill(Color.Compass.surfaceSecondary)
                    .compassShadow(.md)

                VStack(spacing: 0) {
                    // Top arrows
                    HStack(spacing: 0) {
                        Spacer()
                            .frame(width: cellSize / 2)
                        ForEach(0..<LabyrinthGameLogic.gridSize, id: \.self) { col in
                            if col % 2 == 1 {
                                shiftButton(row: nil, col: col, direction: .down, cellSize: cellSize)
                            } else {
                                Spacer()
                                    .frame(width: cellSize, height: cellSize / 2)
                            }
                        }
                        Spacer()
                            .frame(width: cellSize / 2)
                    }
                    .frame(height: cellSize / 2)

                    // Main grid with side arrows
                    HStack(spacing: 0) {
                        // Left arrows
                        VStack(spacing: 0) {
                            ForEach(0..<LabyrinthGameLogic.gridSize, id: \.self) { row in
                                if row % 2 == 1 {
                                    shiftButton(row: row, col: nil, direction: .right, cellSize: cellSize)
                                } else {
                                    Spacer()
                                        .frame(width: cellSize / 2, height: cellSize)
                                }
                            }
                        }
                        .frame(width: cellSize / 2)

                        // Grid
                        VStack(spacing: 0) {
                            ForEach(0..<LabyrinthGameLogic.gridSize, id: \.self) { row in
                                HStack(spacing: 0) {
                                    ForEach(0..<LabyrinthGameLogic.gridSize, id: \.self) { col in
                                        let pos = LabyrinthPosition(row: row, col: col)
                                        let isReachable = gameLogic.reachablePositions.contains(pos)
                                        let isTarget = isTargetTile(row: row, col: col)

                                        TileView(
                                            tile: gameLogic.board[row][col],
                                            cellSize: cellSize,
                                            isReachable: isReachable,
                                            isTarget: isTarget
                                        )
                                        .onTapGesture {
                                            withAnimation(.Compass.snappy) {
                                                gameLogic.movePlayer(to: pos)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Right arrows
                        VStack(spacing: 0) {
                            ForEach(0..<LabyrinthGameLogic.gridSize, id: \.self) { row in
                                if row % 2 == 1 {
                                    shiftButton(row: row, col: nil, direction: .left, cellSize: cellSize)
                                } else {
                                    Spacer()
                                        .frame(width: cellSize / 2, height: cellSize)
                                }
                            }
                        }
                        .frame(width: cellSize / 2)
                    }

                    // Bottom arrows
                    HStack(spacing: 0) {
                        Spacer()
                            .frame(width: cellSize / 2)
                        ForEach(0..<LabyrinthGameLogic.gridSize, id: \.self) { col in
                            if col % 2 == 1 {
                                shiftButton(row: nil, col: col, direction: .up, cellSize: cellSize)
                            } else {
                                Spacer()
                                    .frame(width: cellSize, height: cellSize / 2)
                            }
                        }
                        Spacer()
                            .frame(width: cellSize / 2)
                    }
                    .frame(height: cellSize / 2)
                }
            }
            .frame(width: boardSize, height: boardSize)
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func isTargetTile(row: Int, col: Int) -> Bool {
        if let target = gameLogic.playerTarget {
            return gameLogic.board[row][col].treasure == target
        }
        return false
    }

    private func shiftButton(row: Int?, col: Int?, direction: LabyrinthDirection, cellSize: CGFloat) -> some View {
        let canShift = gameLogic.isPlayerTurn && !gameLogic.hasShiftedThisTurn && gameLogic.gameResult == .playing

        return Button(action: {
            withAnimation(.Compass.snappy) {
                if let row = row {
                    gameLogic.shiftRow(row, direction: direction)
                } else if let col = col {
                    gameLogic.shiftColumn(col, direction: direction)
                }
            }
        }) {
            Image(systemName: arrowIcon(for: direction))
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(canShift ? Color.Compass.textPrimary : Color.Compass.textTertiary)
                .frame(width: direction == .up || direction == .down ? cellSize : cellSize / 2,
                       height: direction == .up || direction == .down ? cellSize / 2 : cellSize)
        }
        .disabled(!canShift)
    }

    private func arrowIcon(for direction: LabyrinthDirection) -> String {
        switch direction {
        case .up: return "chevron.up"
        case .down: return "chevron.down"
        case .left: return "chevron.left"
        case .right: return "chevron.right"
        }
    }

    // MARK: - Treasure Progress

    private var treasureProgress: some View {
        HStack(spacing: CGFloat.Compass.lg) {
            // Player target
            if let target = gameLogic.playerTarget {
                HStack(spacing: CGFloat.Compass.sm) {
                    Text("Find:")
                        .font(.Compass.caption)
                        .foregroundStyle(Color.Compass.textSecondary)
                    Image(systemName: target.icon)
                        .font(.system(size: 16))
                        .foregroundStyle(target.color)
                }
                .padding(.horizontal, CGFloat.Compass.md)
                .padding(.vertical, CGFloat.Compass.xs + CGFloat.Compass.xxs)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.sm)
                        .fill(Color.Compass.surfaceElevated)
                )
            }
        }
    }

    // MARK: - Bottom Controls

    private var bottomControls: some View {
        Button(action: {
            withAnimation(.Compass.standard) {
                gameLogic.newGame()
            }
        }) {
            HStack(spacing: CGFloat.Compass.sm) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.Compass.body)
                Text("New Game")
                    .font(.Compass.body)
            }
            .foregroundStyle(Color.Compass.textPrimary)
            .padding(.horizontal, CGFloat.Compass.lg)
            .padding(.vertical, CGFloat.Compass.md)
        }
        .buttonStyle(.glass)
    }
}

// MARK: - Tile View

struct TileView: View {
    let tile: LabyrinthTile
    let cellSize: CGFloat
    let isReachable: Bool
    let isTarget: Bool

    var body: some View {
        ZStack {
            // Tile background
            Rectangle()
                .fill(Color.Compass.surfaceSecondary)

            // Paths
            ForEach(Array(tile.paths), id: \.self) { direction in
                pathView(for: direction)
            }

            // Center connection
            if !tile.paths.isEmpty {
                Circle()
                    .fill(Color.Compass.terracotta)
                    .frame(width: cellSize * 0.4, height: cellSize * 0.4)
            }

            // Treasure
            if let treasure = tile.treasure {
                Image(systemName: treasure.icon)
                    .font(.system(size: cellSize * 0.25))
                    .foregroundStyle(treasure.color)
                    .compassShadow(.sm)
            }

            // Player
            if tile.hasPlayer {
                Circle()
                    .fill(Color.Compass.interactivePrimary)
                    .frame(width: cellSize * 0.35, height: cellSize * 0.35)
                    .overlay(
                        Circle()
                            .stroke(Color.Compass.textOnAccent, lineWidth: 2)
                    )
                    .compassShadow(.sm)
            }

            // AI
            if tile.hasAI {
                Circle()
                    .fill(Color.Compass.coral)
                    .frame(width: cellSize * 0.35, height: cellSize * 0.35)
                    .overlay(
                        Circle()
                            .stroke(Color.Compass.textOnAccent, lineWidth: 2)
                    )
                    .compassShadow(.sm)
            }

            // Reachable indicator
            if isReachable && !tile.hasPlayer {
                Circle()
                    .fill(Color.Compass.olive.opacity(0.3))
                    .frame(width: cellSize * 0.2, height: cellSize * 0.2)
            }

            // Target highlight
            if isTarget {
                RoundedRectangle(cornerRadius: .CompassRadius.xs)
                    .stroke(Color.Compass.gold, lineWidth: 2)
                    .padding(2)
            }
        }
        .frame(width: cellSize, height: cellSize)
        .clipped()
    }

    private func pathView(for direction: LabyrinthDirection) -> some View {
        let pathWidth = cellSize * 0.4
        let pathLength = cellSize * 0.5

        return Rectangle()
            .fill(Color.Compass.terracotta)
            .frame(
                width: direction == .left || direction == .right ? pathLength : pathWidth,
                height: direction == .up || direction == .down ? pathLength : pathWidth
            )
            .offset(
                x: direction == .left ? -cellSize * 0.25 : (direction == .right ? cellSize * 0.25 : 0),
                y: direction == .up ? -cellSize * 0.25 : (direction == .down ? cellSize * 0.25 : 0)
            )
    }
}

#Preview {
    LabyrinthView()
}
