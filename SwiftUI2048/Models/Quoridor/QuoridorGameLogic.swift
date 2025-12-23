//
//  QuoridorGameLogic.swift
//  SwiftUI2048
//
//  Game logic for Quoridor board game.
//

import Foundation
import SwiftUI

// MARK: - Types

enum QuoridorPlayer: Int, CaseIterable {
    case player = 0
    case ai = 1

    var opposite: QuoridorPlayer {
        self == .player ? .ai : .player
    }

    var color: Color {
        switch self {
        case .player: return Color(red: 0.2, green: 0.6, blue: 0.9)
        case .ai: return Color(red: 0.9, green: 0.3, blue: 0.3)
        }
    }
}

enum WallOrientation: CaseIterable {
    case horizontal
    case vertical
}

struct Wall: Hashable {
    let row: Int
    let col: Int
    let orientation: WallOrientation
}

struct Position: Hashable {
    let row: Int
    let col: Int
}

enum QuoridorAction {
    case move
    case wall
}

enum QuoridorResult: Equatable {
    case playing
    case won(QuoridorPlayer)
}

enum QuoridorDifficulty: String, CaseIterable {
    case easy = "Easy"
    case medium = "Medium"
    case hard = "Hard"
}

// MARK: - Game Logic

final class QuoridorGameLogic: ObservableObject {

    // MARK: - Constants

    static let gridSize = 9  // 9x9 grid

    // MARK: - Published State

    @Published private(set) var playerPosition: Position = Position(row: 8, col: 4)
    @Published private(set) var aiPosition: Position = Position(row: 0, col: 4)
    @Published private(set) var walls: Set<Wall> = []
    @Published private(set) var playerWallsRemaining: Int = 10
    @Published private(set) var aiWallsRemaining: Int = 10
    @Published private(set) var currentPlayer: QuoridorPlayer = .player
    @Published private(set) var gameResult: QuoridorResult = .playing
    @Published private(set) var selectedAction: QuoridorAction = .move
    @Published private(set) var wallOrientation: WallOrientation = .horizontal
    @Published private(set) var previewWall: Wall? = nil
    @Published var difficulty: QuoridorDifficulty = .medium

    // MARK: - Statistics

    @Published private(set) var playerWins: Int = 0
    @Published private(set) var aiWins: Int = 0

    private let playerWinsKey = "QuoridorPlayerWins"
    private let aiWinsKey = "QuoridorAIWins"
    private let gamesPlayedKey = "QuoridorGamesPlayed"

    // MARK: - Initialization

    init() {
        playerWins = UserDefaults.standard.integer(forKey: playerWinsKey)
        aiWins = UserDefaults.standard.integer(forKey: aiWinsKey)
    }

    // MARK: - Public Methods

    func toggleAction() {
        selectedAction = selectedAction == .move ? .wall : .move
        previewWall = nil
    }

    func toggleWallOrientation() {
        wallOrientation = wallOrientation == .horizontal ? .vertical : .horizontal
    }

    func handleCellTap(row: Int, col: Int) {
        guard gameResult == .playing else { return }
        guard currentPlayer == .player else { return }

        if selectedAction == .move {
            tryMove(to: Position(row: row, col: col))
        }
    }

    func handleWallTap(row: Int, col: Int) {
        guard gameResult == .playing else { return }
        guard currentPlayer == .player else { return }
        guard selectedAction == .wall else { return }
        guard playerWallsRemaining > 0 else { return }

        let wall = Wall(row: row, col: col, orientation: wallOrientation)
        if isValidWallPlacement(wall) {
            placeWall(wall)
            endTurn()
        }
    }

    func updatePreviewWall(row: Int, col: Int) {
        guard selectedAction == .wall else {
            previewWall = nil
            return
        }
        previewWall = Wall(row: row, col: col, orientation: wallOrientation)
    }

    private func tryMove(to position: Position) {
        let currentPos = currentPlayer == .player ? playerPosition : aiPosition
        let validMoves = getValidMoves(for: currentPlayer)

        if validMoves.contains(position) {
            if currentPlayer == .player {
                playerPosition = position
            } else {
                aiPosition = position
            }

            if checkWin() {
                return
            }

            endTurn()
        }
    }

