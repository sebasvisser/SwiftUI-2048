//
//  DataWarsModels.swift
//  SwiftUI2048
//
//  Core data models for the Data Wars trading simulation game.
//

// TODO: [Compass] Migrate color definitions to Compass Design System (Mediterranean-inspired)
// ─── Color Replacements ───
// - dataWarsAccent (teal 0.0/0.8/0.6) → Color.Compass.interactivePrimary (Aegean blue)
// - dataWarsProfit (green 0.30/0.85/0.40) → Color.Compass.olive (olive grove green)
// - dataWarsLoss (pink/red 0.91/0.12/0.39) → Color.Compass.coral (Mediterranean coral)
// - dataWarsWarning (orange 0.96/0.65/0.14) → Color.Compass.gold (sunlit gold)
// ─── Asset Accent Colors (Mediterranean palette alternatives) ───
// - rawLogs gray (0.6/0.6/0.6) → Color.Compass.textSecondary (weathered stone)
// - csvDumps green (0.4/0.7/0.4) → Color.Compass.olive (olive leaf)
// - apiFeeds blue (0.4/0.6/0.9) → Color.Compass.interactivePrimary (Aegean sea)
// - mlDatasets purple (0.7/0.4/0.8) → mix of interactivePrimary + coral (Santorini sunset)
// - etlPipelines orange (0.9/0.6/0.2) → Color.Compass.gold (Moroccan spice / terracotta)
// - trainedModels pink (0.9/0.3/0.5) → Color.Compass.coral (bougainvillea)
// ─── PriceIndicator Colors ───
// - .high → .dataWarsLoss → Color.Compass.coral
// - .normal → .white.opacity(0.5) → Color.Compass.textSecondary
// - .low → .dataWarsProfit → Color.Compass.olive
//
// NOTE: Once Compass tokens are available, remove these static Color extensions
// and reference Compass tokens directly throughout DataWars views.

import Foundation
import SwiftUI

// MARK: - Color Extensions

// TODO: [Compass] Replace all four colors below with Color.Compass.* tokens
extension Color {
    static let dataWarsAccent = Color(red: 0.0, green: 0.8, blue: 0.6)      // Teal/cyan → Color.Compass.interactivePrimary
    static let dataWarsProfit = Color(red: 0.30, green: 0.85, blue: 0.40)   // Green → Color.Compass.olive
    static let dataWarsLoss = Color(red: 0.91, green: 0.12, blue: 0.39)     // Pink/red → Color.Compass.coral
    static let dataWarsWarning = Color(red: 0.96, green: 0.65, blue: 0.14)  // Orange → Color.Compass.gold
}

// MARK: - Data Assets

enum DataAsset: String, CaseIterable, Identifiable, Codable {
    case rawLogs = "Raw Logs"
    case csvDumps = "CSV Dumps"
    case apiFeeds = "API Feeds"
    case mlDatasets = "ML Datasets"
    case etlPipelines = "ETL Pipelines"
    case trainedModels = "Trained Models"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .rawLogs: return "📋"
        case .csvDumps: return "📊"
        case .apiFeeds: return "🔌"
        case .mlDatasets: return "🧠"
        case .etlPipelines: return "⚙️"
        case .trainedModels: return "🤖"
        }
    }

    var basePriceRange: ClosedRange<Int> {
        switch self {
        case .rawLogs: return 10...80
        case .csvDumps: return 50...200
        case .apiFeeds: return 150...600
        case .mlDatasets: return 500...2500
        case .etlPipelines: return 1000...5000
        case .trainedModels: return 5000...25000
        }
    }

    var basePrice: Int {
        (basePriceRange.lowerBound + basePriceRange.upperBound) / 2
    }

    var volatility: Double {
        switch self {
        case .rawLogs, .csvDumps: return 0.15       // Low
        case .apiFeeds, .mlDatasets: return 0.25   // Medium
        case .etlPipelines: return 0.35            // High
        case .trainedModels: return 0.45           // Very High
        }
    }

    // TODO: [Compass] Replace hardcoded asset colors with Compass Mediterranean palette
    var accentColor: Color {
        switch self {
        case .rawLogs: return Color(red: 0.6, green: 0.6, blue: 0.6)         // TODO: [Compass] → Color.Compass.textSecondary (weathered stone)
        case .csvDumps: return Color(red: 0.4, green: 0.7, blue: 0.4)        // TODO: [Compass] → Color.Compass.olive (olive leaf)
        case .apiFeeds: return Color(red: 0.4, green: 0.6, blue: 0.9)        // TODO: [Compass] → Color.Compass.interactivePrimary (Aegean sea)
        case .mlDatasets: return Color(red: 0.7, green: 0.4, blue: 0.8)      // TODO: [Compass] → Santorini sunset blend
        case .etlPipelines: return Color(red: 0.9, green: 0.6, blue: 0.2)    // TODO: [Compass] → Color.Compass.gold (Moroccan spice)
        case .trainedModels: return Color(red: 0.9, green: 0.3, blue: 0.5)   // TODO: [Compass] → Color.Compass.coral (bougainvillea)
        }
    }
}

