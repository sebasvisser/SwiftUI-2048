//
//  DataWarsGameLogic.swift
//  SwiftUI2048
//
//  Main game logic for Data Wars using @Observable (iOS 17+).
//

import Foundation
import SwiftUI
import Observation

@Observable
final class DataWarsGameLogic {

    // MARK: - Constants

    static let maxDays = 30
    static let startingCash = 2000
    static let startingDebt = 5500
    static let debtInterestRate = 0.10
    static let startingHealth = 100
    static let startingStorage = 100
    static let encryptionCosts = [5000, 15000, 30000]  // Levels 1, 2, 3
    static let healCostPer25HP = 1000

    // MARK: - Persistence Keys

    private let highScoreKey = "DataWarsHighScore"
    private let gamesPlayedKey = "DataWarsGamesPlayed"

    // MARK: - Game State

    private(set) var gameState: DataWarsGameState = .menu
    private(set) var day: Int = 1
    private(set) var cash: Int = 2000       // startingCash
    private(set) var debt: Int = 5500       // startingDebt
    private(set) var bank: Int = 0
    private(set) var health: Int = 100      // startingHealth
    private(set) var storageCapacity: Int = 100  // startingStorage
    private(set) var encryptionLevel: Int = 0
    private(set) var currentLocation: Location = .startup
    private(set) var inventory: [DataAsset: Int] = [:]
    private(set) var currentPrices: [DataAsset: Int] = [:]
    private(set) var lastAuditorOutcome: AuditorOutcome? = nil

    // MARK: - Computed Properties

    var inventoryCount: Int {
        inventory.values.reduce(0, +)
    }

    var availableStorage: Int {
        storageCapacity - inventoryCount
    }

    var inventoryValue: Int {
        inventory.reduce(0) { total, item in
            total + (currentPrices[item.key] ?? item.key.basePrice) * item.value
        }
    }

    var netWorth: Int {
        cash + bank - debt
    }

    var daysRemaining: Int {
        Self.maxDays - day
    }

    var isGameOver: Bool {
        if case .gameOver = gameState { return true }
        return false
    }

