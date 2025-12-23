//
//  LabyrinthGameLogic.swift
//  SwiftUI2048
//
//  Game logic for Labyrinth sliding maze game.
//

import SwiftUI

// MARK: - Models

struct LabyrinthTile: Identifiable, Equatable {
    let id = UUID()
    var paths: Set<LabyrinthDirection>  // Which directions are open
    var treasure: LabyrinthTreasure?
    var hasPlayer: Bool = false
    var hasAI: Bool = false

    // Pre-defined tile shapes
    static func straight() -> LabyrinthTile {
        LabyrinthTile(paths: [.up, .down])
    }

    static func corner() -> LabyrinthTile {
        LabyrinthTile(paths: [.up, .right])
    }

    static func tJunction() -> LabyrinthTile {
        LabyrinthTile(paths: [.up, .left, .right])
    }

    mutating func rotate() {
        paths = Set(paths.map { $0.rotatedClockwise })
    }

    func rotated(_ times: Int = 1) -> LabyrinthTile {
        var tile = self
        for _ in 0..<(times % 4) {
            tile.rotate()
        }
        return tile
    }

    func isConnected(to direction: LabyrinthDirection) -> Bool {
        paths.contains(direction)
    }
}

enum LabyrinthDirection: CaseIterable, Hashable {
    case up, right, down, left

    var opposite: LabyrinthDirection {
        switch self {
        case .up: return .down
        case .down: return .up
        case .left: return .right
        case .right: return .left
        }
    }

    var rotatedClockwise: LabyrinthDirection {
        switch self {
        case .up: return .right
        case .right: return .down
        case .down: return .left
        case .left: return .up
        }
    }

    var delta: (row: Int, col: Int) {
        switch self {
        case .up: return (-1, 0)
        case .down: return (1, 0)
        case .left: return (0, -1)
        case .right: return (0, 1)
        }
    }
}

enum LabyrinthTreasure: Int, CaseIterable {
    case gem = 0
    case crown = 1
    case ring = 2
    case sword = 3
    case potion = 4
    case scroll = 5
    case key = 6
    case chalice = 7

    var icon: String {
        switch self {
        case .gem: return "diamond.fill"
        case .crown: return "crown.fill"
        case .ring: return "circle.circle.fill"
        case .sword: return "shield.fill"
        case .potion: return "flask.fill"
        case .scroll: return "scroll.fill"
        case .key: return "key.fill"
        case .chalice: return "cup.and.saucer.fill"
        }
    }

    var color: Color {
        switch self {
        case .gem: return .cyan
        case .crown: return .yellow
        case .ring: return .purple
        case .sword: return .gray
        case .potion: return .green
        case .scroll: return .orange
        case .key: return .brown
        case .chalice: return .pink
        }
    }
}

struct LabyrinthPosition: Hashable, Equatable {
    var row: Int
    var col: Int
}

enum LabyrinthResult: Equatable {
    case playing
    case won(isPlayer: Bool)
}

// MARK: - Game Logic

final class LabyrinthGameLogic: ObservableObject {
    static let gridSize = 7

    @Published private(set) var board: [[LabyrinthTile]] = []
    @Published private(set) var spareTile: LabyrinthTile = .corner()
    @Published private(set) var playerPosition: LabyrinthPosition = LabyrinthPosition(row: 0, col: 0)
    @Published private(set) var aiPosition: LabyrinthPosition = LabyrinthPosition(row: 6, col: 6)
    @Published private(set) var playerTreasures: [LabyrinthTreasure] = []
    @Published private(set) var aiTreasures: [LabyrinthTreasure] = []
    @Published private(set) var playerTarget: LabyrinthTreasure?
    @Published private(set) var aiTarget: LabyrinthTreasure?
    @Published private(set) var isPlayerTurn: Bool = true
    @Published private(set) var gameResult: LabyrinthResult = .playing
    @Published private(set) var hasShiftedThisTurn: Bool = false
    @Published private(set) var reachablePositions: Set<LabyrinthPosition> = []

