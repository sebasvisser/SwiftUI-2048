//
//  RicochetRobotsView.swift
//  SwiftUI2048
//
//  Main view for Ricochet Robots puzzle game.
//

// TODO: [Compass] Migrate to Compass Design System (Mediterranean-inspired)
// ─── Colors ───
// - Background gradient (0.10/0.12/0.16 → 0.15/0.17/0.22) → Color.Compass.surfacePrimary
// - Board fill Color(red: 0.15, green: 0.18, blue: 0.22) → Color.Compass.surfacePrimary (darker variant)
// - Cell fill Color(red: 0.2, green: 0.23, blue: 0.28) → Color.Compass.surfaceElevated
// - Cell stroke .white.opacity(0.05) → Color.Compass.borderDefault
// - Wall color Color(red: 0.8, green: 0.6, blue: 0.3) → Color.Compass.gold (Mediterranean sunlit walls)
// - Title shadow Color(red: 0.9, green: 0.2, blue: 0.2) → Color.Compass.coral
// - Solved text Color(red: 0.2, green: 0.8, blue: 0.4) → Color.Compass.olive
// - Optimal text .yellow → Color.Compass.gold
// - .white.opacity(0.5) labels → Color.Compass.textSecondary
// - .white text → Color.Compass.textPrimary
// - .white.opacity(0.4) par text → Color.Compass.textSecondary
// - Control panel Color.white.opacity(0.05) → Color.Compass.surfaceElevated
// - Button backgrounds Color.white.opacity(0.1) → Color.Compass.borderDefault
// - Button backgrounds Color.white.opacity(0.05) → Color.Compass.surfaceElevated
// ─── Typography ───
// - .system(size: 28).weight(.black) title → Font.Compass.sectionTitle
// - .system(size: 20).weight(.black) stats → Font.Compass.cardTitle
// - .system(size: 10, weight: .bold) labels → Font.Compass.eyebrow
// - .system(size: 24, weight: .bold) solved → Font.Compass.sectionTitle (slightly smaller)
// - .system(size: 16, weight: .semibold) → Font.Compass.body
// - .system(size: 14, weight: .bold/.semibold/.medium) → Font.Compass.caption or .body
// - .system(size: 20, weight: .bold) direction icons → Font.Compass.cardTitle
// ─── Spacing ───
// - padding(.top, 8) → .padding(.top, CGFloat.Compass.sm)
// - padding(.bottom, 12) → .padding(.bottom, CGFloat.Compass.md)
// - padding(.horizontal, 16) → .padding(.horizontal, CGFloat.Compass.base)
// - padding(.bottom, 32) → .padding(.bottom, CGFloat.Compass.xl + CGFloat.Compass.sm)
// - HStack spacing: 12 → CGFloat.Compass.md
// - HStack spacing: 8 → CGFloat.Compass.sm
// - HStack spacing: 6 → CGFloat.Compass.xs + CGFloat.Compass.xxs
// - VStack spacing: 8 → CGFloat.Compass.sm
// - padding(12) → CGFloat.Compass.md
// - padding(.horizontal, 14) → CGFloat.Compass.md + CGFloat.Compass.xxs
// - padding(.vertical, 10) → CGFloat.Compass.sm + CGFloat.Compass.xxs
// ─── Radii ───
// - cornerRadius: 8 → CGFloat.CompassRadius.sm
// - cornerRadius: 10 → CGFloat.CompassRadius.md
// - cornerRadius: 12 → CGFloat.CompassRadius.md
// ─── Shadows ───
// - .shadow(color: .black.opacity(0.4), radius: 10) → .compassShadow(.lg)
// - .shadow(color: .black.opacity(0.4), radius: 3) → .compassShadow(.sm)
// ─── Animations ───
// - .spring(response: 0.3, dampingFraction: 0.6) → Animation.Compass.snappy
// - .spring() → Animation.Compass.standard
// ─── Haptics ───
// - Add .sensoryFeedback(.impact(.medium), trigger:) on robot slide
// - Add .sensoryFeedback(.success, trigger:) on puzzle solved
// - Add .sensoryFeedback(.selection, trigger:) on robot selection change
// - Add .sensoryFeedback(.warning, trigger:) when move is blocked (canMove == false)

