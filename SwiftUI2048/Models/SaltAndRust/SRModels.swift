//
//  SRModels.swift
//  SwiftUI2048
//
//  Salt and Rust — content model. Everything the game says or offers lives in
//  JSON and decodes into these types, so tuning content never means editing
//  Swift. See docs/salt-and-rust.md.
//
//  Nothing in this game is random. Every check, every blow struck in combat,
//  every ending is a pure function of state, which makes the whole thing
//  testable and makes a player's build — not their luck — the thing that
//  decides outcomes.
//

import Foundation

// MARK: - Skills

enum SRSkill: String, Codable, CaseIterable, Sendable, Identifiable {
    case nerve
    case tongue
    case craft
    case lore

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .nerve:  return "NERVE"
        case .tongue: return "TONGUE"
        case .craft:  return "CRAFT"
        case .lore:   return "LORE"
        }
    }

    var blurb: String {
        switch self {
        case .nerve:  return "Intimidation, resolve, forcing what will not open."
        case .tongue: return "Persuasion, lies, the price of a favour."
        case .craft:  return "Machines, locks, wiring, repair."
        case .lore:   return "History, medicine, the old world's paper."
        }
    }

    var icon: String {
        switch self {
        case .nerve:  return "flame"
        case .tongue: return "bubble.left.and.bubble.right"
        case .craft:  return "wrench.and.screwdriver"
        case .lore:   return "book.closed"
        }
    }
}

// MARK: - Factions

enum SRFaction: String, Codable, CaseIterable, Sendable, Identifiable {
    case harbour
    case grove
    case divers

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .harbour: return "The Harbour"
        case .grove:   return "The Grove"
        case .divers:  return "The Divers"
        }
    }

    var icon: String {
        switch self {
        case .harbour: return "building.columns"
        case .grove:   return "leaf"
        case .divers:  return "water.waves"
        }
    }
}

// MARK: - Conditions

/// A requirement on world state. Deterministic: no dice anywhere in the game.
struct SRCondition: Codable, Equatable, Sendable {

    enum Kind: String, Codable, Sendable {
        case flag        // key is set
        case notFlag     // key is not set
        case skill       // skills[key] >= value
        case item        // inventory contains key
        case notItem     // inventory does not contain key
        case coin        // coin >= value
        case reputation  // reputation[key] >= value
        case repBelow    // reputation[key] < value
        case cisternBelow // cistern < value
    }

    let kind: Kind
    let key: String
    let value: Int?

    /// Human-readable requirement, shown on locked options so the player can
    /// see what a different build would have opened.
    var label: String? {
        switch kind {
        case .skill:
            let skill = SRSkill(rawValue: key)?.displayName ?? key.uppercased()
            return "\(skill) \(value ?? 0)"
        case .item:
            return "Requires an item"
        case .coin:
            return "\(value ?? 0) coin"
        case .reputation:
            let faction = SRFaction(rawValue: key)?.displayName ?? key
            return "Standing with \(faction)"
        case .flag, .notFlag, .notItem, .repBelow, .cisternBelow:
            return nil
        }
    }
}

// MARK: - Effects

/// A change to world state produced by taking an option.
struct SREffect: Codable, Equatable, Sendable {

    enum Kind: String, Codable, Sendable {
        case setFlag
        case clearFlag
        case giveItem
        case takeItem
        case skillUp
        case heal
        case damage
        case advanceDay
        case travel      // move to a node, ending the conversation
        case coin        // value may be negative
        case reputation  // key is a faction, value the delta
        case combat      // key is an encounter id
        case ending      // key is an ending id, or "" to resolve from state
    }

    let kind: Kind
    let key: String
    let value: Int?
}

// MARK: - Dialogue

struct SROption: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let text: String
    /// All requirements must hold for the option to be selectable.
    let requires: [SRCondition]?
    let effects: [SREffect]?
    /// Next line; nil ends the conversation.
    let next: String?

    var requirements: [SRCondition] { requires ?? [] }
    var appliedEffects: [SREffect] { effects ?? [] }
}

struct SRLine: Codable, Equatable, Sendable, Identifiable {
    let id: String
    /// nil speaker means narration rather than a character speaking.
    let speaker: String?
    let text: String
    let options: [SROption]
}

struct SRDialogue: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let entry: String
    let lines: [SRLine]

    func line(_ lineID: String) -> SRLine? {
        lines.first { $0.id == lineID }
    }
}

// MARK: - Items

struct SRItem: Codable, Equatable, Sendable, Identifiable {

    enum Kind: String, Codable, Sendable {
        case keyItem
        case weapon
        case armour
        case consumable
        case trade
    }

    let id: String
    let name: String
    let blurb: String
    let icon: String
    /// Painted artwork, resolved by `SRArtCatalog`. Sits alongside `icon` rather
    /// than replacing it, so the game still runs with no art bundled at all.
    var art: String?
    let kind: Kind
    /// Barter price. Absent means it cannot be sold.
    let value: Int?
    /// Weapon damage or armour soak.
    let power: Int?
    /// Health restored when used.
    let heal: Int?

