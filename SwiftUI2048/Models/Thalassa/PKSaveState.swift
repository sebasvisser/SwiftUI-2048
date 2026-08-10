//
//  PKSaveState.swift
//  SwiftUI2048
//
//  Thalassa — everything a run is.
//
//  As in Salt and Rust, the whole run lives in one Codable value and the runtime
//  holds nothing hidden. Autosave is then just writing what we already have, and
//  a save round-trip is lossless by construction rather than by discipline.
//

import Foundation

// MARK: - A creature you own

/// Stats are derived from the species and the level rather than stored, so
/// rebalancing a species in JSON immediately affects creatures already caught.
/// Only what is genuinely per-creature is persisted.
struct PKCreature: Codable, Equatable, Sendable, Identifiable {

    let id: UUID
    /// Mutable because evolution rewrites it in place, which is what keeps a
    /// creature's identity, nickname and experience across the change.
    var species: String
    var level: Int
    var experience: Int
    /// Current health. Maximum is derived.
    var health: Int
    /// Remaining uses per move id.
    var moveUses: [String: Int]
    /// A caught creature can be renamed; nil means use the species name.
    var nickname: String?

    init(id: UUID = UUID(), species: String, level: Int,
         experience: Int = 0, health: Int? = nil,
         moveUses: [String: Int] = [:], nickname: String? = nil) {
        self.id = id
        self.species = species
        self.level = level
        self.experience = experience
        self.health = health ?? 0
        self.moveUses = moveUses
        self.nickname = nickname
    }

    var isFainted: Bool { health <= 0 }

    // MARK: Derived stats

    /// Linear growth from the base. Chosen over an exponential curve because it
    /// keeps a level-30 creature roughly three times a level-10 one, which is a
    /// span a small game can actually balance.
    static func stat(base: Int, level: Int) -> Int {
        base + (base * level) / 25
    }

    func maxHealth(_ species: PKSpecies) -> Int {
        PKCreature.stat(base: species.baseHP, level: level) + level + 8
    }

    func attack(_ species: PKSpecies) -> Int {
        PKCreature.stat(base: species.baseAttack, level: level)
    }

    func defence(_ species: PKSpecies) -> Int {
        PKCreature.stat(base: species.baseDefence, level: level)
    }

    func speed(_ species: PKSpecies) -> Int {
        PKCreature.stat(base: species.baseSpeed, level: level)
    }

    func displayName(_ species: PKSpecies) -> String {
        nickname ?? species.name
    }

    /// Total experience needed to reach a level. Cubic, so later levels cost
    /// meaningfully more without the numbers becoming absurd.
    static func experienceForLevel(_ level: Int) -> Int {
        guard level > 1 else { return 0 }
        return level * level * level / 2
    }

    var experienceToNextLevel: Int {
        max(0, PKCreature.experienceForLevel(level + 1) - experience)
    }

    // MARK: Construction

    /// A fresh creature at full health with full move uses.
    static func fresh(_ species: PKSpecies, level: Int, content: PKContent,
                      id: UUID = UUID()) -> PKCreature {
        var creature = PKCreature(id: id, species: species.id, level: level,
                                  experience: PKCreature.experienceForLevel(level))
        creature.health = creature.maxHealth(species)
        creature.moveUses = Dictionary(uniqueKeysWithValues:
            species.movesKnown(atLevel: level).compactMap { moveID in
                content.move(moveID).map { (moveID, $0.uses) }
            })
        return creature
    }

    mutating func restore(_ species: PKSpecies, content: PKContent) {
        health = maxHealth(species)
        for moveID in species.movesKnown(atLevel: level) {
            moveUses[moveID] = content.move(moveID)?.uses ?? 0
        }
    }
}

// MARK: - The run

struct PKSaveState: Codable, Equatable, Sendable {

    /// Bumped when the shape changes. An older save is discarded rather than
    /// guessed at — a half-migrated run is worse than a fresh one. Version 2 is
    /// the Voyage: the run stands on an island instead of a tile.
    static let currentVersion = 2
    var version: Int = PKSaveState.currentVersion

    /// Where the boat is docked. Mid-crossing is never saved: a save during a
    /// sail records the departure island, and the crossing is simply not taken.
    var islandID: String

    /// Islands the player has docked at. The chart draws the rest as outlines.
    var discovered: Set<String>

    var party: [PKCreature]
    var box: [PKCreature]

    var inventory: [String: Int]
    var coin: Int
    var flags: Set<String>

    /// Species ids ever owned — the record the scoreboard reports.
    var seen: Set<String>
    var caught: Set<String>

    /// Crossings sailed. Kept under its old name; the scoreboard reads it.
    var steps: Int
    var battlesWon: Int

    /// Crossings of the deep waters — the odometer the Pale One reads.
    var deepCrossings: Int = 0

    /// How often each one-shot sea event has fired. Fallout 2's per-entry
    /// counter, persisted: a legend spent is spent.
    var seaEventsSpent: [String: Int] = [:]

    /// Fixed at the start of the run so a save resumes the same stream of luck
    /// rather than rerolling it on load.
    var seed: UInt64

    /// Hand-written so fields added later decode as their defaults instead of
    /// discarding every save that predates them. Encoding stays synthesized.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        version = try c.decode(Int.self, forKey: .version)
        islandID = try c.decode(String.self, forKey: .islandID)
        discovered = try c.decode(Set<String>.self, forKey: .discovered)
        party = try c.decode([PKCreature].self, forKey: .party)
        box = try c.decode([PKCreature].self, forKey: .box)
        inventory = try c.decode([String: Int].self, forKey: .inventory)
        coin = try c.decode(Int.self, forKey: .coin)
        flags = try c.decode(Set<String>.self, forKey: .flags)
        seen = try c.decode(Set<String>.self, forKey: .seen)
        caught = try c.decode(Set<String>.self, forKey: .caught)
        steps = try c.decode(Int.self, forKey: .steps)
        battlesWon = try c.decode(Int.self, forKey: .battlesWon)
        deepCrossings = try c.decodeIfPresent(Int.self, forKey: .deepCrossings) ?? 0
        seaEventsSpent = try c.decodeIfPresent([String: Int].self, forKey: .seaEventsSpent) ?? [:]
        seed = try c.decode(UInt64.self, forKey: .seed)
    }

    init(startIsland: String, seed: UInt64) {
        self.islandID = startIsland
        self.discovered = [startIsland]
        self.party = []
        self.box = []
        self.inventory = [:]
        self.coin = 0
        self.flags = []
        self.seen = []
        self.caught = []
        self.steps = 0
        self.battlesWon = 0
        self.seed = seed
    }

    /// The first creature that can still fight.
    var leadIndex: Int? {
        party.firstIndex { !$0.isFainted }
    }

    var isWipedOut: Bool {
        !party.isEmpty && party.allSatisfy(\.isFainted)
    }

    func itemCount(_ id: String) -> Int { inventory[id] ?? 0 }

    mutating func give(_ id: String, _ count: Int = 1) {
        inventory[id, default: 0] += count
    }

    @discardableResult
    mutating func take(_ id: String, _ count: Int = 1) -> Bool {
        guard itemCount(id) >= count else { return false }
        inventory[id]! -= count
        if inventory[id]! <= 0 { inventory[id] = nil }
        return true
    }

    /// Party is capped; the overflow goes to the box rather than being lost.
    static let partyLimit = 6

    mutating func add(_ creature: PKCreature) {
        caught.insert(creature.species)
        seen.insert(creature.species)
        if party.count < PKSaveState.partyLimit {
            party.append(creature)
        } else {
            box.append(creature)
        }
    }
}