    private func getValidMoves(for player: QuoridorPlayer) -> [Position] {
        let currentPos = player == .player ? playerPosition : aiPosition
        let opponentPos = player == .player ? aiPosition : playerPosition

        var validMoves: [Position] = []

        // Check four directions
        let directions = [(0, 1), (0, -1), (1, 0), (-1, 0)]  // right, left, down, up

        for (dr, dc) in directions {
            let newRow = currentPos.row + dr
            let newCol = currentPos.col + dc

            // Check if blocked by wall
            if isBlocked(from: currentPos, direction: (dr, dc)) {
                continue
            }

            // Check bounds
            guard newRow >= 0 && newRow < Self.gridSize &&
                  newCol >= 0 && newCol < Self.gridSize else {
                continue
            }

            let newPos = Position(row: newRow, col: newCol)

            // Check if opponent is there
            if newPos == opponentPos {
                // Try to jump over
                let jumpRow = newRow + dr
                let jumpCol = newCol + dc

                // Check if jump is blocked by wall
                if !isBlocked(from: newPos, direction: (dr, dc)) &&
                   jumpRow >= 0 && jumpRow < Self.gridSize &&
                   jumpCol >= 0 && jumpCol < Self.gridSize {
                    validMoves.append(Position(row: jumpRow, col: jumpCol))
                } else {
                    // Diagonal jumps if straight jump blocked
                    let perpDirections = dr == 0 ? [(1, 0), (-1, 0)] : [(0, 1), (0, -1)]
                    for (pdr, pdc) in perpDirections {
                        if !isBlocked(from: newPos, direction: (pdr, pdc)) {
                            let diagRow = newRow + pdr
                            let diagCol = newCol + pdc
                            if diagRow >= 0 && diagRow < Self.gridSize &&
                               diagCol >= 0 && diagCol < Self.gridSize {
                                validMoves.append(Position(row: diagRow, col: diagCol))
                            }
                        }
                    }
                }
            } else {
                validMoves.append(newPos)
            }
        }

        return validMoves
    }

    private func isBlocked(from position: Position, direction: (Int, Int)) -> Bool {
        let (dr, dc) = direction

        for wall in walls {
            if wall.orientation == .horizontal {
                // Horizontal wall blocks vertical movement
                if dr == 1 && position.row == wall.row &&
                   (position.col == wall.col || position.col == wall.col + 1) {
                    return true
                }
                if dr == -1 && position.row == wall.row + 1 &&
                   (position.col == wall.col || position.col == wall.col + 1) {
                    return true
                }
            } else {
                // Vertical wall blocks horizontal movement
                if dc == 1 && position.col == wall.col &&
                   (position.row == wall.row || position.row == wall.row + 1) {
                    return true
                }
                if dc == -1 && position.col == wall.col + 1 &&
                   (position.row == wall.row || position.row == wall.row + 1) {
                    return true
                }
            }
        }

        return false
    }

    private func isValidWallPlacement(_ wall: Wall) -> Bool {
        // Check bounds
        if wall.orientation == .horizontal {
            guard wall.row >= 0 && wall.row < Self.gridSize - 1 &&
                  wall.col >= 0 && wall.col < Self.gridSize - 1 else {
                return false
            }
        } else {
            guard wall.row >= 0 && wall.row < Self.gridSize - 1 &&
                  wall.col >= 0 && wall.col < Self.gridSize - 1 else {
                return false
            }
        }

        // Check overlap with existing walls
        if walls.contains(wall) {
            return false
        }

        // Check crossing with perpendicular walls
        for existing in walls {
            if wallsOverlap(wall, existing) {
                return false
            }
        }

        // Check if path still exists for both players
        var testWalls = walls
        testWalls.insert(wall)

        if !hasPathToGoal(from: playerPosition, goalRow: 0, walls: testWalls) ||
           !hasPathToGoal(from: aiPosition, goalRow: Self.gridSize - 1, walls: testWalls) {
            return false
        }

        return true
    }

    private func wallsOverlap(_ wall1: Wall, _ wall2: Wall) -> Bool {
        if wall1.orientation == wall2.orientation {
            if wall1.orientation == .horizontal {
                return wall1.row == wall2.row &&
                       abs(wall1.col - wall2.col) < 2
            } else {
                return wall1.col == wall2.col &&
                       abs(wall1.row - wall2.row) < 2
            }
        } else {
            // Perpendicular walls - check if they cross at center
            if wall1.orientation == .horizontal {
                return wall1.row == wall2.row && wall1.col == wall2.col
            } else {
                return wall2.row == wall1.row && wall2.col == wall1.col
            }
        }
    }

