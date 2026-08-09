//
//  PKModels.swift
//  SwiftUI2048
//
//  Thalassa — content model.
//
//  Species, moves, the type chart, trainers and encounter tables all decode
//  from Resources/thalassa_content.json. Rebalancing a creature or retuning the
//  type chart is a JSON edit, never a recompile.
//
//  Unlike Salt and Rust this game has randomness, because the genre is built on
//  it — damage variance, capture rolls, which creature appears. All of it comes
//  from an injected `TMRandomSource`, so a seeded test sees an exact number.
//

import Foundation

// MARK: - Types

enum PKType: String, Codable, CaseIterable, Sendable, Identifiable {
    case sea
    case stone
    case grove
    case ember
    case wind
    case salt

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sea:   return "Sea"
        case .stone: return "Stone"
        case .grove: return "Grove"
        case .ember: return "Ember"
        case .wind:  return "Wind"
        case .salt:  return "Salt"
        }
    }

    /// Every type carries a glyph as well as a colour, because effectiveness is
    /// the sort of state that must never be signalled by colour alone.
    var icon: String {
        switch self {
        case .sea:   return "water.waves"
        case .stone: return "mountain.2.fill"
        case .grove: return "leaf.fill"
        case .ember: return "flame.fill"
        case .wind:  return "wind"
        case .salt:  return "diamond.fill"
        }
    }
}

/// Multipliers as hundredths, so the chart is exact integers in JSON and no
/// floating-point comparison ever decides a battle.
struct PKTypeChart: Codable, Equatable, Sendable {

    /// `[attacker: [defender: percent]]`. Absent means 100.
    let multipliers: [String: [String: Int]]

    static let neutral = 100

    func percent(attacker: PKType, defender: PKType) -> Int {
        multipliers[attacker.rawValue]?[defender.rawValue] ?? PKTypeChart.neutral
    }

    /// Combined multiplier against a creature that may have two types.
    func percent(attacker: PKType, defenders: [PKType]) -> Int {
        defenders.reduce(100) { running, defender in
            running * percent(attacker: attacker, defender: defender) / 100
        }
    }

    static func label(for percent: Int) -> String? {
        switch percent {
        case 0:        return "No effect"
        case 1..<100:  return "Not very effective"
        case 101...:   return "Super effective"
        default:       return nil
        }
    }
}

// MARK: - Moves

struct PKMove: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let type: PKType
    /// Zero means the move does no damage and exists for its effect.
    let power: Int
    let accuracy: Int
    /// Uses per rest. The resource that stops one move solving everything.
    let uses: Int
    let blurb: String
    /// Flat change to the target's attack or defence, as a percentage.
    let effect: PKMoveEffect?
}

struct PKMoveEffect: Codable, Equatable, Sendable {

    enum Kind: String, Codable, Sendable {
        case lowerAttack
        case lowerDefence
        case raiseAttack
        case raiseDefence
        case heal
    }

    let kind: Kind
    let amount: Int
}

// MARK: - Species

struct PKSpecies: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let types: [PKType]
    let blurb: String

    let baseHP: Int
    let baseAttack: Int
    let baseDefence: Int
    let baseSpeed: Int

    /// Higher is easier to catch.
    let catchRate: Int
    /// Move ids, learned in order as the creature levels.
    let moves: [PKLearnable]

    let evolvesTo: String?
    let evolvesAt: Int?

    /// Sprite frame name in the creatures atlas.
    var art: String?

    var primaryType: PKType { types.first ?? .sea }

    func movesKnown(atLevel level: Int) -> [String] {
        // The last four learned, so a creature is never carrying only its
        // starting move at level thirty.
        moves.filter { $0.level <= level }.suffix(4).map(\.move)
    }
}

struct PKLearnable: Codable, Equatable, Sendable {
    let move: String
    let level: Int
}

// MARK: - Encounters and trainers

struct PKEncounterTable: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let entries: [PKEncounterEntry]
    let minLevel: Int
    let maxLevel: Int
    /// A place-name and a line of atmosphere, shown as the fight begins. The
    /// writer delivered these unasked and they were too good to drop — a wild
    /// battle opening with "The grass moves against the wind." is the texture
    /// the game was missing. Optional, so old content still decodes.
    var title: String?
    var intro: String?
}

struct PKEncounterEntry: Codable, Equatable, Sendable {
    let species: String
    /// Relative weight, not a percentage — the table need not sum to anything.
    let weight: Int
}

struct PKTrainerMember: Codable, Equatable, Sendable {
    let species: String
    let level: Int
}

struct PKTrainer: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let blurb: String
    let team: [PKTrainerMember]
    /// Shown before and after the fight.
    let intro: String
    let defeat: String
    /// Set when beaten, so the world can react and the fight never repeats.
    let flag: String
    let reward: Int
    var art: String?
}

// MARK: - Items

struct PKItem: Codable, Equatable, Sendable, Identifiable {

    enum Kind: String, Codable, Sendable {
        case snare       // capture
        case potion      // healing
        case key
    }

    let id: String
    let name: String
    let kind: Kind
    let blurb: String
    let price: Int
    /// Capture bonus for a snare, health restored for a potion.
    let power: Int
    let icon: String
}

// MARK: - Content bundle

struct PKContent: Codable, Equatable, Sendable {
    let version: Int
    let startMap: String
    let typeChart: PKTypeChart
    let species: [PKSpecies]
    let moves: [PKMove]
    let items: [PKItem]
    let encounters: [PKEncounterTable]
    let trainers: [PKTrainer]
    /// Species offered at the start.
    let starters: [String]
    /// Conversations, in the shared tilemap dialogue format. Optional so the
    /// content that shipped before anyone could talk still decodes.
    var dialogues: [TMDialogue]?

    var allDialogues: [TMDialogue] { dialogues ?? [] }
    func dialogue(_ id: String) -> TMDialogue? { allDialogues.first { $0.id == id } }

    func species(_ id: String) -> PKSpecies? { species.first { $0.id == id } }
    func move(_ id: String) -> PKMove? { moves.first { $0.id == id } }
    func item(_ id: String) -> PKItem? { items.first { $0.id == id } }
    func encounterTable(_ id: String) -> PKEncounterTable? { encounters.first { $0.id == id } }
    func trainer(_ id: String) -> PKTrainer? { trainers.first { $0.id == id } }
}

// MARK: - Loading

enum PKContentLoader {

    enum LoadError: LocalizedError {
        case missing
        case unreadable(Error)

        var errorDescription: String? {
            switch self {
            case .missing:
                return "thalassa_content.json is not in the bundle."
            case .unreadable(let error):
                return "Thalassa content could not be read: \(error.localizedDescription)"
            }
        }
    }

    static func load(contentsOf url: URL) throws -> PKContent {
        do {
            return try JSONDecoder().decode(PKContent.self, from: try Data(contentsOf: url))
        } catch {
            throw LoadError.unreadable(error)
        }
    }

    static func loadBundled(_ bundle: Bundle = TMBundle.current) throws -> PKContent {
        guard let url = bundle.url(forResource: "thalassa_content", withExtension: "json") else {
            throw LoadError.missing
        }
        return try load(contentsOf: url)
    }
}
