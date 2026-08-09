//
//  GSModels.swift
//  SwiftUI2048
//
//  Sunstone — content model.
//
//  The idea the whole game rests on: the four abilities are simultaneously the
//  puzzle tools and the combat spells. Lifting a boulder out of a path and
//  throwing a rock at an enemy are the same verb, so learning one teaches the
//  other and every ability found is felt in both halves of the game.
//
//  Puzzles are data. An object kind declares its states, which of them block
//  movement, and which ability moves it from one to the next. A new puzzle is a
//  JSON edit; Swift never learns what a boulder is.
//

import Foundation

// MARK: - Abilities

enum GSAbility: String, Codable, CaseIterable, Sendable, Identifiable {
    case lift
    case douse
    case scorch
    case gale

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .lift:   return "Lift"
        case .douse:  return "Douse"
        case .scorch: return "Scorch"
        case .gale:   return "Gale"
        }
    }

    var blurb: String {
        switch self {
        case .lift:   return "Take the weight out of a thing and set it aside."
        case .douse:  return "Call water up through whatever will carry it."
        case .scorch: return "Dry heat, held steady until something gives."
        case .gale:   return "One hard shove of moving air."
        }
    }

    /// Every ability carries a glyph, so a gate is never signalled by colour alone.
    var icon: String {
        switch self {
        case .lift:   return "arrow.up.circle.fill"
        case .douse:  return "drop.fill"
        case .scorch: return "flame.fill"
        case .gale:   return "wind"
        }
    }
}

// MARK: - Puzzle objects

/// One state an object kind can be in.
struct GSObjectState: Codable, Equatable, Sendable {
    /// Whether the player is stopped by it while it is in this state.
    let solid: Bool
    /// Set when the object enters this state — how lighting braziers opens a door.
    let flag: String?
    /// Frame name in the sprite atlas while in this state.
    let sprite: String?
    /// Shown when the player looks at it.
    let describe: String?
}

/// The rules for one kind of thing in the world.
struct GSObjectKind: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let initial: String
    let states: [String: GSObjectState]
    /// `[fromState: [ability: toState]]`.
    let transitions: [String: [String: String]]

    func state(_ name: String?) -> GSObjectState? {
        states[name ?? initial]
    }

    func isSolid(in name: String?) -> Bool {
        state(name)?.solid ?? true
    }

    /// What this ability would do here, or nil if nothing.
    func result(of ability: GSAbility, from name: String?) -> String? {
        transitions[name ?? initial]?[ability.rawValue]
    }

    /// Every ability that does something in this state — used to tell the player
    /// what a thing responds to once they have the ability to try.
    func responders(from name: String?) -> [GSAbility] {
        GSAbility.allCases.filter { result(of: $0, from: name) != nil }
    }
}

// MARK: - Combat

struct GSMove: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    /// nil means a plain attack that costs nothing.
    let ability: GSAbility?
    let power: Int
    /// Ether spent. Zero for a plain attack.
    let cost: Int
    /// Hits every enemy rather than one.
    let sweeps: Bool?
    /// Health restored to one ally instead of damage.
    let heal: Int?
    let blurb: String

    var isSweep: Bool { sweeps ?? false }
    var healing: Int { heal ?? 0 }
}

struct GSFighter: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let blurb: String
    let maxHealth: Int
    let maxEther: Int
    let attack: Int
    let defence: Int
    let speed: Int
    /// Move ids. A party member's whole kit.
    let moves: [String]
    /// Only in the party once this flag is set.
    let requires: String?
    var art: String?
}

struct GSEnemy: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let blurb: String
    let health: Int
    let attack: Int
    let defence: Int
    let speed: Int
    /// Damage from this ability is doubled; from `resists`, halved.
    let weakTo: GSAbility?
    let resists: GSAbility?
    let moves: [String]
    var art: String?
}

struct GSEncounter: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let title: String
    let intro: String
    let enemies: [String]
    /// Set when won, so a fight never repeats.
    let flag: String?
    /// Granted on victory.
    let grants: GSAbility?
    let reward: String?
}

// MARK: - Content

struct GSContent: Codable, Equatable, Sendable {
    let version: Int
    let startMap: String
    let objectKinds: [GSObjectKind]
    let fighters: [GSFighter]
    let enemies: [GSEnemy]
    let moves: [GSMove]
    let encounters: [GSEncounter]
    /// Ending text, keyed by the flag that selects it. Resolved in order.
    let endings: [GSEnding]
    /// Conversations, in the shared tilemap dialogue format.
    var dialogues: [TMDialogue]?

    var allDialogues: [TMDialogue] { dialogues ?? [] }
    func dialogue(_ id: String) -> TMDialogue? { allDialogues.first { $0.id == id } }

    func objectKind(_ id: String) -> GSObjectKind? { objectKinds.first { $0.id == id } }
    func fighter(_ id: String) -> GSFighter? { fighters.first { $0.id == id } }
    func enemy(_ id: String) -> GSEnemy? { enemies.first { $0.id == id } }
    func move(_ id: String) -> GSMove? { moves.first { $0.id == id } }
    func encounter(_ id: String) -> GSEncounter? { encounters.first { $0.id == id } }
}

struct GSEnding: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let title: String
    let text: String
    /// All must hold. Endings are tested in order; the first match wins.
    let requires: [String]
}

// MARK: - Loading

enum GSContentLoader {

    enum LoadError: LocalizedError {
        case missing
        case unreadable(Error)

        var errorDescription: String? {
            switch self {
            case .missing:      return "sunstone_content.json is not in the bundle."
            case .unreadable(let error):
                return "Sunstone content could not be read: \(error.localizedDescription)"
            }
        }
    }

    static func load(contentsOf url: URL) throws -> GSContent {
        do {
            return try JSONDecoder().decode(GSContent.self, from: try Data(contentsOf: url))
        } catch {
            throw LoadError.unreadable(error)
        }
    }

    static func loadBundled(_ bundle: Bundle = TMBundle.current) throws -> GSContent {
        guard let url = bundle.url(forResource: "sunstone_content", withExtension: "json") else {
            throw LoadError.missing
        }
        return try load(contentsOf: url)
    }
}