// MARK: - Locations

enum Location: String, CaseIterable, Identifiable, Codable {
    case startup = "Startup District"
    case finance = "Finance Hub"
    case healthcare = "Healthcare Valley"
    case retail = "Retail Row"
    case government = "Government Plaza"
    case tech = "Tech Campus"

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .startup: return "🚀"
        case .finance: return "🏦"
        case .healthcare: return "🏥"
        case .retail: return "🛒"
        case .government: return "🏛️"
        case .tech: return "💻"
        }
    }

    var description: String {
        switch self {
        case .startup: return "Hungry for data, low budgets"
        case .finance: return "Wall Street data demand"
        case .healthcare: return "HIPAA-compliant data"
        case .retail: return "Volume over quality"
        case .government: return "Bureaucratic data needs"
        case .tech: return "Big Tech buyers"
        }
    }

    var specialService: LocationService? {
        switch self {
        case .finance: return .bank
        case .healthcare: return .recovery
        case .government: return .payDebt
        case .tech: return .encryption
        default: return nil
        }
    }

    func priceModifier(for asset: DataAsset) -> Double {
        switch (self, asset) {
        case (.startup, .mlDatasets): return 0.7
        case (.finance, _): return 1.2
        case (.healthcare, .apiFeeds): return 1.4
        case (.retail, .csvDumps): return 0.6
        case (.government, .etlPipelines): return 1.3
        case (.tech, .trainedModels): return 1.5
        default: return 1.0
        }
    }
}

enum LocationService: String {
    case bank = "Bank"
    case recovery = "Recovery Service"
    case payDebt = "Pay Debt"
    case encryption = "Buy Encryption"

    var icon: String {
        switch self {
        case .bank: return "building.columns"
        case .recovery: return "cross.circle"
        case .payDebt: return "creditcard"
        case .encryption: return "lock.shield"
        }
    }

    var description: String {
        switch self {
        case .bank: return "Deposit or withdraw cash safely"
        case .recovery: return "Restore health ($1,000 per 25 HP)"
        case .payDebt: return "Pay down your debt"
        case .encryption: return "Buy encryption tools for defense"
        }
    }
}

// MARK: - Market Events

enum MarketEventType: Codable, Equatable {
    case dataBreach(asset: DataAsset)
    case complianceDeadline(asset: DataAsset)
    case fundingRound(asset: DataAsset, amount: Int)
    case marketFlood(asset: DataAsset)
    case enterpriseDeal(asset: DataAsset)
    case storageUpgrade

    var affectedAsset: DataAsset? {
        switch self {
        case .dataBreach(let asset),
             .complianceDeadline(let asset),
             .fundingRound(let asset, _),
             .marketFlood(let asset),
             .enterpriseDeal(let asset):
            return asset
        case .storageUpgrade:
            return nil
        }
    }
}

struct MarketEvent: Identifiable, Codable, Equatable {
    let id: UUID
    let type: MarketEventType
    let title: String
    let message: String

    static func generate() -> MarketEvent? {
        guard Double.random(in: 0...1) < 0.20 else { return nil }

        let asset = DataAsset.allCases.randomElement()!
        let eventTypes: [(MarketEventType, String, String)] = [
            (.dataBreach(asset: asset),
             "DATA BREACH!",
             "\(asset.emoji) \(asset.rawValue) dumped on dark web! Prices crashed!"),

            (.complianceDeadline(asset: asset),
             "COMPLIANCE DEADLINE!",
             "GDPR deadline! \(asset.emoji) \(asset.rawValue) in high demand!"),

            (.marketFlood(asset: asset),
             "MARKET FLOOD",
             "Open-source alternative floods \(asset.emoji) \(asset.rawValue) market"),

            (.enterpriseDeal(asset: asset),
             "ENTERPRISE DEAL!",
             "Fortune 500 urgently needs \(asset.emoji) \(asset.rawValue)!"),

            (.storageUpgrade,
             "STORAGE UPGRADE",
             "Cloud provider offers +25 storage for $2,000!")
        ]

        // Funding round has special logic
        if Double.random(in: 0...1) < 0.15 {
            let amount = Int.random(in: 3...10)
            return MarketEvent(
                id: UUID(),
                type: .fundingRound(asset: asset, amount: amount),
                title: "ACQUIRED STARTUP!",
                message: "Found \(amount) \(asset.emoji) \(asset.rawValue) left behind!"
            )
        }

        let selected = eventTypes.randomElement()!
        return MarketEvent(
            id: UUID(),
            type: selected.0,
            title: selected.1,
            message: selected.2
        )
    }