    var highScore: Int {
        UserDefaults.standard.integer(forKey: highScoreKey)
    }

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "DataWarsGamesPlayed")
    }

    // MARK: - Initialization

    init() {}

    // MARK: - Game Flow

    func newGame() {
        day = 1
        cash = Self.startingCash
        debt = Self.startingDebt
        bank = 0
        health = Self.startingHealth
        storageCapacity = Self.startingStorage
        encryptionLevel = 0
        currentLocation = .startup
        inventory = [:]
        lastAuditorOutcome = nil
        generatePrices(for: currentLocation, event: nil)
        gameState = .playing
    }

    func travel(to location: Location) {
        guard case .playing = gameState else { return }
        guard location != currentLocation else { return }

        // Check for auditor encounter during travel
        if let encounter = AuditorEncounter.generate(
            inventoryValue: inventoryValue,
            encryptionLevel: encryptionLevel
        ) {
            // Store destination and show encounter
            pendingDestination = location
            gameState = .encounter(encounter)
            return
        }

        completeTravel(to: location)
    }

    private var pendingDestination: Location? = nil

    private func completeTravel(to location: Location) {
        currentLocation = location
        day += 1
        accrueInterest()

        // Check for random event
        if let event = MarketEvent.generate() {
            generatePrices(for: location, event: event)
            handleEvent(event)
        } else {
            generatePrices(for: location, event: nil)
        }

        checkGameOver()
        pendingDestination = nil
    }

    // MARK: - Trading

    func buy(asset: DataAsset, quantity: Int) -> Bool {
        guard case .playing = gameState else { return false }
        guard quantity > 0 else { return false }

        let price = currentPrices[asset] ?? asset.basePrice
        let totalCost = price * quantity

        guard cash >= totalCost else { return false }
        guard availableStorage >= quantity else { return false }

        cash -= totalCost
        inventory[asset, default: 0] += quantity
        return true
    }

    func sell(asset: DataAsset, quantity: Int) -> Bool {
        guard case .playing = gameState else { return false }
        guard quantity > 0 else { return false }

        let owned = inventory[asset] ?? 0
        guard owned >= quantity else { return false }

        let price = currentPrices[asset] ?? asset.basePrice
        let totalValue = price * quantity

        cash += totalValue
        inventory[asset] = owned - quantity
        if inventory[asset] == 0 {
            inventory.removeValue(forKey: asset)
        }
        return true
    }

    func maxBuyable(asset: DataAsset) -> Int {
        let price = currentPrices[asset] ?? asset.basePrice
        guard price > 0 else { return 0 }
        let affordableCount = cash / price
        return min(affordableCount, availableStorage)
    }

    func maxSellable(asset: DataAsset) -> Int {
        inventory[asset] ?? 0
    }

    // MARK: - Location Services

    func depositToBank(amount: Int) -> Bool {
        guard case .playing = gameState else { return false }
        guard currentLocation == .finance else { return false }
        guard amount > 0, amount <= cash else { return false }

        cash -= amount
        bank += amount
        return true
    }

    func withdrawFromBank(amount: Int) -> Bool {
        guard case .playing = gameState else { return false }
        guard currentLocation == .finance else { return false }
        guard amount > 0, amount <= bank else { return false }

        bank -= amount
        cash += amount
        return true
    }

    func payDebt(amount: Int) -> Bool {
        guard case .playing = gameState else { return false }
        guard currentLocation == .government else { return false }
        guard amount > 0, amount <= cash, amount <= debt else { return false }

        cash -= amount
        debt -= amount
        return true
    }

    func heal() -> Bool {
        guard case .playing = gameState else { return false }
        guard currentLocation == .healthcare else { return false }
        guard health < Self.startingHealth else { return false }
        guard cash >= Self.healCostPer25HP else { return false }

        let healAmount = min(25, Self.startingHealth - health)
        cash -= Self.healCostPer25HP
        health += healAmount
        return true
    }

    func buyEncryption() -> Bool {
        guard case .playing = gameState else { return false }
        guard currentLocation == .tech else { return false }
        guard encryptionLevel < Self.encryptionCosts.count else { return false }

        let cost = Self.encryptionCosts[encryptionLevel]
        guard cash >= cost else { return false }

        cash -= cost
        encryptionLevel += 1
        return true
    }

    var nextEncryptionCost: Int? {
        guard encryptionLevel < Self.encryptionCosts.count else { return nil }
        return Self.encryptionCosts[encryptionLevel]
    }

    // MARK: - Events

    private func handleEvent(_ event: MarketEvent) {
        // Handle funding round (free assets)
        if case .fundingRound(let asset, let amount) = event.type {
            let actualAmount = min(amount, availableStorage)
            if actualAmount > 0 {
                inventory[asset, default: 0] += actualAmount
            }
        }

        gameState = .event(event)
    }

    func dismissEvent() {
        if case .event = gameState {
            gameState = .playing
        }
    }

    func acceptStorageUpgrade() -> Bool {
        guard case .event(let event) = gameState,
              case .storageUpgrade = event.type else { return false }
        guard cash >= 2000 else { return false }

        cash -= 2000
        storageCapacity += 25
        gameState = .playing
        return true
    }

    func declineStorageUpgrade() {
        if case .event(let event) = gameState,
           case .storageUpgrade = event.type {
            gameState = .playing
        }
    }

    // MARK: - Auditor Encounters

    func handleAuditorAction(_ action: AuditorAction) {
        guard case .encounter(let encounter) = gameState else { return }

        switch action {
        case .comply:
            let cashLost = Int(Double(cash) * encounter.complyPenalty.cashPercent)
            let assetsToLose = Int(Double(inventoryCount) * encounter.complyPenalty.inventoryPercent)

            cash -= cashLost

            // Remove random assets
            var assetsLost = 0
            var mutableInventory = inventory
            while assetsLost < assetsToLose && !mutableInventory.isEmpty {
                if let randomAsset = mutableInventory.keys.randomElement() {
                    let owned = mutableInventory[randomAsset] ?? 0
                    let toLose = min(owned, assetsToLose - assetsLost)
                    mutableInventory[randomAsset] = owned - toLose
                    if mutableInventory[randomAsset] == 0 {
                        mutableInventory.removeValue(forKey: randomAsset)
                    }
                    assetsLost += toLose
                }
            }
            inventory = mutableInventory

            lastAuditorOutcome = .complied(cashLost: cashLost, assetsLost: assetsLost)
            continueAfterEncounter()

        case .run:
            let success = Double.random(in: 0...1) < encounter.runSuccessChance(encryptionLevel: encryptionLevel)
            if success {
                lastAuditorOutcome = .ranSuccess
                // Escape to random location
                let otherLocations = Location.allCases.filter { $0 != currentLocation }
                if let randomLocation = otherLocations.randomElement() {
                    pendingDestination = randomLocation
                }
                continueAfterEncounter()
            } else {
                let damage = encounter.runFailureDamage
                health -= damage
                lastAuditorOutcome = .ranFailed(damage: damage)
                checkHealthGameOver()
                // Still in encounter, must choose again
                if health > 0 {
                    gameState = .encounter(encounter)
                }
            }

        case .fight:
            guard encryptionLevel > 0 else { return }

            let success = Double.random(in: 0...1) < encounter.fightSuccessChance(encryptionLevel: encryptionLevel)
            if success {
                let bounty = encounter.fightBounty
                cash += bounty
                lastAuditorOutcome = .fightWon(bounty: bounty)
                continueAfterEncounter()
            } else {
                let damage = encounter.fightFailureDamage
                health -= damage
                encryptionLevel = max(0, encryptionLevel - 1)  // Lose encryption tool
                lastAuditorOutcome = .fightLost(damage: damage)
                checkHealthGameOver()
                // Still in encounter, must choose again
                if health > 0 {
                    gameState = .encounter(encounter)
                }
            }
        }
    }

    private func continueAfterEncounter() {
        if let destination = pendingDestination {
            completeTravel(to: destination)
        } else {
            gameState = .playing
        }
    }

    // MARK: - Price Generation

    private func generatePrices(for location: Location, event: MarketEvent?) {
        var prices: [DataAsset: Int] = [:]

        for asset in DataAsset.allCases {
            let basePrice = Double(asset.basePrice)
            let locationModifier = location.priceModifier(for: asset)
            let randomVariance = Double.random(in: (1.0 - asset.volatility)...(1.0 + asset.volatility))
            let eventModifier = event?.priceModifier(for: asset) ?? 1.0

            let finalPrice = Int(basePrice * locationModifier * randomVariance * eventModifier)
            prices[asset] = max(1, finalPrice)  // Minimum price of 1
        }

        currentPrices = prices
    }

    // MARK: - Debt & Interest

    private func accrueInterest() {
        debt = Int(Double(debt) * (1.0 + Self.debtInterestRate))
    }

    // MARK: - Game Over

    private func checkGameOver() {
        if day > Self.maxDays {
            endGame()
        }
    }

    private func checkHealthGameOver() {
        if health <= 0 {
            health = 0
            let finalScore = netWorth
            updateHighScore(finalScore)
            incrementGamesPlayed()
            gameState = .gameOver(won: false, finalScore: finalScore)
        }
    }

    private func endGame() {
        let finalScore = netWorth
        let debtThreshold = Self.startingDebt * 10

        // Win condition: positive net worth and debt not excessive
        let won = finalScore > 0 && debt <= debtThreshold

        updateHighScore(finalScore)
        incrementGamesPlayed()
        gameState = .gameOver(won: won, finalScore: finalScore)
    }

    private func updateHighScore(_ score: Int) {
        if score > highScore {
            UserDefaults.standard.set(score, forKey: highScoreKey)
        }
    }

    private func incrementGamesPlayed() {
        let current = UserDefaults.standard.integer(forKey: gamesPlayedKey)
        UserDefaults.standard.set(current + 1, forKey: gamesPlayedKey)
    }

    // MARK: - Menu Actions

    func showMenu() {
        gameState = .menu
    }
}
