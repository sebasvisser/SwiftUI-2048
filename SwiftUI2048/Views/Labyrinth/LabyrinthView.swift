//
//  LabyrinthView.swift
//  SwiftUI2048
//
//  Main view for Labyrinth sliding maze game.
//

import SwiftUI

struct LabyrinthView: View {
    @StateObject private var gameLogic = LabyrinthGameLogic()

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
                    .padding(.bottom, 8)

                // Status
                statusView
                    .padding(.bottom, 8)

                // Game area
                HStack(spacing: 12) {
                    // Spare tile
                    spareTileView

                    // Main board
                    gameBoard
                }
                .padding(.horizontal, 12)

                Spacer()

                // Treasure progress
                treasureProgress
                    .padding(.vertical, 8)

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
                    .font(Font.system(size: 24).weight(.black))
                    .foregroundColor(.white)
                    .shadow(color: Color(red: 0.5, green: 0.3, blue: 0.7, opacity: 0.5), radius: 10)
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
                    .foregroundColor(isPlayer ? .green : .red)
                    .shadow(color: (isPlayer ? Color.green : Color.red).opacity(0.5), radius: 8)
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
            Rectangle()
                .fill(Color(red: 0.3, green: 0.25, blue: 0.35))

            // Paths
            ForEach(Array(tile.paths), id: \.self) { direction in
                pathView(for: direction)
            }

            // Center connection
            if !tile.paths.isEmpty {
                Circle()
                    .fill(Color(red: 0.6, green: 0.5, blue: 0.4))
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
                    .fill(Color.blue)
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
                    .fill(Color.red)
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
                    .fill(Color.green.opacity(0.3))
                    .frame(width: cellSize * 0.2, height: cellSize * 0.2)
            }

            // Target highlight
            if isTarget {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.yellow, lineWidth: 2)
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
            .fill(Color(red: 0.6, green: 0.5, blue: 0.4))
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

#if DEBUG
struct LabyrinthView_Previews: PreviewProvider {
    static var previews: some View {
        LabyrinthView()
    }
}
#endif