    private func hasPathToGoal(from start: Position, goalRow: Int, walls: Set<Wall>) -> Bool {
        var visited: Set<Position> = []
        var queue: [Position] = [start]

        while !queue.isEmpty {
            let current = queue.removeFirst()

            if current.row == goalRow {
                return true
            }

            if visited.contains(current) {
                continue
            }
            visited.insert(current)

            let directions = [(0, 1), (0, -1), (1, 0), (-1, 0)]
            for (dr, dc) in directions {
                let newRow = current.row + dr
                let newCol = current.col + dc

                guard newRow >= 0 && newRow < Self.gridSize &&
                      newCol >= 0 && newCol < Self.gridSize else {
                    continue
                }

                // Check if blocked by wall in test set
                if isBlockedWithWalls(from: current, direction: (dr, dc), walls: walls) {
                    continue
                }

                let newPos = Position(row: newRow, col: newCol)
                if !visited.contains(newPos) {
                    queue.append(newPos)
                }
            }
        }

        return false
    }

    private func isBlockedWithWalls(from position: Position, direction: (Int, Int), walls: Set<Wall>) -> Bool {
        let (dr, dc) = direction

        for wall in walls {
            if wall.orientation == .horizontal {
                if dr == 1 && position.row == wall.row &&
                   (position.col == wall.col || position.col == wall.col + 1) {
                    return true
                }
                if dr == -1 && position.row == wall.row + 1 &&
                   (position.col == wall.col || position.col == wall.col + 1) {
                    return true
                }
            } else {
                if dc == 1 && position.col == wall.col &&
                   (position.row == wall.row || position.row == wall.row + 1) {
                    return true
                }
                if dc == -1 && position.col == wall.col + 1 &&
                   (position.row == wall.row || position.row == wall.row + 1) {
                    return true
                }
            }
        }

        return false
    }

    private func placeWall(_ wall: Wall) {
        walls.insert(wall)
        if currentPlayer == .player {
            playerWallsRemaining -= 1
        } else {
            aiWallsRemaining -= 1
        }
    }

    private func checkWin() -> Bool {
        if playerPosition.row == 0 {
            gameResult = .won(.player)
            playerWins += 1
            saveStats()
            return true
        }
        if aiPosition.row == Self.gridSize - 1 {
            gameResult = .won(.ai)
            aiWins += 1
            saveStats()
            return true
        }
        return false
    }