    var price: Int { value ?? 0 }
    var strength: Int { power ?? 0 }
    var healing: Int { heal ?? 0 }
    var isEquippable: Bool { kind == .weapon || kind == .armour }
}

// MARK: - Quests

struct SRQuestStage: Codable, Equatable, Sendable, Identifiable {
    /// The stage becomes the journal entry once this flag is set.
    let flag: String
    let text: String
    /// A stage that closes the quest out.
    let completes: Bool?

    var id: String { flag }
    var isFinal: Bool { completes ?? false }
}

struct SRQuest: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let title: String
    let summary: String
    /// Ordered; the furthest stage whose flag is set is the one shown.
    let stages: [SRQuestStage]
}

// MARK: - Combat

struct SREnemy: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let icon: String
    var art: String?
    let health: Int
    let damage: Int
    let armour: Int?
    let blurb: String

    var soak: Int { armour ?? 0 }
}

struct SREncounterSpawn: Codable, Equatable, Sendable {
    let enemy: String
    let col: Int
    let row: Int
}

struct SREncounter: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let title: String
    let intro: String
    let spawns: [SREncounterSpawn]
    let onVictory: [SREffect]?
    let onDefeat: [SREffect]?
    /// Whether the player may walk away before the first blow.
    let canFlee: Bool?

    var victoryEffects: [SREffect] { onVictory ?? [] }
    var defeatEffects: [SREffect] { onDefeat ?? [] }
    var fleeable: Bool { canFlee ?? true }
}

// MARK: - Endings

struct SREpilogue: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let text: String
    let requires: [SRCondition]?

    var requirements: [SRCondition] { requires ?? [] }
}

struct SREnding: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let title: String
    let text: String
    /// Endings are tested in order; the first whose requirements hold wins.
    let requires: [SRCondition]?
    let epilogues: [SREpilogue]?

    var requirements: [SRCondition] { requires ?? [] }
    var allEpilogues: [SREpilogue] { epilogues ?? [] }
}

// MARK: - World

struct SRExit: Codable, Equatable, Sendable, Identifiable {
    let to: String
    let label: String
    /// Hidden entirely until these hold — this is how knowledge opens the map.
    let requires: [SRCondition]?

    var id: String { to + label }
    var requirements: [SRCondition] { requires ?? [] }
}

/// Something to do in a place that is not a person: search a room, force a
/// door, read a plaque.
struct SRAction: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let label: String
    let icon: String?
    let requires: [SRCondition]?
    let effects: [SREffect]?
    /// Opens a scene rather than resolving silently.
    let dialogue: String?
    /// Hide the action once this flag is set (a room only searched once).
    let hiddenWhenFlag: String?

    var requirements: [SRCondition] { requires ?? [] }
    var appliedEffects: [SREffect] { effects ?? [] }
    var symbol: String { icon ?? "hand.tap" }
}

struct SRNPC: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let blurb: String
    let icon: String
    var art: String?
    let dialogue: String
    /// Items this character will barter, if any.
    let shop: [String]?
    /// Only present while these hold.
    let requires: [SRCondition]?

    var stock: [String] { shop ?? [] }
    var requirements: [SRCondition] { requires ?? [] }
}

struct SRNode: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let area: String
    let body: String
    let icon: String
    var art: String?
    let npcs: [String]?
    let exits: [SRExit]?
    let actions: [SRAction]?
    /// Extra prose shown only when a condition holds — how a place changes
    /// as the story moves through it.
    let notes: [SRNote]?

    var npcIDs: [String] { npcs ?? [] }
    var allExits: [SRExit] { exits ?? [] }
    var allActions: [SRAction] { actions ?? [] }
    var allNotes: [SRNote] { notes ?? [] }
}

struct SRNote: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let text: String
    let requires: [SRCondition]?

    var requirements: [SRCondition] { requires ?? [] }
}

// MARK: - Content bundle

struct SRContent: Codable, Equatable, Sendable {
    let version: Int
    let startNode: String
    let nodes: [SRNode]
    let npcs: [SRNPC]
    let dialogues: [SRDialogue]
    let items: [SRItem]?
    let quests: [SRQuest]?
    let enemies: [SREnemy]?
    let encounters: [SREncounter]?
    let endings: [SREnding]?

    var allItems: [SRItem] { items ?? [] }
    var allQuests: [SRQuest] { quests ?? [] }
    var allEnemies: [SREnemy] { enemies ?? [] }
    var allEncounters: [SREncounter] { encounters ?? [] }
    var allEndings: [SREnding] { endings ?? [] }

    func node(_ id: String) -> SRNode? { nodes.first { $0.id == id } }
    func npc(_ id: String) -> SRNPC? { npcs.first { $0.id == id } }
    func dialogue(_ id: String) -> SRDialogue? { dialogues.first { $0.id == id } }
    func item(_ id: String) -> SRItem? { allItems.first { $0.id == id } }
    func quest(_ id: String) -> SRQuest? { allQuests.first { $0.id == id } }
    func enemy(_ id: String) -> SREnemy? { allEnemies.first { $0.id == id } }
    func encounter(_ id: String) -> SREncounter? { allEncounters.first { $0.id == id } }
    func ending(_ id: String) -> SREnding? { allEndings.first { $0.id == id } }
}