    func priceModifier(for asset: DataAsset) -> Double {
        switch type {
        case .dataBreach(let affected) where affected == asset:
            return Double.random(in: 0.2...0.5)  // 50-80% drop
        case .complianceDeadline(let affected) where affected == asset:
            return Double.random(in: 2.0...4.0)  // 200-400% spike
        case .marketFlood(let affected) where affected == asset:
            return Double.random(in: 0.5...0.7)  // 30-50% drop
        case .enterpriseDeal(let affected) where affected == asset:
            return 2.0  // Double price
        default:
            return 1.0
        }
    }
}

// MARK: - Auditor Encounter

struct AuditorEncounter: Identifiable {
    let id: UUID
    let severity: Int  // 1-3

    var title: String {
        switch severity {
        case 1: return "Junior Auditor"
        case 2: return "Senior Auditor"
        default: return "Chief Data Officer"
        }
    }

    var emoji: String {
        switch severity {
        case 1: return "👔"
        case 2: return "🕵️"
        default: return "👨‍💼"
        }
    }

    func runSuccessChance(encryptionLevel: Int) -> Double {
        min(0.4 + Double(encryptionLevel) * 0.1, 0.7)
    }

    func fightSuccessChance(encryptionLevel: Int) -> Double {
        guard encryptionLevel > 0 else { return 0 }
        return min(0.3 + Double(encryptionLevel) * 0.2, 0.9)
    }

    var complyPenalty: (cashPercent: Double, inventoryPercent: Double) {
        switch severity {
        case 1: return (0.20, 0.10)
        case 2: return (0.35, 0.20)
        default: return (0.50, 0.30)
        }
    }

    var runFailureDamage: Int {
        switch severity {
        case 1: return 10
        case 2: return 18
        default: return 25
        }
    }

    var fightFailureDamage: Int {
        switch severity {
        case 1: return 20
        case 2: return 30
        default: return 40
        }
    }

    var fightBounty: Int {
        switch severity {
        case 1: return Int.random(in: 1000...2000)
        case 2: return Int.random(in: 2000...3500)
        default: return Int.random(in: 3500...5000)
        }
    }

    static func generate(inventoryValue: Int, encryptionLevel: Int) -> AuditorEncounter? {
        let baseChance = 0.15
        let valueBonus = Double(inventoryValue / 10_000) * 0.03
        let encryptionReduction = Double(encryptionLevel) * 0.02
        let chance = min(max(baseChance + valueBonus - encryptionReduction, 0.05), 0.50)

        guard Double.random(in: 0...1) < chance else { return nil }

        let severity: Int
        let roll = Double.random(in: 0...1)
        if roll < 0.5 {
            severity = 1
        } else if roll < 0.85 {
            severity = 2
        } else {
            severity = 3
        }

        return AuditorEncounter(id: UUID(), severity: severity)
    }
}

enum AuditorAction {
    case comply
    case run
    case fight
}

enum AuditorOutcome: Equatable {
    case complied(cashLost: Int, assetsLost: Int)
    case ranSuccess
    case ranFailed(damage: Int)
    case fightWon(bounty: Int)
    case fightLost(damage: Int)
}

// MARK: - Game State Enum

enum DataWarsGameState: Equatable {
    case menu
    case playing
    case event(MarketEvent)
    case encounter(AuditorEncounter)
    case gameOver(won: Bool, finalScore: Int)

    static func == (lhs: DataWarsGameState, rhs: DataWarsGameState) -> Bool {
        switch (lhs, rhs) {
        case (.menu, .menu): return true
        case (.playing, .playing): return true
        case (.event(let e1), .event(let e2)): return e1.id == e2.id
        case (.encounter(let e1), .encounter(let e2)): return e1.id == e2.id
        case (.gameOver(let w1, let s1), .gameOver(let w2, let s2)): return w1 == w2 && s1 == s2
        default: return false
        }
    }
}

// MARK: - Price Indicator

enum PriceIndicator {
    case high
    case normal
    case low

    var symbol: String {
        switch self {
        case .high: return "▲"
        case .normal: return "●"
        case .low: return "▼"
        }
    }

    // TODO: [Compass] Replace with Compass tokens
    var color: Color {
        switch self {
        case .high: return .dataWarsLoss      // TODO: [Compass] → Color.Compass.coral
        case .normal: return .white.opacity(0.5)  // TODO: [Compass] → Color.Compass.textSecondary
        case .low: return .dataWarsProfit      // TODO: [Compass] → Color.Compass.olive
        }
    }

    static func forPrice(_ price: Int, asset: DataAsset) -> PriceIndicator {
        let avgPrice = asset.basePrice
        let ratio = Double(price) / Double(avgPrice)
        if ratio > 1.15 {
            return .high
        } else if ratio < 0.85 {
            return .low
        } else {
            return .normal
        }
    }
}