    private var treasureDeck: [LabyrinthTreasure] = []
    private let treasuresPerPlayer = 4

    // Persistence
    private let playerWinsKey = "LabyrinthPlayerWins"
    private let aiWinsKey = "LabyrinthAIWins"
    private let gamesPlayedKey = "LabyrinthGamesPlayed"

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "LabyrinthGamesPlayed")
    }

    init() {
        newGame()
    }

    // MARK: - Game Setup

    func newGame() {
        generateBoard()
        generateTreasures()
        placePlayers()
        isPlayerTurn = true
        hasShiftedThisTurn = false
        gameResult = .playing
        playerTreasures = []
        aiTreasures = []
        drawNewTarget(forPlayer: true)
        drawNewTarget(forPlayer: false)
        updateReachablePositions()
    }

    private func generateBoard() {
        board = Array(repeating: Array(repeating: LabyrinthTile.corner(), count: Self.gridSize), count: Self.gridSize)

        // Create a mix of tiles
        var tiles: [LabyrinthTile] = []

        // Add T-junctions (12)
        for _ in 0..<12 {
            tiles.append(.tJunction().rotated(Int.random(in: 0...3)))
        }

        // Add corners (16)
        for _ in 0..<16 {
            tiles.append(.corner().rotated(Int.random(in: 0...3)))
        }

        // Add straights (13)
        for _ in 0..<13 {
            tiles.append(.straight().rotated(Int.random(in: 0...1)))
        }

        tiles.shuffle()

        // Fill the board
        var tileIndex = 0
        for row in 0..<Self.gridSize {
            for col in 0..<Self.gridSize {
                if tileIndex < tiles.count {
                    board[row][col] = tiles[tileIndex]
                    tileIndex += 1
                }
            }
        }

        // Create spare tile
        if tileIndex < tiles.count {
            spareTile = tiles[tileIndex]
        } else {
            spareTile = .corner().rotated(Int.random(in: 0...3))
        }
    }

    private func generateTreasures() {
        var availableTreasures = Array(LabyrinthTreasure.allCases)
        availableTreasures.shuffle()

        // Place treasures on random tiles (not corners)
        var placedCount = 0
        let treasuresToPlace = treasuresPerPlayer * 2

        while placedCount < treasuresToPlace && !availableTreasures.isEmpty {
            let row = Int.random(in: 1..<Self.gridSize - 1)
            let col = Int.random(in: 1..<Self.gridSize - 1)

            if board[row][col].treasure == nil {
                board[row][col].treasure = availableTreasures.removeFirst()
                placedCount += 1
            }
        }

        // Create treasure deck for targets
        treasureDeck = []
        for row in 0..<Self.gridSize {
            for col in 0..<Self.gridSize {
                if let treasure = board[row][col].treasure {
                    treasureDeck.append(treasure)
                }
            }
        }
        treasureDeck.shuffle()
    }

    private func placePlayers() {
        // Clear any existing player/AI flags
        for row in 0..<Self.gridSize {
            for col in 0..<Self.gridSize {
                board[row][col].hasPlayer = false
                board[row][col].hasAI = false
            }
        }

        playerPosition = LabyrinthPosition(row: 0, col: 0)
        aiPosition = LabyrinthPosition(row: Self.gridSize - 1, col: Self.gridSize - 1)

        board[playerPosition.row][playerPosition.col].hasPlayer = true
        board[aiPosition.row][aiPosition.col].hasAI = true
    }

    private func drawNewTarget(forPlayer: Bool) {
        // Find treasures not yet collected
        var remainingTreasures: [LabyrinthTreasure] = []
        for row in 0..<Self.gridSize {
            for col in 0..<Self.gridSize {
                if let treasure = board[row][col].treasure {
                    if forPlayer && !playerTreasures.contains(treasure) {
                        remainingTreasures.append(treasure)
                    } else if !forPlayer && !aiTreasures.contains(treasure) {
                        remainingTreasures.append(treasure)
                    }
                }
            }
        }

        remainingTreasures.shuffle()

        if forPlayer {
            playerTarget = remainingTreasures.first
        } else {
            aiTarget = remainingTreasures.first
        }
    }

    // MARK: - Board Shifting

    func shiftRow(_ row: Int, direction: LabyrinthDirection) {
        guard row > 0 && row < Self.gridSize - 1 else { return }  // Can't shift edge rows
        guard direction == .left || direction == .right else { return }
        guard gameResult == .playing && !hasShiftedThisTurn else { return }
        guard isPlayerTurn else { return }

        performShift(row: row, col: nil, direction: direction)
        hasShiftedThisTurn = true
        updateReachablePositions()
    }

    func shiftColumn(_ col: Int, direction: LabyrinthDirection) {
        guard col > 0 && col < Self.gridSize - 1 else { return }  // Can't shift edge columns
        guard direction == .up || direction == .down else { return }
        guard gameResult == .playing && !hasShiftedThisTurn else { return }
        guard isPlayerTurn else { return }

        performShift(row: nil, col: col, direction: direction)
        hasShiftedThisTurn = true
        updateReachablePositions()
    }

    private func performShift(row: Int?, col: Int?, direction: LabyrinthDirection) {
        var newSpare: LabyrinthTile

        if let row = row {
            // Shift row
            if direction == .right {
                newSpare = board[row][Self.gridSize - 1]
                for c in stride(from: Self.gridSize - 1, through: 1, by: -1) {
                    board[row][c] = board[row][c - 1]
                }
                board[row][0] = spareTile

                // Move player/AI if on this row
                if playerPosition.row == row {
                    playerPosition.col = (playerPosition.col + 1) % Self.gridSize
                    if playerPosition.col == 0 {
                        playerPosition.col = Self.gridSize - 1
                    }
                }
                if aiPosition.row == row {
                    aiPosition.col = (aiPosition.col + 1) % Self.gridSize
                    if aiPosition.col == 0 {
                        aiPosition.col = Self.gridSize - 1
                    }
                }
            } else {
                newSpare = board[row][0]
                for c in 0..<Self.gridSize - 1 {
                    board[row][c] = board[row][c + 1]
                }
                board[row][Self.gridSize - 1] = spareTile

                // Move player/AI if on this row
                if playerPosition.row == row {
                    playerPosition.col = playerPosition.col - 1
                    if playerPosition.col < 0 {
                        playerPosition.col = 0
                    }
                }
                if aiPosition.row == row {
                    aiPosition.col = aiPosition.col - 1
                    if aiPosition.col < 0 {
                        aiPosition.col = 0
                    }
                }
            }
        } else if let col = col {
            // Shift column
            if direction == .down {
                newSpare = board[Self.gridSize - 1][col]
                for r in stride(from: Self.gridSize - 1, through: 1, by: -1) {
                    board[r][col] = board[r - 1][col]
                }
                board[0][col] = spareTile

                // Move player/AI if on this column
                if playerPosition.col == col {
                    playerPosition.row = (playerPosition.row + 1) % Self.gridSize
                    if playerPosition.row == 0 {
                        playerPosition.row = Self.gridSize - 1
                    }
                }
                if aiPosition.col == col {
                    aiPosition.row = (aiPosition.row + 1) % Self.gridSize
                    if aiPosition.row == 0 {
                        aiPosition.row = Self.gridSize - 1
                    }
                }
            } else {
                newSpare = board[0][col]
                for r in 0..<Self.gridSize - 1 {
                    board[r][col] = board[r + 1][col]
                }
                board[Self.gridSize - 1][col] = spareTile

                // Move player/AI if on this column
                if playerPosition.col == col {
                    playerPosition.row = playerPosition.row - 1
                    if playerPosition.row < 0 {
                        playerPosition.row = 0
                    }
                }
                if aiPosition.col == col {
                    aiPosition.row = aiPosition.row - 1
                    if aiPosition.row < 0 {
                        aiPosition.row = 0
                    }
                }
            }
        } else {
            return
        }

        spareTile = newSpare
        updatePlayerFlags()
    }

    func rotateSpareTile() {
        spareTile.rotate()
    }

    private func updatePlayerFlags() {
        for row in 0..<Self.gridSize {
            for col in 0..<Self.gridSize {
                board[row][col].hasPlayer = (row == playerPosition.row && col == playerPosition.col)
                board[row][col].hasAI = (row == aiPosition.row && col == aiPosition.col)
            }
        }
    }

    // MARK: - Movement

    func movePlayer(to position: LabyrinthPosition) {
        guard gameResult == .playing else { return }
        guard isPlayerTurn && hasShiftedThisTurn else { return }
        guard reachablePositions.contains(position) else { return }

        // Move player
        board[playerPosition.row][playerPosition.col].hasPlayer = false
        playerPosition = position
        board[playerPosition.row][playerPosition.col].hasPlayer = true

        // Check for treasure collection
        if let treasure = board[position.row][position.col].treasure,
           treasure == playerTarget {
            playerTreasures.append(treasure)
            board[position.row][position.col].treasure = nil

            if playerTreasures.count >= treasuresPerPlayer {
                gameResult = .won(isPlayer: true)
                recordGameResult(playerWon: true)
                return
            }

            drawNewTarget(forPlayer: true)
        }

        // End turn
        endTurn()
    }

    private func endTurn() {
        hasShiftedThisTurn = false
        isPlayerTurn = !isPlayerTurn

        if !isPlayerTurn {
            // AI turn
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.performAITurn()
            }
        } else {
            updateReachablePositions()
        }
    }

    // MARK: - Pathfinding

    private func updateReachablePositions() {
        guard isPlayerTurn else {
            reachablePositions = []
            return
        }

        reachablePositions = findReachablePositions(from: playerPosition)
    }

    private func findReachablePositions(from start: LabyrinthPosition) -> Set<LabyrinthPosition> {
        var visited = Set<LabyrinthPosition>()
        var queue = [start]
        visited.insert(start)

        while !queue.isEmpty {
            let current = queue.removeFirst()
            let currentTile = board[current.row][current.col]

            for direction in LabyrinthDirection.allCases {
                guard currentTile.isConnected(to: direction) else { continue }

                let newRow = current.row + direction.delta.row
                let newCol = current.col + direction.delta.col

                guard newRow >= 0 && newRow < Self.gridSize &&
                      newCol >= 0 && newCol < Self.gridSize else { continue }

                let newPos = LabyrinthPosition(row: newRow, col: newCol)
                guard !visited.contains(newPos) else { continue }

                // Check if neighbor tile connects back
                let neighborTile = board[newRow][newCol]
                guard neighborTile.isConnected(to: direction.opposite) else { continue }

                visited.insert(newPos)
                queue.append(newPos)
            }
        }

        return visited
    }

    // MARK: - AI

    private func performAITurn() {
        guard !isPlayerTurn && gameResult == .playing else { return }

        // Simple AI: Find target treasure and try to create a path
        var bestShift: (row: Int?, col: Int?, direction: LabyrinthDirection)? = nil
        var bestPath: Set<LabyrinthPosition>? = nil

        // Try all possible shifts
        let shiftOptions: [(row: Int?, col: Int?, direction: LabyrinthDirection)] = [
            (1, nil, .left), (1, nil, .right),
            (3, nil, .left), (3, nil, .right),
            (5, nil, .left), (5, nil, .right),
            (nil, 1, .up), (nil, 1, .down),
            (nil, 3, .up), (nil, 3, .down),
            (nil, 5, .up), (nil, 5, .down),
        ]

        for option in shiftOptions.shuffled() {
            // Simulate shift
            let savedBoard = board
            let savedSpare = spareTile
            let savedAIPos = aiPosition

            performShift(row: option.row, col: option.col, direction: option.direction)

            let reachable = findReachablePositions(from: aiPosition)

            // Check if we can reach target
            if let target = aiTarget {
                for pos in reachable {
                    if board[pos.row][pos.col].treasure == target {
                        bestShift = option
                        bestPath = reachable
                        board = savedBoard
                        spareTile = savedSpare
                        aiPosition = savedAIPos
                        updatePlayerFlags()
                        break
                    }
                }
            }

            if bestShift == nil && (bestPath == nil || reachable.count > (bestPath?.count ?? 0)) {
                bestPath = reachable
                bestShift = option
            }

            // Restore
            board = savedBoard
            spareTile = savedSpare
            aiPosition = savedAIPos
            updatePlayerFlags()

            if bestShift != nil && bestPath != nil {
                for pos in bestPath! {
                    if let treasure = aiTarget, board[pos.row][pos.col].treasure == treasure {
                        break
                    }
                }
            }
        }

        // Perform the chosen shift
        if let shift = bestShift {
            performShift(row: shift.row, col: shift.col, direction: shift.direction)
            hasShiftedThisTurn = true
        }

        // Move AI
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.performAIMove()
        }
    }

    private func performAIMove() {
        let reachable = findReachablePositions(from: aiPosition)

        // Try to reach target treasure
        var targetPos: LabyrinthPosition? = nil
        if let target = aiTarget {
            for pos in reachable {
                if board[pos.row][pos.col].treasure == target {
                    targetPos = pos
                    break
                }
            }
        }

        // If can't reach target, move toward it
        if targetPos == nil, let target = aiTarget {
            var closestPos: LabyrinthPosition? = nil
            var closestDist = Int.max

            // Find target position
            var targetLocation: LabyrinthPosition? = nil
            for row in 0..<Self.gridSize {
                for col in 0..<Self.gridSize {
                    if board[row][col].treasure == target {
                        targetLocation = LabyrinthPosition(row: row, col: col)
                        break
                    }
                }
            }

            if let targetLoc = targetLocation {
                for pos in reachable {
                    let dist = abs(pos.row - targetLoc.row) + abs(pos.col - targetLoc.col)
                    if dist < closestDist {
                        closestDist = dist
                        closestPos = pos
                    }
                }
            }

            targetPos = closestPos
        }

        // Move
        if let pos = targetPos ?? reachable.randomElement() {
            board[aiPosition.row][aiPosition.col].hasAI = false
            aiPosition = pos
            board[aiPosition.row][aiPosition.col].hasAI = true

            // Check for treasure
            if let treasure = board[pos.row][pos.col].treasure,
               treasure == aiTarget {
                aiTreasures.append(treasure)
                board[pos.row][pos.col].treasure = nil

                if aiTreasures.count >= treasuresPerPlayer {
                    gameResult = .won(isPlayer: false)
                    recordGameResult(playerWon: false)
                    return
                }

                drawNewTarget(forPlayer: false)
            }
        }

        // End AI turn
        hasShiftedThisTurn = false
        isPlayerTurn = true
        updateReachablePositions()
    }

    // MARK: - Scoring

    private func recordGameResult(playerWon: Bool) {
        var gamesPlayed = UserDefaults.standard.integer(forKey: gamesPlayedKey)
        gamesPlayed += 1
        UserDefaults.standard.set(gamesPlayed, forKey: gamesPlayedKey)

        if playerWon {
            var wins = UserDefaults.standard.integer(forKey: playerWinsKey)
            wins += 1
            UserDefaults.standard.set(wins, forKey: playerWinsKey)
        } else {
            var wins = UserDefaults.standard.integer(forKey: aiWinsKey)
            wins += 1
            UserDefaults.standard.set(wins, forKey: aiWinsKey)
        }
    }
}
