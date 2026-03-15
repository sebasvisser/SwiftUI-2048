//
//  FlappyBirdModels.swift
//  SwiftUI2048
//
//  Core data models for the Flappy Bird game.
//

import SwiftUI

// MARK: - Game State

enum FlappyGameState: Equatable {
    case ready
    case playing
    case gameOver(score: Int, highScore: Int)

    var isGameOver: Bool {
        if case .gameOver = self { return true }
        return false
    }
}

// MARK: - Bird Model

struct Bird: Equatable {
    var y: CGFloat
    var velocity: CGFloat
    var rotation: Angle

    static let size: CGFloat = 40
    static let xPosition: CGFloat = 100

    init(y: CGFloat = 300, velocity: CGFloat = 0, rotation: Angle = .zero) {
        self.y = y
        self.velocity = velocity
        self.rotation = rotation
    }
}

// MARK: - Pipe Model

struct Pipe: Identifiable, Equatable {
    let id: UUID
    var x: CGFloat
    let gapCenterY: CGFloat
    let gapSize: CGFloat
    var passed: Bool

    static let width: CGFloat = 60
    static let defaultGapSize: CGFloat = 160

    init(x: CGFloat, gapCenterY: CGFloat, gapSize: CGFloat = Pipe.defaultGapSize) {
        self.id = UUID()
        self.x = x
        self.gapCenterY = gapCenterY
        self.gapSize = gapSize
        self.passed = false
    }
}

// MARK: - Color Extensions for Flappy Bird (Compass Design System)

extension Color {
    // Bird gradient — warm Mediterranean gold tones
    static let birdGradientStart = Color.Compass.gold
    static let birdGradientEnd = Color.Compass.gold.opacity(0.8)

    // Pipe gradient — Aegean blue to terracotta
    static let pipeGradientStart = Color.Compass.interactivePrimary
    static let pipeGradientEnd = Color.Compass.terracotta

    // Ground gradient — sandy Mediterranean earth tones
    static let groundGradientStart = Color.Compass.terracotta
    static let groundGradientEnd = Color.Compass.coral

    // Score glow — warm gold
    static let flappyScoreGlow = Color.Compass.gold.opacity(0.5)

    // Game area background — deep Aegean navy
    static let flappyGameBgStart = Color.Compass.surfaceSecondary
    static let flappyGameBgEnd = Color.Compass.surfacePrimary
}
