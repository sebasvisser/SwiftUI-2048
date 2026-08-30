//
//  KRModels.swift
//  SwiftUI2048
//
//  Kingsreach — content model.
//
//  Everything with a number in it lives in `kingsreach_content.json`: the
//  creature rosters, the building tree, the terrain costs, the spells. Swift
//  knows the *shape* of a faction and never the contents of one, so rebalancing
//  a tier-7 or adding the fifth faction is a JSON edit, not a recompile.
//
//  The shape itself — seven tiers to a faction with an upgrade apiece, four
//  primary skills, a hall chain that pays and a fort chain that defends — is the
//  classic Heroes structure. The names and the numbers are this game's own.
//

import Foundation

// MARK: - Resources

/// The seven-resource economy: one currency, two common, four rare.
enum KRResource: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case gold, timber, ore, quicksilver, brimstone, crystal, gems

    var id: String { rawValue }

    var isRare: Bool {
        switch self {
        case .gold, .timber, .ore: return false
        case .quicksilver, .brimstone, .crystal, .gems: return true
        }
    }

    var displayName: String {
        switch self {
        case .gold:        return "Gold"
        case .timber:      return "Timber"
        case .ore:         return "Ore"
        case .quicksilver: return "Quicksilver"
        case .brimstone:   return "Brimstone"
        case .crystal:     return "Crystal"
        case .gems:        return "Gems"
        }
    }

    /// Every resource carries a glyph as well as a colour — a purse read at a
    /// glance must not depend on telling plum from coral.
    var icon: String {
        switch self {
        case .gold:        return "centsign.circle.fill"
        case .timber:      return "tree.fill"
        case .ore:         return "cube.fill"
        case .quicksilver: return "drop.fill"
        case .brimstone:   return "flame.fill"
        case .crystal:     return "diamond.fill"
        case .gems:        return "sparkles"
        }
    }
}

/// A purse. Addition and subtraction are total, so callers never deal in
/// optionals for a resource that simply is not held.
struct KRPurse: Codable, Hashable, Sendable {
    private var amounts: [KRResource: Int]

    init(_ amounts: [KRResource: Int] = [:]) {
        self.amounts = amounts.filter { $0.value != 0 }
    }

    subscript(resource: KRResource) -> Int {
        get { amounts[resource] ?? 0 }
        set {
            if newValue == 0 { amounts.removeValue(forKey: resource) }
            else { amounts[resource] = newValue }
        }
    }

    var isEmpty: Bool { amounts.isEmpty }

    /// Non-zero holdings in a stable order, for display.
    var entries: [(resource: KRResource, amount: Int)] {
        KRResource.allCases.compactMap { r in
            let value = self[r]
            return value == 0 ? nil : (r, value)
        }
    }

    func canAfford(_ cost: KRPurse) -> Bool {
        KRResource.allCases.allSatisfy { self[$0] >= cost[$0] }
    }

    static func + (lhs: Self, rhs: Self) -> Self {
        var out = lhs
        for r in KRResource.allCases where rhs[r] != 0 { out[r] += rhs[r] }
        return out
    }

    static func - (lhs: Self, rhs: Self) -> Self {
        var out = lhs
        for r in KRResource.allCases where rhs[r] != 0 { out[r] -= rhs[r] }
        return out
    }

    static func * (lhs: Self, times: Int) -> Self {
        var out = Self()
        for r in KRResource.allCases where lhs[r] != 0 { out[r] = lhs[r] * times }
        return out
    }

    static func gold(_ amount: Int) -> Self { .init([.gold: amount]) }
}

// MARK: - Terrain

struct KRTerrain: Codable, Hashable, Sendable, Identifiable {
    let id: String
    let name: String
    /// Movement points to enter, in hundredths — grass is 100.
    let cost: Int
    let passable: Bool
    let water: Bool
}

// MARK: - Creatures

/// A rule a creature carries into battle. Unknown values decode rather than
/// throw, so content can name a trait before Swift implements it.
enum KRTrait: String, Codable, Hashable, Sendable {
    case ranged, flying, charge, shieldwall, doubleStrike, noRetaliation
    case undead, drain, raise, regrowth, entangle, scorch, breath, blessing, pack
    case unknown

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = Self(rawValue: raw) ?? .unknown
    }
}

