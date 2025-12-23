//
//  GameStatistics.swift
//  SwiftUI2048
//
//  Shared statistics manager for all games.
//

import Foundation

@MainActor
final class GameStatistics: Sendable {
    private let gameIdentifier: String

    nonisolated init(gameIdentifier: String) {
        self.gameIdentifier = gameIdentifier
    }

    // MARK: - Keys

    private var playerWinsKey: String { "\(gameIdentifier)PlayerWins" }
    private var aiWinsKey: String { "\(gameIdentifier)AIWins" }
    private var gamesPlayedKey: String { "\(gameIdentifier)GamesPlayed" }
    private var currentStreakKey: String { "\(gameIdentifier)CurrentStreak" }
    private var bestStreakKey: String { "\(gameIdentifier)BestStreak" }

    // MARK: - Properties

    var playerWins: Int {
        get { UserDefaults.standard.integer(forKey: playerWinsKey) }
        set { UserDefaults.standard.set(newValue, forKey: playerWinsKey) }
    }

    var aiWins: Int {
        get { UserDefaults.standard.integer(forKey: aiWinsKey) }
        set { UserDefaults.standard.set(newValue, forKey: aiWinsKey) }
    }

    var gamesPlayed: Int {
        get { UserDefaults.standard.integer(forKey: gamesPlayedKey) }
        set { UserDefaults.standard.set(newValue, forKey: gamesPlayedKey) }
    }

    var currentStreak: Int {
        get { UserDefaults.standard.integer(forKey: currentStreakKey) }
        set { UserDefaults.standard.set(newValue, forKey: currentStreakKey) }
    }

    var bestStreak: Int {
        get { UserDefaults.standard.integer(forKey: bestStreakKey) }
        set { UserDefaults.standard.set(newValue, forKey: bestStreakKey) }
    }

    // MARK: - Methods

    func recordWin(playerWon: Bool) {
        if playerWon {
            playerWins += 1
            currentStreak += 1
            if currentStreak > bestStreak {
                bestStreak = currentStreak
            }
        } else {
            aiWins += 1
            currentStreak = 0
        }
        gamesPlayed += 1
    }

    func recordDraw() {
        currentStreak = 0
        gamesPlayed += 1
    }
}
