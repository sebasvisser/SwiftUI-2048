//
//  RicochetRobotsGameLogic.swift
//  SwiftUI2048
//
//  Game logic for Ricochet Robots puzzle game.
//

import SwiftUI

// MARK: - Models

struct RRPosition: Hashable, Equatable {
    var row: Int
    var col: Int
}

enum RRDirection: CaseIterable {
    case up, down, left, right

    var delta: (row: Int, col: Int) {
        switch self {
        case .up: return (-1, 0)
        case .down: return (1, 0)
        case .left: return (0, -1)
        case .right: return (0, 1)
        }
    }

    var icon: String {
        switch self {
        case .up: return "arrow.up"
        case .down: return "arrow.down"
        case .left: return "arrow.left"
        case .right: return "arrow.right"
        }
    }
}

enum RRRobot: Int, CaseIterable {
    case red = 0
    case blue = 1
    case green = 2
    case yellow = 3

    var color: Color {
        switch self {
        case .red: return Color(red: 0.9, green: 0.2, blue: 0.2)
        case .blue: return Color(red: 0.2, green: 0.4, blue: 0.9)
        case .green: return Color(red: 0.2, green: 0.8, blue: 0.3)
        case .yellow: return Color(red: 0.95, green: 0.8, blue: 0.2)
        }
    }

    var name: String {
        switch self {
        case .red: return "Red"
        case .blue: return "Blue"
        case .green: return "Green"
        case .yellow: return "Yellow"
        }
    }
}

struct RRWall: Hashable {
    let row: Int
    let col: Int
    let side: RRWallSide
}

enum RRWallSide: Hashable {
    case top, bottom, left, right
}

struct RRPuzzle {
    let walls: Set<RRWall>
    let targetRobot: RRRobot
    let targetPosition: RRPosition
    let initialPositions: [RRRobot: RRPosition]
    let optimalMoves: Int
}

// MARK: - Game Logic

final class RicochetRobotsGameLogic: ObservableObject {
    static let gridSize = 12  // Smaller grid for mobile

    @Published private(set) var robotPositions: [RRRobot: RRPosition] = [:]
    @Published private(set) var walls: Set<RRWall> = []
    @Published private(set) var targetRobot: RRRobot = .red
    @Published private(set) var targetPosition: RRPosition = RRPosition(row: 0, col: 0)
    @Published private(set) var moveCount: Int = 0
    @Published private(set) var optimalMoves: Int = 0
    @Published var selectedRobot: RRRobot? = nil
    @Published private(set) var isSolved: Bool = false
    @Published private(set) var puzzleNumber: Int = 1
    @Published private(set) var bestScore: Int = 0  // Fewest moves to solve

    private var moveHistory: [(robot: RRRobot, from: RRPosition, to: RRPosition)] = []

    // Persistence keys
    private let bestScoreKey = "RicochetRobotsBestScore"
    private let puzzlesSolvedKey = "RicochetRobotsPuzzlesSolved"

    static var puzzlesSolved: Int {
        UserDefaults.standard.integer(forKey: "RicochetRobotsPuzzlesSolved")
    }

    init() {
        bestScore = UserDefaults.standard.integer(forKey: bestScoreKey)
        generateNewPuzzle()
    }

    // MARK: - Puzzle Generation

    func generateNewPuzzle() {
        walls.removeAll()
        moveHistory.removeAll()
        moveCount = 0
        isSolved = false
        selectedRobot = nil

        // Add border walls
        for i in 0..<Self.gridSize {
            walls.insert(RRWall(row: 0, col: i, side: .top))
            walls.insert(RRWall(row: Self.gridSize - 1, col: i, side: .bottom))
            walls.insert(RRWall(row: i, col: 0, side: .left))
            walls.insert(RRWall(row: i, col: Self.gridSize - 1, side: .right))
        }

        // Add random internal walls (L-shaped barriers)
        let wallCount = 8 + Int.random(in: 0...4)
        for _ in 0..<wallCount {
            addRandomWallPair()
        }

        // Place robots randomly
        var usedPositions = Set<RRPosition>()
        var positions: [RRRobot: RRPosition] = [:]

        for robot in RRRobot.allCases {
            var pos: RRPosition
            repeat {
                pos = RRPosition(
                    row: Int.random(in: 1..<Self.gridSize - 1),
                    col: Int.random(in: 1..<Self.gridSize - 1)
                )
            } while usedPositions.contains(pos)
            usedPositions.insert(pos)
            positions[robot] = pos
        }
        robotPositions = positions

        // Set target (not on any robot)
        var targetPos: RRPosition
        repeat {
            targetPos = RRPosition(
                row: Int.random(in: 1..<Self.gridSize - 1),
                col: Int.random(in: 1..<Self.gridSize - 1)
            )
        } while usedPositions.contains(targetPos)

        targetPosition = targetPos
        targetRobot = RRRobot.allCases.randomElement()!

        // Calculate optimal solution (simplified - just use a reasonable estimate)
        optimalMoves = calculateOptimalMoves()
    }