struct KRCreature: Codable, Hashable, Sendable, Identifiable {
    let id: String
    let name: String
    let faction: String
    let tier: Int
    let upgraded: Bool
    let attack: Int
    let defence: Int
    /// Exactly two entries: low and high.
    let damage: [Int]
    let hitPoints: Int
    let speed: Int
    /// Per week, before fort bonuses.
    let growth: Int
    let cost: KRPurse
    let traits: [KRTrait]

    var damageLow: Int { damage.first ?? 1 }
    var damageHigh: Int { damage.last ?? 1 }

    func has(_ trait: KRTrait) -> Bool { traits.contains(trait) }

    var isRanged: Bool { has(.ranged) }
    var isFlying: Bool { has(.flying) }

    /// Rough worth of one creature, used to price wandering bands and to let the
    /// AI compare two armies without simulating a battle.
    var power: Int {
        let avgDamage = (damageLow + damageHigh) / 2
        return max(1, (attack + defence) * avgDamage * hitPoints / 20)
    }
}

// MARK: - Factions

struct KRFaction: Codable, Hashable, Sendable, Identifiable {
    let id: String
    let name: String
    let blurb: String
    /// A Compass token name, resolved in the view layer.
    let accent: String
    let terrain: String
    let rare: KRResource
    let heroTitles: [String]
}

// MARK: - Buildings

struct KRBuilding: Codable, Hashable, Sendable, Identifiable {
    let id: String
    let name: String
    let chain: String
    let step: Int
    let requires: [String]
    let cost: KRPurse
    let income: Int
    let icon: String
    let blurb: String
    let spellLevel: Int?
    let dwellingTier: Int?
    let upgraded: Bool?

    var isDwelling: Bool { dwellingTier != nil }
}

// MARK: - Skills and spells

struct KRPrimarySkillInfo: Codable, Hashable, Sendable, Identifiable {
    let id: String
    let name: String
    let icon: String
    let blurb: String
}

struct KRSecondarySkillInfo: Codable, Hashable, Sendable, Identifiable {
    let id: String
    let name: String
    let blurb: String
    let icon: String
}

enum KRSpellKind: String, Codable, Hashable, Sendable {
    case damage, heal, buffDefence, buffSpeed, unknown

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = Self(rawValue: raw) ?? .unknown
    }
}

struct KRSpell: Codable, Hashable, Sendable, Identifiable {
    let id: String
    let name: String
    let level: Int
    let school: String
    let cost: Int
    let kind: KRSpellKind
    let base: Int
    let perPower: Int
    let icon: String
    let blurb: String

    /// Spells scale off the caster's Power, which is the whole reason to raise it.
    func effect(power: Int) -> Int { base + perPower * power }

    var targetsEnemy: Bool { kind == .damage }
}

// MARK: - Map object catalogue

struct KRMapObjectInfo: Codable, Hashable, Sendable, Identifiable {
    let id: String
    let name: String
    let blocking: Bool
    let icon: String
}

// MARK: - The content file

extension KRContent {
    /// What the app falls back to when the content file cannot be read. Every
    /// lookup then returns nil and Kingsreach shows no factions, rather than
    /// the whole app failing to launch.
    static let empty = KRContent(schema: 0, title: "", note: "", terrain: [],
                                 resources: [], factions: [], creatures: [],
                                 buildings: [], primarySkills: [],
                                 secondarySkills: [], spells: [], mapObjects: [])
}

/// One decoded copy of `kingsreach_content.json`, loaded once.
struct KRContent: Codable, Sendable {
    let schema: Int
    let title: String
    let note: String
    let terrain: [KRTerrain]
    let resources: [KRResourceInfo]
    let factions: [KRFaction]
    let creatures: [KRCreature]
    let buildings: [KRBuilding]
    let primarySkills: [KRPrimarySkillInfo]
    let secondarySkills: [KRSecondarySkillInfo]
    let spells: [KRSpell]
    let mapObjects: [KRMapObjectInfo]

    struct KRResourceInfo: Codable, Hashable, Sendable, Identifiable {
        let id: String
        let name: String
        let rare: Bool
        let icon: String
    }
}

// MARK: - Lookup

