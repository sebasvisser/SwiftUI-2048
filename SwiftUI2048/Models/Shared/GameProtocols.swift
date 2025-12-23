//
//  GameProtocols.swift
//  SwiftUI2048
//
//  Shared protocols and types for all board games.
//  Note: These are prefixed with "Shared" to avoid conflicts with
//  game-specific types. Games may adopt these over time.
//

import SwiftUI

// MARK: - Game Player Protocol

/// Protocol for player types in two-player games.
/// Each game can implement this for consistent player representation.
protocol SharedGamePlayer: Equatable, Hashable, Sendable {
    var isHuman: Bool { get }
    var opponent: Self { get }
    var displayName: String { get }
    var color: Color { get }
}

// MARK: - Grid Position

/// A position on a grid-based game board.
struct GridPosition: Hashable, Equatable, Codable, Sendable {
    var row: Int
    var col: Int

    init(row: Int, col: Int) {
        self.row = row
        self.col = col
    }

    func offset(by direction: GridDirection) -> GridPosition {
        GridPosition(row: row + direction.delta.row, col: col + direction.delta.col)
    }

    func isValid(rows: Int, cols: Int) -> Bool {
        row >= 0 && row < rows && col >= 0 && col < cols
    }
}

// MARK: - Grid Direction

/// Directions for movement on a grid.
enum GridDirection: CaseIterable, Sendable {
    case up, down, left, right

    var delta: (row: Int, col: Int) {
        switch self {
        case .up: return (-1, 0)
        case .down: return (1, 0)
        case .left: return (0, -1)
        case .right: return (0, 1)
        }
    }

    var opposite: GridDirection {
        switch self {
        case .up: return .down
        case .down: return .up
        case .left: return .right
        case .right: return .left
        }
    }
}

// MARK: - Extended Directions (including diagonals)

/// All eight directions including diagonals.
enum ExtendedDirection: CaseIterable, Sendable {
    case up, down, left, right
    case upLeft, upRight, downLeft, downRight

    var delta: (row: Int, col: Int) {
        switch self {
        case .up: return (-1, 0)
        case .down: return (1, 0)
        case .left: return (0, -1)
        case .right: return (0, 1)
        case .upLeft: return (-1, -1)
        case .upRight: return (-1, 1)
        case .downLeft: return (1, -1)
        case .downRight: return (1, 1)
        }
    }
}
