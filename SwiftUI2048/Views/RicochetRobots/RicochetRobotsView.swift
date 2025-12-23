//
//  RicochetRobotsView.swift
//  SwiftUI2048
//
//  Main view for Ricochet Robots puzzle game.
//

import SwiftUI

struct RicochetRobotsView: View {
    @StateObject private var gameLogic = RicochetRobotsGameLogic()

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

                // Status
                statusView
                    .padding(.bottom, 12)

                // Game Board
                gameBoard
                    .padding(.horizontal, 16)

                Spacer()

                // Robot selector
                robotSelector
                    .padding(.bottom, 12)

                // Direction controls
                if !gameLogic.isSolved {
                    directionControls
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
                    .font(Font.system(size: 28).weight(.black))
                    .foregroundColor(.white)
                    .shadow(color: Color(red: 0.9, green: 0.2, blue: 0.2, opacity: 0.5), radius: 10)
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
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(Color(red: 0.2, green: 0.8, blue: 0.4))
                        .shadow(color: Color(red: 0.2, green: 0.8, blue: 0.4, opacity: 0.5), radius: 8)

                    if gameLogic.moveCount <= gameLogic.optimalMoves {
                        Text("Optimal solution!")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.yellow)
                    }
                }
            } else {
                HStack(spacing: 8) {
                    Text("Get")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))

                    Circle()
                        .fill(gameLogic.targetRobot.color)
                        .frame(width: 20, height: 20)
                        .overlay(
                            Circle()
                                .stroke(Color.white, lineWidth: 2)
                        )

                    Text("to the target")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.white.opacity(0.7))

                    Text("(par: \(gameLogic.optimalMoves))")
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
                .fill(Color(red: 0.2, green: 0.23, blue: 0.28))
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
            .fill(Color(red: 0.8, green: 0.6, blue: 0.3))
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

    // MARK: - Robot Selector

    private var robotSelector: some View {
        HStack(spacing: 16) {
            ForEach(RRRobot.allCases, id: \.rawValue) { robot in
                Button(action: {
                    gameLogic.selectedRobot = robot
                }) {
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(robot.color)
                                .frame(width: 36, height: 36)
                                .shadow(color: robot.color.opacity(0.5), radius: 4)

                            if robot == gameLogic.targetRobot {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 12))
                                    .foregroundColor(.white)
                            }
                        }

                        if gameLogic.selectedRobot == robot {
                            Rectangle()
                                .fill(robot.color)
                                .frame(width: 20, height: 3)
                                .cornerRadius(1.5)
                        } else {
                            Rectangle()
                                .fill(Color.clear)
                                .frame(width: 20, height: 3)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.white.opacity(0.05))
        )
    }

    // MARK: - Direction Controls

    private var directionControls: some View {
        VStack(spacing: 8) {
            // Up
            directionButton(.up)

            HStack(spacing: 40) {
                // Left
                directionButton(.left)

                // Right
                directionButton(.right)
            }

            // Down
            directionButton(.down)
        }
    }

    private func directionButton(_ direction: RRDirection) -> some View {
        Button(action: {
            if let robot = gameLogic.selectedRobot {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                    gameLogic.moveRobot(robot, direction: direction)
                }
            }
        }) {
            Image(systemName: direction.icon)
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(canMoveSelected(direction) ? .white : .white.opacity(0.3))
                .frame(width: 50, height: 50)
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(canMoveSelected(direction)
                            ? (gameLogic.selectedRobot?.color ?? Color.gray).opacity(0.4)
                            : Color.white.opacity(0.05))
                )
        }
        .disabled(!canMoveSelected(direction))
    }

    private func canMoveSelected(_ direction: RRDirection) -> Bool {
        guard let robot = gameLogic.selectedRobot else { return false }
        return gameLogic.canMoveInDirection(robot, direction: direction)
    }

    // MARK: - Bottom Controls

    private var bottomControls: some View {
        HStack(spacing: 16) {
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
                .foregroundColor(.white)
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
                .foregroundColor(.white)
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
                HStack(spacing: 8) {
                    Image(systemName: "shuffle")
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
struct RicochetRobotsView_Previews: PreviewProvider {
    static var previews: some View {
        RicochetRobotsView()
    }
}
#endif