import SwiftUI

struct RicochetRobotsView: View {
    @State private var gameLogic = RicochetRobotsGameLogic()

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

                // Status
                statusView
                    .padding(.bottom, 12)

                // Game Board
                gameBoard
                    .padding(.horizontal, 16)

                Spacer()

                // Direction controls with integrated robot selectors
                if !gameLogic.isSolved {
                    controlGrid
                        .padding(.bottom, 12)
                }

                // Bottom controls
                bottomControls
                    .padding(.bottom, 32)
            }
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack {
            // Puzzle info
            VStack(alignment: .leading, spacing: 2) {
                Text("PUZZLE")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("#\(gameLogic.puzzleNumber)")
                    .font(Font.system(size: 20).weight(.black))
                    .foregroundColor(.white)
            }
            .frame(width: 70, alignment: .leading)

            Spacer()

            // Title
            VStack(spacing: 2) {
                Text("Ricochet")
                    .font(Font.system(size: 28).weight(.black)) // TODO: [Compass] → Font.Compass.sectionTitle
                    .foregroundColor(.white) // TODO: [Compass] → Color.Compass.textPrimary
                    .shadow(color: Color(red: 0.9, green: 0.2, blue: 0.2, opacity: 0.5), radius: 10) // TODO: [Compass] → Color.Compass.coral shadow, .compassShadow(.lg)
            }

            Spacer()

            // Moves
            VStack(alignment: .trailing, spacing: 2) {
                Text("MOVES")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.5))
                Text("\(gameLogic.moveCount)")
                    .font(Font.system(size: 20).weight(.black))
                    .foregroundColor(.white)
            }
            .frame(width: 70, alignment: .trailing)
        }
        .padding(.horizontal, 16)
    }

    // MARK: - Status View

    private var statusView: some View {
        Group {
            if gameLogic.isSolved {
                VStack(spacing: 4) {
                    Text("Solved!")
                        .font(.system(size: 24, weight: .bold)) // TODO: [Compass] → Font.Compass.sectionTitle
                        .foregroundColor(Color(red: 0.2, green: 0.8, blue: 0.4)) // TODO: [Compass] → Color.Compass.olive
                        .shadow(color: Color(red: 0.2, green: 0.8, blue: 0.4, opacity: 0.5), radius: 8) // TODO: [Compass] → .compassShadow(.md) with olive

                    if gameLogic.moveCount <= gameLogic.optimalMoves {
                        Text("Optimal solution!")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.yellow) // TODO: [Compass] → Color.Compass.gold
                    }
                }
            } else {
                HStack(spacing: 12) {
                    // Robot indicator
                    Circle()
                        .fill(gameLogic.targetRobot.color)
                        .frame(width: 24, height: 24)
                        .overlay(
                            Circle()
                                .stroke(Color.white, lineWidth: 2)
                        )
                        .shadow(color: gameLogic.targetRobot.color.opacity(0.5), radius: 4)

                    Image(systemName: "arrow.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white.opacity(0.5))

                    // Target indicator
                    ZStack {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(gameLogic.targetRobot.color.opacity(0.3))
                            .frame(width: 28, height: 28)
                        Image(systemName: "star.fill")
                            .font(.system(size: 14))
                            .foregroundColor(gameLogic.targetRobot.color)
                    }
                    .shadow(color: gameLogic.targetRobot.color.opacity(0.5), radius: 4)

                    Text("par: \(gameLogic.optimalMoves)")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.4))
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
                // TODO: [Compass] → CGFloat.CompassRadius.sm, Color.Compass.surfacePrimary, .compassShadow(.lg)
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(red: 0.15, green: 0.18, blue: 0.22))
                    .shadow(color: Color.black.opacity(0.4), radius: 10, x: 0, y: 5)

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
                .fill(Color(red: 0.2, green: 0.23, blue: 0.28)) // TODO: [Compass] → Color.Compass.surfaceElevated
                .frame(width: cellSize, height: cellSize)
                .overlay(
                    Rectangle()
                        .stroke(Color.white.opacity(0.05), lineWidth: 0.5)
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
            .fill(Color(red: 0.8, green: 0.6, blue: 0.3)) // TODO: [Compass] → Color.Compass.gold
            .frame(width: width, height: height)
            .position(x: x, y: y)
    }

    private func targetView(cellSize: CGFloat) -> some View {
        let x = CGFloat(gameLogic.targetPosition.col) * cellSize + cellSize / 2
        let y = CGFloat(gameLogic.targetPosition.row) * cellSize + cellSize / 2

        return ZStack {
            // Target background
            RoundedRectangle(cornerRadius: 4)
                .fill(gameLogic.targetRobot.color.opacity(0.3))
                .frame(width: cellSize - 4, height: cellSize - 4)

            // Target symbol
            Image(systemName: "star.fill")
                .font(.system(size: cellSize * 0.4))
                .foregroundColor(gameLogic.targetRobot.color)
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
                .shadow(color: Color.black.opacity(0.4), radius: 3, x: 2, y: 2)

            // Selection indicator
            if isSelected {
                Circle()
                    .stroke(Color.white, lineWidth: 2)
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

        return VStack(spacing: 8) {
            // Row 1: Red, Up, Blue
            HStack(spacing: 8) {
                robotButton(.red, size: buttonSize)
                directionButton(.up, size: buttonSize)
                robotButton(.blue, size: buttonSize)
            }

            // Row 2: Left, Empty, Right
            HStack(spacing: 8) {
                directionButton(.left, size: buttonSize)
                Color.clear.frame(width: buttonSize, height: buttonSize)
                directionButton(.right, size: buttonSize)
            }

            // Row 3: Green, Down, Yellow
            HStack(spacing: 8) {
                robotButton(.green, size: buttonSize)
                directionButton(.down, size: buttonSize)
                robotButton(.yellow, size: buttonSize)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.05))
        )
    }

    private func robotButton(_ robot: RRRobot, size: CGFloat) -> some View {
        let isSelected = gameLogic.selectedRobot == robot
        let isTarget = robot == gameLogic.targetRobot

        return Button(action: {
            gameLogic.selectedRobot = robot
        }) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? robot.color.opacity(0.4) : Color.white.opacity(0.05))

                Circle()
                    .fill(robot.color)
                    .frame(width: size * 0.6, height: size * 0.6)
                    .shadow(color: robot.color.opacity(0.5), radius: isSelected ? 6 : 3)

                if isTarget {
                    Image(systemName: "star.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.white)
                }

                if isSelected {
                    RoundedRectangle(cornerRadius: 10)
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
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { // TODO: [Compass] → Animation.Compass.snappy
                    gameLogic.moveRobot(robot, direction: direction)
                    // TODO: [Compass] Add .sensoryFeedback(.impact(.medium)) on robot slide
                }
            }
        }) {
            Image(systemName: direction.icon)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(canMove ? .white : .white.opacity(0.3))
                .frame(width: size, height: size)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(canMove
                            ? (gameLogic.selectedRobot?.color ?? Color.gray).opacity(0.4)
                            : Color.white.opacity(0.05))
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
        HStack(spacing: 12) {
            // Undo
            Button(action: {
                withAnimation(.spring()) {
                    gameLogic.undoLastMove()
                }
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 14, weight: .bold))
                    Text("Undo")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundColor(gameLogic.moveCount == 0 ? .white.opacity(0.3) : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.white.opacity(0.1))
                )
            }
            .disabled(gameLogic.moveCount == 0)

            // Reset
            Button(action: {
                withAnimation(.spring()) {
                    gameLogic.resetPuzzle()
                }
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 14, weight: .bold))
                    Text("Reset")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundColor(gameLogic.moveCount == 0 ? .white.opacity(0.3) : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.white.opacity(0.1))
                )
            }
            .disabled(gameLogic.moveCount == 0)

            // New Puzzle
            Button(action: {
                withAnimation(.spring()) {
                    gameLogic.newPuzzle()
                }
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "shuffle")
                        .font(.system(size: 14, weight: .bold))
                    Text("New")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.white.opacity(0.1))
                )
            }
        }
    }
}

#Preview {
    RicochetRobotsView()
}
