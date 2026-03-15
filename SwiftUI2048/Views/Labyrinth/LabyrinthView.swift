//
//  LabyrinthView.swift
//  SwiftUI2048
//
//  Main view for Labyrinth sliding maze game.
//

// TODO: [Compass] Migrate to Compass Design System (Mediterranean-inspired)
// ─── Colors ───
// - Background gradient (0.10/0.12/0.16 → 0.15/0.17/0.22) → Color.Compass.surfacePrimary
// - Board fill Color(red: 0.2, green: 0.15, blue: 0.25) → Color.Compass.surfacePrimary (deep navy variant)
// - Tile background Color(red: 0.3, green: 0.25, blue: 0.35) → Color.Compass.surfaceElevated
// - Path color Color(red: 0.6, green: 0.5, blue: 0.4) → Color.Compass.terracotta (sun-baked stone paths)
// - Player Color.blue → Color.Compass.interactivePrimary (Mediterranean blue)
// - AI Color.red → Color.Compass.coral (warm coral)
// - Reachable Color.green.opacity(0.3) → Color.Compass.olive.opacity(0.3)
// - Target highlight Color.yellow → Color.Compass.gold (golden target)
// - Player treasure Color.green → Color.Compass.olive
// - AI treasure Color.red → Color.Compass.coral
// - Title shadow Color(red: 0.5, green: 0.3, blue: 0.7) → Color.Compass.interactivePrimary
// - .white.opacity(0.5) labels → Color.Compass.textSecondary
// - .white text → Color.Compass.textPrimary
// - .white.opacity(0.2) empty treasure dots → Color.Compass.borderDefault
// - Spare tile panel Color.white.opacity(0.05) → Color.Compass.surfaceElevated
// - Rotate button Color.white.opacity(0.1) → Color.Compass.borderDefault
// - Target find panel Color.white.opacity(0.05) → Color.Compass.surfaceElevated
// - Win green .green → Color.Compass.olive
// - Win red .red → Color.Compass.coral
// ─── Typography ───
// - .system(size: 24).weight(.black) title → Font.Compass.sectionTitle (28pt, slightly bigger)
// - .system(size: 10, weight: .bold) labels → Font.Compass.eyebrow
// - .system(size: 20, weight: .bold) result → Font.Compass.cardTitle
// - .system(size: 14, weight: .semibold) status → Font.Compass.caption or .body
// - .system(size: 16, weight: .bold) buttons → Font.Compass.body
// - .system(size: 12, weight: .medium) "Find:" label → Font.Compass.caption
// ─── Spacing ───
// - padding(.top, 8) → .padding(.top, CGFloat.Compass.sm)
// - padding(.bottom, 8) → .padding(.bottom, CGFloat.Compass.sm)
// - padding(.horizontal, 12) → .padding(.horizontal, CGFloat.Compass.md)
// - padding(.horizontal, 16) → .padding(.horizontal, CGFloat.Compass.base)
// - padding(.bottom, 32) → .padding(.bottom, CGFloat.Compass.xl + CGFloat.Compass.sm)
// - padding(.vertical, 8) → .padding(.vertical, CGFloat.Compass.sm)
// - padding(8) → CGFloat.Compass.sm
// - HStack spacing: 20 → CGFloat.Compass.lg
// - HStack spacing: 8 → CGFloat.Compass.sm
// - HStack spacing: 2 → CGFloat.Compass.xxs
// ─── Radii ───
// - cornerRadius: 8 → CGFloat.CompassRadius.sm
// - cornerRadius: 12 → CGFloat.CompassRadius.md
// ─── Shadows ───
// - .shadow(color: .black.opacity(0.4), radius: 8) → .compassShadow(.md)
// - .shadow(color: treasure.color.opacity(0.5), radius: 3) → .compassShadow(.sm)
// - .shadow(color: Color.blue.opacity(0.5), radius: 3) → .compassShadow(.sm) with interactivePrimary
// ─── Animations ───
// - .spring(response: 0.2) → Animation.Compass.snappy
// - .spring(response: 0.3) → Animation.Compass.snappy
// - .spring() → Animation.Compass.standard
// ─── Haptics ───
// - Add .sensoryFeedback(.impact(.light), trigger:) on tile shift
// - Add .sensoryFeedback(.impact(.medium), trigger:) on player move
// - Add .sensoryFeedback(.success, trigger:) on treasure collected
// - Add .sensoryFeedback(.success, trigger:) on game won
// - Add .sensoryFeedback(.selection, trigger:) on spare tile rotate

