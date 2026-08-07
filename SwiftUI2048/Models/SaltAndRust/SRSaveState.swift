//
//  SRSaveState.swift
//  SwiftUI2048
//
//  Salt and Rust — the complete save snapshot. Everything the player has done
//  is here; the runtime holds no hidden state, so a save round-trip is lossless
//  and the whole game is testable from a state value.
//

import Foundation

struct SRSaveState: Codable, Equatable, Sendable {

    /// Bump when the shape changes incompatibly. Saves from an older schema are
    /// discarded rather than half-read — a corrupted three-hour run is worse
    /// than a fresh start.
    static let currentVersion = 2

    static let startingHealth = 20
    static let startingCistern = 100
    static let startingCoin = 12
    static let unspentPointsAtStart = 2
    static let maxSkill = 6

    var version: Int
    var nodeID: String
    var skills: [String: Int]
    var flags: Set<String>
    var inventory: [String]
    var equippedWeapon: String?
    var equippedArmour: String?
    var reputation: [String: Int]
    var coin: Int
    var health: Int
    var maxHealth: Int
    var day: Int
    var cistern: Int
    var unspentPoints: Int
    /// Set once an ending resolves, so the epilogue can be shown on resume.
    var endingID: String?

    init(startNode: String) {
        self.version = SRSaveState.currentVersion
        self.nodeID = startNode
        self.skills = SRSkill.allCases.reduce(into: [:]) { $0[$1.rawValue] = 1 }
        self.flags = []
        self.inventory = []
        self.equippedWeapon = nil
        self.equippedArmour = nil
        self.reputation = SRFaction.allCases.reduce(into: [:]) { $0[$1.rawValue] = 0 }
        self.coin = SRSaveState.startingCoin
        self.health = SRSaveState.startingHealth
        self.maxHealth = SRSaveState.startingHealth
        self.day = 1
        self.cistern = SRSaveState.startingCistern
        self.unspentPoints = SRSaveState.unspentPointsAtStart
        self.endingID = nil
    }

    // MARK: - Queries

    func skill(_ skill: SRSkill) -> Int {
        skills[skill.rawValue] ?? 1
    }

    func standing(with faction: SRFaction) -> Int {
        reputation[faction.rawValue] ?? 0
    }

    func has(item: String) -> Bool {
        inventory.contains(item)
    }

    var isFinished: Bool { endingID != nil }

    /// Deterministic — the same state and condition always agree.
    func satisfies(_ condition: SRCondition) -> Bool {
        switch condition.kind {
        case .flag:
            return flags.contains(condition.key)
        case .notFlag:
            return !flags.contains(condition.key)
        case .skill:
            guard let skill = SRSkill(rawValue: condition.key) else { return false }
            return self.skill(skill) >= (condition.value ?? 0)
        case .item:
            return has(item: condition.key)
        case .notItem:
            return !has(item: condition.key)
        case .coin:
            return coin >= (condition.value ?? 0)
        case .reputation:
            return (reputation[condition.key] ?? 0) >= (condition.value ?? 0)
        case .repBelow:
            return (reputation[condition.key] ?? 0) < (condition.value ?? 0)
        case .cisternBelow:
            return cistern < (condition.value ?? 0)
        }
    }

    func satisfies(_ conditions: [SRCondition]) -> Bool {
        conditions.allSatisfy { satisfies($0) }
    }

    var isDead: Bool { health <= 0 }

    // MARK: - Mutation

    /// Effects that the world state alone cannot resolve — starting a fight,
    /// ending the game — are reported back to the runtime rather than applied.
    enum Deferred: Equatable {
        case combat(String)
        case ending(String)
    }

    @discardableResult
    mutating func apply(_ effect: SREffect) -> Deferred? {
        switch effect.kind {
        case .setFlag:
            flags.insert(effect.key)
        case .clearFlag:
            flags.remove(effect.key)
        case .giveItem:
            if !inventory.contains(effect.key) {
                inventory.append(effect.key)
            }
        case .takeItem:
            inventory.removeAll { $0 == effect.key }
            if equippedWeapon == effect.key { equippedWeapon = nil }
            if equippedArmour == effect.key { equippedArmour = nil }
        case .skillUp:
            guard let skill = SRSkill(rawValue: effect.key) else { return nil }
            let raised = self.skill(skill) + (effect.value ?? 1)
            skills[skill.rawValue] = min(raised, SRSaveState.maxSkill)
        case .heal:
            health = min(health + (effect.value ?? 0), maxHealth)
        case .damage:
            health = max(health - (effect.value ?? 0), 0)
        case .advanceDay:
            advanceDays(effect.value ?? 1)
        case .travel:
            nodeID = effect.key
        case .coin:
            coin = max(coin + (effect.value ?? 0), 0)
        case .reputation:
            reputation[effect.key] = (reputation[effect.key] ?? 0) + (effect.value ?? 0)
        case .combat:
            return .combat(effect.key)
        case .ending:
            return .ending(effect.key)
        }
        return nil
    }

    @discardableResult
    mutating func apply(_ effects: [SREffect]) -> [Deferred] {
        var deferred: [Deferred] = []
        for effect in effects {
            if let result = apply(effect) {
                deferred.append(result)
            }
        }
        return deferred
    }

    /// Time passes and the cistern keeps falling. Not a fail timer — it decides
    /// which endings are still reachable.
    mutating func advanceDays(_ count: Int) {
        guard count > 0 else { return }
        day += count
        cistern = max(cistern - count, 0)
    }

    mutating func spendPoint(on skill: SRSkill) {
        guard unspentPoints > 0, self.skill(skill) < SRSaveState.maxSkill else { return }
        unspentPoints -= 1
        skills[skill.rawValue] = self.skill(skill) + 1
    }

    // MARK: - Equipment

    mutating func equip(_ item: SRItem) {
        guard has(item: item.id) else { return }
        switch item.kind {
        case .weapon: equippedWeapon = item.id
        case .armour: equippedArmour = item.id
        default: break
        }
    }

    mutating func unequip(_ item: SRItem) {
        if equippedWeapon == item.id { equippedWeapon = nil }
        if equippedArmour == item.id { equippedArmour = nil }
    }
}