    private func endTurn() {
        currentPlayer = currentPlayer.opposite
        selectedAction = .move
        previewWall = nil

        if currentPlayer == .ai && gameResult == .playing {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.makeAIMove()
            }
        }
    }

    // MARK: - AI

    private func makeAIMove() {
        guard currentPlayer == .ai && gameResult == .playing else { return }

        switch difficulty {
        case .easy:
            makeRandomAIMove()
        case .medium:
            makeMediumAIMove()
        case .hard:
            makeHardAIMove()
        }
    }

    private func makeRandomAIMove() {
        let validMoves = getValidMoves(for: .ai)

        if validMoves.isEmpty {
            endTurn()
            return
        }

        if let move = validMoves.randomElement() {
            aiPosition = move
            if !checkWin() {
                endTurn()
            }
        }
    }

    private func makeMediumAIMove() {
        let validMoves = getValidMoves(for: .ai)

        // Find move that gets closest to goal
        let sortedMoves = validMoves.sorted { m1, m2 in
            m1.row > m2.row
        }

        // Consider placing a wall to block player
        if aiWallsRemaining > 0 && Bool.random() {
            if let wall = findBlockingWall() {
                placeWall(wall)
                endTurn()
                return
            }
        }

        if let bestMove = sortedMoves.first {
            aiPosition = bestMove
            if !checkWin() {
                endTurn()
            }
        } else {
            endTurn()
        }
    }

    private func makeHardAIMove() {
        // Use shortest path with wall consideration
        let aiPath = shortestPathLength(from: aiPosition, goalRow: Self.gridSize - 1)
        let playerPath = shortestPathLength(from: playerPosition, goalRow: 0)

        // If AI is behind and has walls, try to block
        if playerPath < aiPath && aiWallsRemaining > 0 {
            if let wall = findBestBlockingWall() {
                placeWall(wall)
                endTurn()
                return
            }
        }

        // Otherwise, move forward
        let validMoves = getValidMoves(for: .ai)
        let sortedMoves = validMoves.sorted { m1, m2 in
            shortestPathLength(from: m1, goalRow: Self.gridSize - 1) <
            shortestPathLength(from: m2, goalRow: Self.gridSize - 1)
        }

        if let bestMove = sortedMoves.first {
            aiPosition = bestMove
            if !checkWin() {
                endTurn()
            }
        } else {
            endTurn()
        }
    }

    private func shortestPathLength(from start: Position, goalRow: Int) -> Int {
        var visited: Set<Position> = []
        var queue: [(Position, Int)] = [(start, 0)]

        while !queue.isEmpty {
            let (current, distance) = queue.removeFirst()

            if current.row == goalRow {
                return distance
            }

            if visited.contains(current) {
                continue
            }
            visited.insert(current)

            let directions = [(0, 1), (0, -1), (1, 0), (-1, 0)]
            for (dr, dc) in directions {
                let newRow = current.row + dr
                let newCol = current.col + dc

                guard newRow >= 0 && newRow < Self.gridSize &&
                      newCol >= 0 && newCol < Self.gridSize else {
                    continue
                }

                if isBlocked(from: current, direction: (dr, dc)) {
                    continue
                }

                let newPos = Position(row: newRow, col: newCol)
                if !visited.contains(newPos) {
                    queue.append((newPos, distance + 1))
                }
            }
        }

        return Int.max
    }

    private func findBlockingWall() -> Wall? {
        // Simple: try to place a wall in player's path
        let playerMoves = getValidMoves(for: .player)

        for move in playerMoves {
            // Try horizontal and vertical walls near player
            for orientation in WallOrientation.allCases {
                for row in max(0, playerPosition.row - 1)...min(Self.gridSize - 2, playerPosition.row) {
                    for col in max(0, playerPosition.col - 1)...min(Self.gridSize - 2, playerPosition.col) {
                        let wall = Wall(row: row, col: col, orientation: orientation)
                        if isValidWallPlacement(wall) {
                            return wall
                        }
                    }
                }
            }
        }

        return nil
    }

    private func findBestBlockingWall() -> Wall? {
        var bestWall: Wall? = nil
        var bestIncrease = 0

        let currentPlayerPath = shortestPathLength(from: playerPosition, goalRow: 0)

        for row in 0..<(Self.gridSize - 1) {
            for col in 0..<(Self.gridSize - 1) {
                for orientation in WallOrientation.allCases {
                    let wall = Wall(row: row, col: col, orientation: orientation)
                    if isValidWallPlacement(wall) {
                        var testWalls = walls
                        testWalls.insert(wall)

                        let newPath = shortestPathLengthWithWalls(
                            from: playerPosition,
                            goalRow: 0,
                            walls: testWalls
                        )

                        let increase = newPath - currentPlayerPath
                        if increase > bestIncrease {
                            bestIncrease = increase
                            bestWall = wall
                        }
                    }
                }
            }
        }

        return bestIncrease > 0 ? bestWall : nil
    }

    private func shortestPathLengthWithWalls(from start: Position, goalRow: Int, walls: Set<Wall>) -> Int {
        var visited: Set<Position> = []
        var queue: [(Position, Int)] = [(start, 0)]

        while !queue.isEmpty {
            let (current, distance) = queue.removeFirst()

            if current.row == goalRow {
                return distance
            }

            if visited.contains(current) {
                continue
            }
            visited.insert(current)

            let directions = [(0, 1), (0, -1), (1, 0), (-1, 0)]
            for (dr, dc) in directions {
                let newRow = current.row + dr
                let newCol = current.col + dc

                guard newRow >= 0 && newRow < Self.gridSize &&
                      newCol >= 0 && newCol < Self.gridSize else {
                    continue
                }

                if isBlockedWithWalls(from: current, direction: (dr, dc), walls: walls) {
                    continue
                }

                let newPos = Position(row: newRow, col: newCol)
                if !visited.contains(newPos) {
                    queue.append((newPos, distance + 1))
                }
            }
        }

        return Int.max
    }

    func newGame() {
        playerPosition = Position(row: 8, col: 4)
        aiPosition = Position(row: 0, col: 4)
        walls = []
        playerWallsRemaining = 10
        aiWallsRemaining = 10
        currentPlayer = .player
        gameResult = .playing
        selectedAction = .move
        previewWall = nil
    }

    func isValidPlayerMove(to position: Position) -> Bool {
        guard currentPlayer == .player && gameResult == .playing else { return false }
        return getValidMoves(for: .player).contains(position)
    }

    // MARK: - Computed Properties

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "QuoridorGamesPlayed")
    }

    // MARK: - Persistence

    private func saveStats() {
        UserDefaults.standard.set(playerWins, forKey: playerWinsKey)
        UserDefaults.standard.set(aiWins, forKey: aiWinsKey)

        let played = UserDefaults.standard.integer(forKey: gamesPlayedKey)
        UserDefaults.standard.set(played + 1, forKey: gamesPlayedKey)
    }
}
