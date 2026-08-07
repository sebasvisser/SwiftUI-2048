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
    static let currentVersion = 1

    static let startingHealth = 20
    static let startingCistern = 100
    static let unspentPointsAtStart = 2
    static let maxSkill = 6

    var version: Int
    var nodeID: String
    var skills: [String: Int]
    var flags: Set<String>
    var inventory: [String]
    var health: Int
    var maxHealth: Int
    var day: Int
    var cistern: Int
    var unspentPoints: Int

    init(startNode: String) {
        self.version = SRSaveState.currentVersion
        self.nodeID = startNode
        self.skills = SRSkill.allCases.reduce(into: [:]) { $0[$1.rawValue] = 1 }
        self.flags = []
        self.inventory = []
        self.health = SRSaveState.startingHealth
        self.maxHealth = SRSaveState.startingHealth
        self.day = 1
        self.cistern = SRSaveState.startingCistern
        self.unspentPoints = SRSaveState.unspentPointsAtStart
    }

    // MARK: - Queries

    func skill(_ skill: SRSkill) -> Int {
        skills[skill.rawValue] ?? 1
    }

    func has(item: String) -> Bool {
        inventory.contains(item)
    }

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
        }
    }

    func satisfies(_ conditions: [SRCondition]) -> Bool {
        conditions.allSatisfy { satisfies($0) }
    }

    var isDead: Bool { health <= 0 }

    // MARK: - Mutation

    mutating func apply(_ effect: SREffect) {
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
        case .skillUp:
            guard let skill = SRSkill(rawValue: effect.key) else { return }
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
        }
    }

    mutating func apply(_ effects: [SREffect]) {
        for effect in effects {
            apply(effect)
        }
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
}
