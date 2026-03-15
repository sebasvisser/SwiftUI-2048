//
//  FlappyBirdModels.swift
//  SwiftUI2048
//
//  Core data models for the Flappy Bird game.
//

// TODO: [Compass Design System] Migrate all color definitions in this file to Compass tokens:
// - Replace all hardcoded Color(...) definitions with Color.Compass.* tokens
// - Bird colors → Mediterranean warm palette (Aegean blues, warm golds, terracotta)
// - Pipe colors → terracotta columns or Aegean stone pillars
// - Ground colors → sandy Mediterranean earth tones
// - Game background → deep Aegean navy (Color.Compass.surfacePrimary)
// - Score glow → warm gold glow (Color.Compass.gold)
// - Consider removing these Color extensions entirely once Compass tokens are available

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

// MARK: - Color Extensions for Flappy Bird (matching 2048/Wordle style)
// TODO: [Compass] Replace this entire extension with Color.Compass.* tokens once available

extension Color {
    // Bird gradient - Orange to Yellow (warm, visible)
    // TODO: [Compass] → Color.Compass.gold to Color.Compass.terracotta — warm Mediterranean bird palette
    static let birdGradientStart = Color(red: 1.00, green: 0.65, blue: 0.00) // TODO: [Compass] → Color.Compass.gold
    static let birdGradientEnd = Color(red: 1.00, green: 0.84, blue: 0.00)   // TODO: [Compass] → lighter gold or Color.Compass.statusSuccess warm tone

    // Pipe gradient - Cyan to Purple (cool, obstacle feel)
    // TODO: [Compass] → Aegean blue gradient or terracotta column tones
    static let pipeGradientStart = Color(red: 0.53, green: 0.81, blue: 0.92) // TODO: [Compass] → Color.Compass.interactivePrimary (Aegean blue)
    static let pipeGradientEnd = Color(red: 0.73, green: 0.33, blue: 0.83)   // TODO: [Compass] → Color.Compass.terracotta or deep Aegean

    // Ground gradient - Dark purple
    // TODO: [Compass] → Sandy Mediterranean earth tones (warm brown/terracotta)
    static let groundGradientStart = Color(red: 0.29, green: 0.00, blue: 0.51) // TODO: [Compass] → Color.Compass.terracotta dark
    static let groundGradientEnd = Color(red: 0.61, green: 0.15, blue: 0.69)   // TODO: [Compass] → Color.Compass.coral or warm sand

    // Score glow - Orange
    static let flappyScoreGlow = Color(red: 0.96, green: 0.65, blue: 0.14, opacity: 0.5) // TODO: [Compass] → Color.Compass.gold.opacity(0.5)

    // Game area background
    // TODO: [Compass] → Deep Aegean navy background
    static let flappyGameBgStart = Color(red: 0.18, green: 0.20, blue: 0.25) // TODO: [Compass] → Color.Compass.surfacePrimary
    static let flappyGameBgEnd = Color(red: 0.12, green: 0.14, blue: 0.18)   // TODO: [Compass] → Color.Compass.surfaceSecondary
}