import SwiftUI

struct LabyrinthView: View {
    @State private var gameLogic = LabyrinthGameLogic()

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
                    .padding(.bottom, 8)

                // Status
                statusView
                    .padding(.bottom, 8)

                // Main board - full width
                gameBoard
                    .padding(.horizontal, 12)

                // Spare tile and treasure progress
                HStack(spacing: 20) {
                    spareTileView

                    treasureProgress
                }
                .padding(.vertical, 8)

                Spacer(minLength: 0)

                // Controls
                bottomControls
                    .padding(.bottom, 32)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Player treasures
            VStack(alignment: .leading, spacing: 2) {
                Text("YOU")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                HStack(spacing: 2) {
                    ForEach(0..<4, id: \.self) { i in
                        Circle()
                            .fill(i < gameLogic.playerTreasures.count
                                ? Color.green
                                : Color.white.opacity(0.2))
                            .frame(width: 8, height: 8)
                    }
                }
            }
            .frame(width: 60, alignment: .leading)

            Spacer()

            // Title
            VStack(spacing: 2) {
                Text("Labyrinth")
                    .font(Font.system(size: 24).weight(.black)) // TODO: [Compass] → Font.Compass.sectionTitle
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color(red: 0.5, green: 0.3, blue: 0.7, opacity: 0.5), radius: 10) // TODO: [Compass] → Color.Compass.interactivePrimary shadow, .compassShadow(.lg)
            }

            Spacer()

            // AI treasures
            VStack(alignment: .trailing, spacing: 2) {
                Text("AI")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                HStack(spacing: 2) {
                    ForEach(0..<4, id: \.self) { i in
                        Circle()
                            .fill(i < gameLogic.aiTreasures.count
                                ? Color.red
                                : Color.white.opacity(0.2))
                            .frame(width: 8, height: 8)
                    }
                }
            }
            .frame(width: 60, alignment: .trailing)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Status View

    private var statusView: some View {
        Group {
            if case .won(let isPlayer) = gameLogic.gameResult {
                Text(isPlayer ? "You Won!" : "AI Won!")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(isPlayer ? .green : .red) // TODO: [Compass] → Color.Compass.olive / Color.Compass.coral
                    .shadow(color: (isPlayer ? Color.green : Color.red).opacity(0.5), radius: 8) // TODO: [Compass] → .compassShadow(.md)
            } else if gameLogic.isPlayerTurn {
                if gameLogic.hasShiftedThisTurn {
                    Text("Tap to move")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))
                } else {
                    Text("Slide a row or column")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))
                }
            } else {
                Text("AI thinking...")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white.opacity(0.6))
            }
        }
    }

    // MARK: - Spare Tile View

    private var spareTileView: some View {
        VStack(spacing: 8) {
            Text("SPARE")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white.opacity(0.5))

            TileView(tile: gameLogic.spareTile, cellSize: 50, isReachable: false, isTarget: false)
                .onTapGesture {
                    withAnimation(.spring(response: 0.2)) {
                        gameLogic.rotateSpareTile()
                    }
                }

            Button(action: {
                withAnimation(.spring(response: 0.2)) {
                    gameLogic.rotateSpareTile()
                }
            }) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .padding(8)
                    .background(
                        Circle()
                            .fill(Color.white.opacity(0.1))
                    )
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.05))
        )
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        GeometryReader { geometry in
            let boardSize = min(geometry.size.width, geometry.size.height)
            let cellSize = boardSize / CGFloat(LabyrinthGameLogic.gridSize + 1)  // Extra for arrows

            ZStack {
                // Board background
                // TODO: [Compass] → CGFloat.CompassRadius.sm, Color.Compass.surfacePrimary, .compassShadow(.md)
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(red: 0.2, green: 0.15, blue: 0.25))
                    .shadow(color: Color.black.opacity(0.4), radius: 8)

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
                                            withAnimation(.spring(response: 0.3)) {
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
            withAnimation(.spring(response: 0.3)) {
                if let row = row {
                    gameLogic.shiftRow(row, direction: direction)
                } else if let col = col {
                    gameLogic.shiftColumn(col, direction: direction)
                }
            }
        }) {
            Image(systemName: arrowIcon(for: direction))
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(canShift ? .white : .white.opacity(0.2))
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
        HStack(spacing: 20) {
            // Player target
            if let target = gameLogic.playerTarget {
                HStack(spacing: 8) {
                    Text("Find:")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.5))
                    Image(systemName: target.icon)
                        .font(.system(size: 16))
                        .foregroundColor(target.color)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.white.opacity(0.05))
                )
            }
        }
    }

    // MARK: - Bottom Controls

    private var bottomControls: some View {
        Button(action: {
            withAnimation(.spring()) {
                gameLogic.newGame()
            }
        }) {
            HStack(spacing: 8) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 16, weight: .bold))
                Text("New Game")
                    .font(.system(size: 16, weight: .bold))
            }
            .foregroundColor(.white)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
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
            // TODO: [Compass] → Color.Compass.surfaceElevated
            Rectangle()
                .fill(Color(red: 0.3, green: 0.25, blue: 0.35))

            // Paths
            ForEach(Array(tile.paths), id: \.self) { direction in
                pathView(for: direction)
            }

            // Center connection
            if !tile.paths.isEmpty {
                Circle()
                    .fill(Color(red: 0.6, green: 0.5, blue: 0.4)) // TODO: [Compass] → Color.Compass.terracotta
                    .frame(width: cellSize * 0.4, height: cellSize * 0.4)
            }

            // Treasure
            if let treasure = tile.treasure {
                Image(systemName: treasure.icon)
                    .font(.system(size: cellSize * 0.25))
                    .foregroundColor(treasure.color)
                    .shadow(color: treasure.color.opacity(0.5), radius: 3)
            }

            // Player
            if tile.hasPlayer {
                Circle()
                    .fill(Color.blue) // TODO: [Compass] → Color.Compass.interactivePrimary
                    .frame(width: cellSize * 0.35, height: cellSize * 0.35)
                    .overlay(
                        Circle()
                            .stroke(Color.white, lineWidth: 2)
                    )
                    .shadow(color: Color.blue.opacity(0.5), radius: 3)
            }

            // AI
            if tile.hasAI {
                Circle()
                    .fill(Color.red) // TODO: [Compass] → Color.Compass.coral
                    .frame(width: cellSize * 0.35, height: cellSize * 0.35)
                    .overlay(
                        Circle()
                            .stroke(Color.white, lineWidth: 2)
                    )
                    .shadow(color: Color.red.opacity(0.5), radius: 3)
            }

            // Reachable indicator
            if isReachable && !tile.hasPlayer {
                Circle()
                    .fill(Color.green.opacity(0.3)) // TODO: [Compass] → Color.Compass.olive.opacity(0.3)
                    .frame(width: cellSize * 0.2, height: cellSize * 0.2)
            }

            // Target highlight
            if isTarget {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.yellow, lineWidth: 2) // TODO: [Compass] → Color.Compass.gold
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
            .fill(Color(red: 0.6, green: 0.5, blue: 0.4)) // TODO: [Compass] → Color.Compass.terracotta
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
