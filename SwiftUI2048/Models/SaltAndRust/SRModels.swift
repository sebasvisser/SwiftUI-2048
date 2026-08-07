//
//  SRModels.swift
//  SwiftUI2048
//
//  Salt and Rust — content model. Everything the game says or offers lives in
//  JSON and decodes into these types, so tuning content never means editing
//  Swift. See docs/salt-and-rust.md.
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

// MARK: - Conditions

/// A requirement on world state. Deterministic: no dice anywhere in the game.
struct SRCondition: Codable, Equatable, Sendable {

    enum Kind: String, Codable, Sendable {
        case flag       // key is set
        case notFlag    // key is not set
        case skill      // skills[key] >= value
        case item       // inventory contains key
        case notItem    // inventory does not contain key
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
            return "Requires \(key)"
        case .flag, .notFlag, .notItem:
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
        case travel     // move to a node, ending the conversation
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

// MARK: - World

struct SRExit: Codable, Equatable, Sendable, Identifiable {
    let to: String
    let label: String
    /// Hidden entirely until these hold — this is how knowledge opens the map.
    let requires: [SRCondition]?

    var id: String { to + label }
    var requirements: [SRCondition] { requires ?? [] }
}

struct SRNPC: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let blurb: String
    let icon: String
    let dialogue: String
}

struct SRNode: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let area: String
    let body: String
    let icon: String
    let npcs: [String]?
    let exits: [SRExit]?

    var npcIDs: [String] { npcs ?? [] }
    var allExits: [SRExit] { exits ?? [] }
}

// MARK: - Content bundle

struct SRContent: Codable, Equatable, Sendable {
    let version: Int
    let startNode: String
    let nodes: [SRNode]
    let npcs: [SRNPC]
    let dialogues: [SRDialogue]

    func node(_ id: String) -> SRNode? { nodes.first { $0.id == id } }
    func npc(_ id: String) -> SRNPC? { npcs.first { $0.id == id } }
    func dialogue(_ id: String) -> SRDialogue? { dialogues.first { $0.id == id } }
}