/// The loaded content plus the indexes every other file wants. Built once and
/// read from everywhere; nothing here changes during a game.
final class KRCatalog: @unchecked Sendable {

    static let shared = KRCatalog()

    let content: KRContent

    private let creaturesByID: [String: KRCreature]
    private let buildingsByID: [String: KRBuilding]
    private let factionsByID: [String: KRFaction]
    private let terrainByID: [String: KRTerrain]
    private let spellsByID: [String: KRSpell]

    private init() {
        content = Self.load()
        creaturesByID = Dictionary(uniqueKeysWithValues: content.creatures.map { ($0.id, $0) })
        buildingsByID = Dictionary(uniqueKeysWithValues: content.buildings.map { ($0.id, $0) })
        factionsByID  = Dictionary(uniqueKeysWithValues: content.factions.map { ($0.id, $0) })
        terrainByID   = Dictionary(uniqueKeysWithValues: content.terrain.map { ($0.id, $0) })
        spellsByID    = Dictionary(uniqueKeysWithValues: content.spells.map { ($0.id, $0) })
    }

    /// Marker, purely so the test bundle can be found by class.
    private final class BundleToken {}

    /// Loads the shipped content, or returns an empty set if it cannot.
    ///
    /// This used to `fatalError`, which meant a missing or unreadable resource
    /// took the whole app down on launch — and it very nearly shipped that way:
    /// removing one field from the generator made this file stop decoding, and
    /// no test caught it because tests run against whatever file is present.
    ///
    /// A game with no content is a disappointment. A game that crashes the app
    /// is a rejection, and it takes the other twenty-three down with it.
    private static func load() -> KRContent {
        let candidates = [Bundle.main, Bundle(for: BundleToken.self)]
        guard let url = candidates.compactMap({
            $0.url(forResource: "kingsreach_content", withExtension: "json")
        }).first, let data = try? Data(contentsOf: url) else {
            assertionFailure("kingsreach_content.json is missing from the bundle")
            return .empty
        }
        do {
            return try JSONDecoder().decode(KRContent.self, from: data)
        } catch {
            // Loud in development, survivable in the wild.
            assertionFailure("kingsreach_content.json failed to decode: \(error)")
            return .empty
        }
    }

    // MARK: Lookups

    func creature(_ id: String) -> KRCreature? { creaturesByID[id] }
    func building(_ id: String) -> KRBuilding? { buildingsByID[id] }
    func faction(_ id: String) -> KRFaction? { factionsByID[id] }
    func terrain(_ id: String) -> KRTerrain? { terrainByID[id] }
    func spell(_ id: String) -> KRSpell? { spellsByID[id] }

    var factions: [KRFaction] { content.factions }
    var buildings: [KRBuilding] { content.buildings }
    var spells: [KRSpell] { content.spells }
    var secondarySkills: [KRSecondarySkillInfo] { content.secondarySkills }

    /// The roster of one faction, base and upgrade, in tier order.
    func roster(_ factionID: String) -> [KRCreature] {
        content.creatures
            .filter { $0.faction == factionID }
            .sorted { ($0.tier, $0.upgraded ? 1 : 0) < ($1.tier, $1.upgraded ? 1 : 0) }
    }

    func creature(faction: String, tier: Int, upgraded: Bool) -> KRCreature? {
        creature("\(faction)_\(tier)\(upgraded ? "u" : "")")
    }

    /// The dwelling that produces a given tier.
    func dwelling(tier: Int, upgraded: Bool) -> KRBuilding? {
        building("dwell\(tier)\(upgraded ? "u" : "")")
    }
}

// MARK: - Purse coding

/// Costs are written in JSON as `{"gold": 700, "crystal": 1}` — the natural
/// shape for a human editing a balance table.
extension KRPurse {
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: KRResourceKey.self)
        var amounts: [KRResource: Int] = [:]
        for key in container.allKeys {
            guard let resource = KRResource(rawValue: key.stringValue) else { continue }
            amounts[resource] = try container.decode(Int.self, forKey: key)
        }
        self.init(amounts)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: KRResourceKey.self)
        for (resource, amount) in entries {
            try container.encode(amount, forKey: KRResourceKey(stringValue: resource.rawValue))
        }
    }

    private struct KRResourceKey: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }
}
