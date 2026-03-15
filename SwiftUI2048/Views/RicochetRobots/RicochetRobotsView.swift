//
//  RicochetRobotsView.swift
//  SwiftUI2048
//
//  Main view for Ricochet Robots puzzle game.
//

import SwiftUI

struct RicochetRobotsView: View {
    @State private var gameLogic = RicochetRobotsGameLogic()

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

                // Status
                statusView
                    .padding(.bottom, CGFloat.Compass.md)

                // Game Board
                gameBoard
                    .padding(.horizontal, CGFloat.Compass.base)

                Spacer()

                // Direction controls with integrated robot selectors
                if !gameLogic.isSolved {
                    controlGrid
                        .padding(.bottom, CGFloat.Compass.md)
                }

                // Bottom controls
                bottomControls
                    .padding(.bottom, CGFloat.Compass.xl + CGFloat.Compass.sm)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Puzzle info
            VStack(alignment: .leading, spacing: CGFloat.Compass.xxs) {
                Text("PUZZLE")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("#\(gameLogic.puzzleNumber)")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            VStack(spacing: CGFloat.Compass.xxs) {
                Text("Ricochet")
                    .font(.Compass.sectionTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .compassShadow(.lg)
            }

            Spacer()

            // Moves
            VStack(alignment: .trailing, spacing: CGFloat.Compass.xxs) {
                Text("MOVES")
                    .font(.Compass.eyebrow)
                    .foregroundStyle(Color.Compass.textSecondary)
                Text("\(gameLogic.moveCount)")
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, CGFloat.Compass.base)
    }

    // MARK: - Status View

    private var statusView: some View {
        Group {
            if gameLogic.isSolved {
                VStack(spacing: CGFloat.Compass.xs) {
                    Text("Solved!")
                        .font(.Compass.sectionTitle)
                        .foregroundStyle(Color.Compass.olive)
                        .compassShadow(.md)

                    if gameLogic.moveCount <= gameLogic.optimalMoves {
                        Text("Optimal solution!")
                            .font(.Compass.captionStrong)
                            .foregroundStyle(Color.Compass.gold)
                    }
                }
            } else {
                HStack(spacing: CGFloat.Compass.md) {
                    // Robot indicator
                    Circle()
                        .fill(gameLogic.targetRobot.color)
                        .frame(width: 24, height: 24)
                        .overlay(
                            Circle()
                                .stroke(Color.Compass.textOnAccent, lineWidth: 2)
                        )
                        .shadow(color: gameLogic.targetRobot.color.opacity(0.5), radius: 4)

                    Image(systemName: "arrow.right")
                        .font(.Compass.captionStrong)
                        .foregroundStyle(Color.Compass.textSecondary)

                    // Target indicator
                    ZStack {
                        RoundedRectangle(cornerRadius: .CompassRadius.xs)
                            .fill(gameLogic.targetRobot.color.opacity(0.3))
                            .frame(width: 28, height: 28)
                        Image(systemName: "star.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(gameLogic.targetRobot.color)
                    }
                    .shadow(color: gameLogic.targetRobot.color.opacity(0.5), radius: 4)

                    Text("par: \(gameLogic.optimalMoves)")
                        .font(.Compass.caption)
                        .foregroundStyle(Color.Compass.textSecondary)
                }
            }
        }
    }

    // MARK: - Game Board

    private var gameBoard: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let cellSize = size / CGFloat(RicochetRobotsGameLogic.gridSize)

            ZStack {
                // Board background
                RoundedRectangle(cornerRadius: .CompassRadius.sm)
                    .fill(Color.Compass.surfaceElevated)
                    .compassShadow(.lg)

                // Grid cells
                VStack(spacing: 0) {
                    ForEach(0..<RicochetRobotsGameLogic.gridSize, id: \.self) { row in
                        HStack(spacing: 0) {
                            ForEach(0..<RicochetRobotsGameLogic.gridSize, id: \.self) { col in
                                cellView(row: row, col: col, cellSize: cellSize)
                            }
                        }
                    }
                }

                // Walls
                ForEach(Array(gameLogic.walls), id: \.self) { wall in
                    wallView(wall: wall, cellSize: cellSize)
                }

                // Target
                targetView(cellSize: cellSize)

                // Robots
                ForEach(RRRobot.allCases, id: \.rawValue) { robot in
                    if let pos = gameLogic.robotPositions[robot] {
                        robotView(robot: robot, position: pos, cellSize: cellSize)
                    }
                }
            }
            .frame(width: size, height: size)
            .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func cellView(row: Int, col: Int, cellSize: CGFloat) -> some View {
        let position = RRPosition(row: row, col: col)

        return Button(action: {
            if let robot = gameLogic.getRobotAt(position) {
                gameLogic.selectedRobot = robot
            }
        }) {
            Rectangle()
                .fill(Color.Compass.surfaceElevated)
                .frame(width: cellSize, height: cellSize)
                .overlay(
                    Rectangle()
                        .stroke(Color.Compass.borderSubtle, lineWidth: 0.5)
                )
        }
        .buttonStyle(.plain)
    }

    private func wallView(wall: RRWall, cellSize: CGFloat) -> some View {
        let thickness: CGFloat = 3

        let x: CGFloat
        let y: CGFloat
        let width: CGFloat
        let height: CGFloat

        switch wall.side {
        case .top:
            x = CGFloat(wall.col) * cellSize + cellSize / 2
            y = CGFloat(wall.row) * cellSize
            width = cellSize
            height = thickness
        case .bottom:
            x = CGFloat(wall.col) * cellSize + cellSize / 2
            y = CGFloat(wall.row + 1) * cellSize
            width = cellSize
            height = thickness
        case .left:
            x = CGFloat(wall.col) * cellSize
            y = CGFloat(wall.row) * cellSize + cellSize / 2
            width = thickness
            height = cellSize
        case .right:
            x = CGFloat(wall.col + 1) * cellSize
            y = CGFloat(wall.row) * cellSize + cellSize / 2
            width = thickness
            height = cellSize
        }

        return Rectangle()
            .fill(Color.Compass.gold)
            .frame(width: width, height: height)
            .position(x: x, y: y)
    }

    private func targetView(cellSize: CGFloat) -> some View {
        let x = CGFloat(gameLogic.targetPosition.col) * cellSize + cellSize / 2
        let y = CGFloat(gameLogic.targetPosition.row) * cellSize + cellSize / 2

        return ZStack {
            // Target background
            RoundedRectangle(cornerRadius: .CompassRadius.xs)
                .fill(gameLogic.targetRobot.color.opacity(0.3))
                .frame(width: cellSize - 4, height: cellSize - 4)

            // Target symbol
            Image(systemName: "star.fill")
                .font(.system(size: cellSize * 0.4))
                .foregroundStyle(gameLogic.targetRobot.color)
        }
        .position(x: x, y: y)
    }

    private func robotView(robot: RRRobot, position: RRPosition, cellSize: CGFloat) -> some View {
        let x = CGFloat(position.col) * cellSize + cellSize / 2
        let y = CGFloat(position.row) * cellSize + cellSize / 2
        let isSelected = gameLogic.selectedRobot == robot

        return ZStack {
            // Robot body
            Circle()
                .fill(
                    RadialGradient(
                        colors: [robot.color, robot.color.opacity(0.7)],
                        center: .topLeading,
                        startRadius: 0,
                        endRadius: cellSize * 0.4
                    )
                )
                .frame(width: cellSize * 0.7, height: cellSize * 0.7)
                .compassShadow(.sm)

            // Selection indicator
            if isSelected {
                Circle()
                    .stroke(Color.Compass.textOnAccent, lineWidth: 2)
                    .frame(width: cellSize * 0.75, height: cellSize * 0.75)
            }
        }
        .position(x: x, y: y)
        .onTapGesture {
            gameLogic.selectedRobot = robot
        }
    }

    // MARK: - Control Grid (Robot selectors + Direction controls)

    private var controlGrid: some View {
        let buttonSize: CGFloat = 50

        return VStack(spacing: CGFloat.Compass.sm) {
            // Row 1: Red, Up, Blue
            HStack(spacing: CGFloat.Compass.sm) {
                robotButton(.red, size: buttonSize)
                directionButton(.up, size: buttonSize)
                robotButton(.blue, size: buttonSize)
            }

            // Row 2: Left, Empty, Right
            HStack(spacing: CGFloat.Compass.sm) {
                directionButton(.left, size: buttonSize)
                Color.clear.frame(width: buttonSize, height: buttonSize)
                directionButton(.right, size: buttonSize)
            }

            // Row 3: Green, Down, Yellow
            HStack(spacing: CGFloat.Compass.sm) {
                robotButton(.green, size: buttonSize)
                directionButton(.down, size: buttonSize)
                robotButton(.yellow, size: buttonSize)
            }
        }
        .padding(CGFloat.Compass.md)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(Color.Compass.surfaceElevated)
        )
    }

    private func robotButton(_ robot: RRRobot, size: CGFloat) -> some View {
        let isSelected = gameLogic.selectedRobot == robot
        let isTarget = robot == gameLogic.targetRobot

        return Button(action: {
            gameLogic.selectedRobot = robot
        }) {
            ZStack {
                RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .fill(isSelected ? robot.color.opacity(0.4) : Color.Compass.surfaceSecondary)

                Circle()
                    .fill(robot.color)
                    .frame(width: size * 0.6, height: size * 0.6)
                    .shadow(color: robot.color.opacity(0.5), radius: isSelected ? 6 : 3)

                if isTarget {
                    Image(systemName: "star.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.Compass.textOnAccent)
                }

                if isSelected {
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .stroke(robot.color, lineWidth: 2)
                }
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
    }

    private func directionButton(_ direction: RRDirection, size: CGFloat) -> some View {
        let canMove = canMoveSelected(direction)

        return Button(action: {
            if let robot = gameLogic.selectedRobot {
                withAnimation(.Compass.snappy) {
                    gameLogic.moveRobot(robot, direction: direction)
                }
            }
        }) {
            Image(systemName: direction.icon)
                .font(.Compass.cardTitle)
                .foregroundStyle(canMove ? Color.Compass.textPrimary : Color.Compass.textTertiary)
                .frame(width: size, height: size)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .fill(canMove
                            ? (gameLogic.selectedRobot?.color ?? Color.gray).opacity(0.4)
                            : Color.Compass.surfaceSecondary)
                )
        }
        .disabled(!canMove)
    }

    private func canMoveSelected(_ direction: RRDirection) -> Bool {
        guard let robot = gameLogic.selectedRobot else { return false }
        return gameLogic.canMoveInDirection(robot, direction: direction)
    }

    // MARK: - Bottom Controls

    private var bottomControls: some View {
        HStack(spacing: CGFloat.Compass.md) {
            // Undo
            Button(action: {
                withAnimation(.Compass.standard) {
                    gameLogic.undoLastMove()
                }
            }) {
                HStack(spacing: CGFloat.Compass.xs + CGFloat.Compass.xxs) {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.Compass.captionStrong)
                    Text("Undo")
                        .font(.Compass.captionStrong)
                }
                .foregroundStyle(gameLogic.moveCount == 0 ? Color.Compass.textTertiary : Color.Compass.textPrimary)
                .padding(.horizontal, CGFloat.Compass.md + CGFloat.Compass.xxs)
                .padding(.vertical, CGFloat.Compass.sm + CGFloat.Compass.xxs)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .fill(Color.Compass.borderDefault)
                )
            }
            .disabled(gameLogic.moveCount == 0)

            // Reset
            Button(action: {
                withAnimation(.Compass.standard) {
                    gameLogic.resetPuzzle()
                }
            }) {
                HStack(spacing: CGFloat.Compass.xs + CGFloat.Compass.xxs) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.Compass.captionStrong)
                    Text("Reset")
                        .font(.Compass.captionStrong)
                }
                .foregroundStyle(gameLogic.moveCount == 0 ? Color.Compass.textTertiary : Color.Compass.textPrimary)
                .padding(.horizontal, CGFloat.Compass.md + CGFloat.Compass.xxs)
                .padding(.vertical, CGFloat.Compass.sm + CGFloat.Compass.xxs)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .fill(Color.Compass.borderDefault)
                )
            }
            .disabled(gameLogic.moveCount == 0)

            // New Puzzle
            Button(action: {
                withAnimation(.Compass.standard) {
                    gameLogic.newPuzzle()
                }
            }) {
                HStack(spacing: CGFloat.Compass.xs + CGFloat.Compass.xxs) {
                    Image(systemName: "shuffle")
                        .font(.Compass.captionStrong)
                    Text("New")
                        .font(.Compass.captionStrong)
                }
                .foregroundStyle(Color.Compass.textPrimary)
                .padding(.horizontal, CGFloat.Compass.md + CGFloat.Compass.xxs)
                .padding(.vertical, CGFloat.Compass.sm + CGFloat.Compass.xxs)
                .background(
                    RoundedRectangle(cornerRadius: .CompassRadius.md)
                        .fill(Color.Compass.borderDefault)
                )
            }
        }
    }
}

#Preview {
    RicochetRobotsView()
}