    private func addRandomWallPair() {
        let row = Int.random(in: 1..<Self.gridSize - 1)
        let col = Int.random(in: 1..<Self.gridSize - 1)

        // Create L-shaped wall pairs
        let patterns: [[(RRWallSide, Int, Int)]] = [
            [(.bottom, 0, 0), (.right, 0, 0)],
            [(.bottom, 0, 0), (.left, 0, 0)],
            [(.top, 0, 0), (.right, 0, 0)],
            [(.top, 0, 0), (.left, 0, 0)],
        ]

        let pattern = patterns.randomElement()!
        for (side, dr, dc) in pattern {
            let newRow = row + dr
            let newCol = col + dc
            if newRow >= 0 && newRow < Self.gridSize && newCol >= 0 && newCol < Self.gridSize {
                walls.insert(RRWall(row: newRow, col: newCol, side: side))
            }
        }
    }

    private func calculateOptimalMoves() -> Int {
        // Simple BFS to find optimal solution
        guard let startPos = robotPositions[targetRobot] else { return 5 }

        // Simplified: estimate based on manhattan distance
        let distance = abs(targetPosition.row - startPos.row) + abs(targetPosition.col - startPos.col)
        return max(2, min(distance / 2 + 1, 8))
    }

    // MARK: - Movement

    func moveRobot(_ robot: RRRobot, direction: RRDirection) {
        guard !isSolved, let startPos = robotPositions[robot] else { return }

        let endPos = calculateEndPosition(for: robot, from: startPos, direction: direction)

        if endPos != startPos {
            moveHistory.append((robot: robot, from: startPos, to: endPos))
            robotPositions[robot] = endPos
            moveCount += 1

            // Check if solved
            if robot == targetRobot && endPos == targetPosition {
                isSolved = true
                recordSolve()
            }
        }
    }

    private func calculateEndPosition(for movingRobot: RRRobot, from start: RRPosition, direction: RRDirection) -> RRPosition {
        var current = start
        let delta = direction.delta

        while true {
            let next = RRPosition(row: current.row + delta.row, col: current.col + delta.col)

            // Check bounds
            if next.row < 0 || next.row >= Self.gridSize || next.col < 0 || next.col >= Self.gridSize {
                break
            }

            // Check if blocked by wall
            if isBlockedByWall(from: current, direction: direction) {
                break
            }

            // Check if blocked by another robot
            var blocked = false
            for (robot, pos) in robotPositions {
                if robot != movingRobot && pos == next {
                    blocked = true
                    break
                }
            }
            if blocked { break }

            current = next
        }

        return current
    }

    private func isBlockedByWall(from pos: RRPosition, direction: RRDirection) -> Bool {
        switch direction {
        case .up:
            return walls.contains(RRWall(row: pos.row, col: pos.col, side: .top)) ||
                   walls.contains(RRWall(row: pos.row - 1, col: pos.col, side: .bottom))
        case .down:
            return walls.contains(RRWall(row: pos.row, col: pos.col, side: .bottom)) ||
                   walls.contains(RRWall(row: pos.row + 1, col: pos.col, side: .top))
        case .left:
            return walls.contains(RRWall(row: pos.row, col: pos.col, side: .left)) ||
                   walls.contains(RRWall(row: pos.row, col: pos.col - 1, side: .right))
        case .right:
            return walls.contains(RRWall(row: pos.row, col: pos.col, side: .right)) ||
                   walls.contains(RRWall(row: pos.row, col: pos.col + 1, side: .left))
        }
    }

    // MARK: - Undo

    func undoLastMove() {
        guard let lastMove = moveHistory.popLast() else { return }
        robotPositions[lastMove.robot] = lastMove.from
        moveCount -= 1
        isSolved = false
    }

    // MARK: - Reset & New Puzzle

    func resetPuzzle() {
        guard !moveHistory.isEmpty else { return }

        // Restore all robots to initial positions
        for move in moveHistory.reversed() {
            robotPositions[move.robot] = move.from
        }
        moveHistory.removeAll()
        moveCount = 0
        isSolved = false
        selectedRobot = nil
    }

    func newPuzzle() {
        puzzleNumber += 1
        generateNewPuzzle()
    }

    // MARK: - Scoring

    private func recordSolve() {
        var puzzlesSolved = UserDefaults.standard.integer(forKey: puzzlesSolvedKey)
        puzzlesSolved += 1
        UserDefaults.standard.set(puzzlesSolved, forKey: puzzlesSolvedKey)

        // Track best (fewest moves)
        if bestScore == 0 || moveCount < bestScore {
            bestScore = moveCount
            UserDefaults.standard.set(bestScore, forKey: bestScoreKey)
        }
    }

    // MARK: - Helpers

    func canMoveInDirection(_ robot: RRRobot, direction: RRDirection) -> Bool {
        guard let pos = robotPositions[robot] else { return false }
        let endPos = calculateEndPosition(for: robot, from: pos, direction: direction)
        return endPos != pos
    }

    func getRobotAt(_ position: RRPosition) -> RRRobot? {
        for (robot, pos) in robotPositions {
            if pos == position {
                return robot
            }
        }
        return nil
    }
}
