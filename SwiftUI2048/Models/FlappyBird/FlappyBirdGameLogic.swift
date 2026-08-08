//
//  FlappyBirdGameLogic.swift
//  SwiftUI2048
//
//  Main game state and logic for Flappy Bird.
//

import Foundation
import SwiftUI
import Combine

final class FlappyBirdGameLogic: ObservableObject {

    // MARK: - Published State

    @Published private(set) var gameState: FlappyGameState = .ready
    @Published private(set) var bird: Bird = Bird()
    @Published private(set) var pipes: [Pipe] = []
    @Published private(set) var score: Int = 0
    @Published private(set) var highScore: Int = 0
    @Published private(set) var scrollOffset: CGFloat = 0

    // MARK: - Game Configuration

    private let gravity: CGFloat = 0.6
    private let flapVelocity: CGFloat = -10
    private let pipeSpeed: CGFloat = 3
    private let pipeSpawnInterval: CGFloat = 220

    // MARK: - Game Loop

    // A frame clock. `CADisplayLink(target:selector:)` is unavailable on macOS,
    // where the native target is AppKit rather than Catalyst, so that platform
    // drives the same tick from a timer instead.
    #if canImport(UIKit)
    private var displayLink: CADisplayLink?
    #else
    private var loopTimer: Timer?
    #endif
    private var gameAreaHeight: CGFloat = 600
    private var gameAreaWidth: CGFloat = 400

    // MARK: - Initialization

    init() {
        loadHighScore()
    }

    deinit {
        stopGameLoop()
    }

    // MARK: - Game Area Setup

    func setGameArea(width: CGFloat, height: CGFloat) {
        gameAreaWidth = width
        gameAreaHeight = height
        bird.y = height / 2
    }

    // MARK: - Game Control

    func flap() {
        switch gameState {
        case .ready:
            startGame()
            bird.velocity = flapVelocity
        case .playing:
            bird.velocity = flapVelocity
        case .gameOver:
            break
        }
    }

    func restartGame() {
        gameState = .ready
        resetBird()
        pipes = []
        score = 0
        scrollOffset = 0
    }

    /// Tears down the run loop when the view goes away. CADisplayLink retains
    /// its target, so without this the loop (and the game logic) outlive the view.
    func pauseGame() {
        guard case .playing = gameState else { return }
        stopGameLoop()
        restartGame()
    }

    // MARK: - Private Methods

    private func startGame() {
        gameState = .playing
        resetBird()
        pipes = []
        score = 0
        startGameLoop()
    }

    private func resetBird() {
        bird = Bird(y: gameAreaHeight / 2, velocity: 0, rotation: .zero)
    }

    private func startGameLoop() {
        #if canImport(UIKit)
        displayLink = CADisplayLink(target: self, selector: #selector(gameLoopTick))
        displayLink?.add(to: .main, forMode: .common)
        #else
        // Weak self here for the same reason pauseGame() exists: the run loop
        // would otherwise keep the logic alive after the view is gone.
        loopTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.gameLoopTick()
        }
        RunLoop.main.add(loopTimer!, forMode: .common)
        #endif
    }

    private func stopGameLoop() {
        #if canImport(UIKit)
        displayLink?.invalidate()
        displayLink = nil
        #else
        loopTimer?.invalidate()
        loopTimer = nil
        #endif
    }

    @objc private func gameLoopTick() {
        guard gameState == .playing else { return }

        updateBird()
        updatePipes()
        checkCollisions()
        checkScoring()
        spawnPipesIfNeeded()

        // Update parallax scroll offset
        scrollOffset += pipeSpeed
    }

    // MARK: - Physics

    private func updateBird() {
        // Apply gravity
        bird.velocity += gravity
        bird.y += bird.velocity

        // Calculate rotation based on velocity (-30 to 90 degrees)
        let rotationAngle = min(max(bird.velocity * 3, -30), 90)
        bird.rotation = Angle(degrees: Double(rotationAngle))
    }

    private func updatePipes() {
        // Move pipes left
        for i in pipes.indices {
            pipes[i].x -= pipeSpeed
        }

        // Remove off-screen pipes
        pipes.removeAll { $0.x < -Pipe.width }
    }

    // MARK: - Collision Detection

    private func checkCollisions() {
        // Create slightly smaller hitbox for fair gameplay
        let hitboxInset: CGFloat = 8
        let birdRect = CGRect(
            x: Bird.xPosition - Bird.size/2 + hitboxInset,
            y: bird.y - Bird.size/2 + hitboxInset,
            width: Bird.size - hitboxInset * 2,
            height: Bird.size - hitboxInset * 2
        )

        // Ground/ceiling collision
        if bird.y < Bird.size/2 || bird.y > gameAreaHeight - Bird.size/2 {
            endGame()
            return
        }

        // Pipe collision
        for pipe in pipes {
            let topPipeRect = CGRect(
                x: pipe.x,
                y: 0,
                width: Pipe.width,
                height: pipe.gapCenterY - pipe.gapSize/2
            )

            let bottomPipeRect = CGRect(
                x: pipe.x,
                y: pipe.gapCenterY + pipe.gapSize/2,
                width: Pipe.width,
                height: gameAreaHeight - (pipe.gapCenterY + pipe.gapSize/2)
            )

            if birdRect.intersects(topPipeRect) || birdRect.intersects(bottomPipeRect) {
                endGame()
                return
            }
        }
    }

    // MARK: - Scoring

    private func checkScoring() {
        for i in pipes.indices {
            if !pipes[i].passed && pipes[i].x + Pipe.width < Bird.xPosition {
                pipes[i].passed = true
                score += 1
            }
        }
    }

    // MARK: - Pipe Spawning

    private func spawnPipesIfNeeded() {
        let shouldSpawn = pipes.isEmpty ||
            (gameAreaWidth - (pipes.last?.x ?? 0)) > pipeSpawnInterval

        if shouldSpawn {
            let minGapY = gameAreaHeight * 0.25
            let maxGapY = gameAreaHeight * 0.75
            let gapY = CGFloat.random(in: minGapY...maxGapY)

            let newPipe = Pipe(
                x: gameAreaWidth + Pipe.width,
                gapCenterY: gapY
            )
            pipes.append(newPipe)
        }
    }

    // MARK: - Game Over

    private func endGame() {
        stopGameLoop()

        if score > highScore {
            highScore = score
            saveHighScore()
        }

        gameState = .gameOver(score: score, highScore: highScore)
    }

    // MARK: - Persistence

    private func loadHighScore() {
        highScore = UserDefaults.standard.integer(forKey: "FlappyBirdHighScore")
    }

    private func saveHighScore() {
        UserDefaults.standard.set(highScore, forKey: "FlappyBirdHighScore")
    }
}
