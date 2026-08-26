//
//  KRState.swift
//  SwiftUI2048
//
//  Kingsreach — armies, heroes, towns, players.
//
//  The whole game is one `KRGameState` value. Nothing here is a reference type
//  and nothing holds a pointer to anything else: heroes and towns refer to each
//  other by id, so the state can be copied for the AI to think about and
//  written to disk without a graph walk.
//

import Foundation

// MARK: - Players

enum KRPlayerID: Int, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case crimson = 0, azure, verdant, amber

    var id: Int { rawValue }

    var displayName: String {
        switch self {
        case .crimson: return "Crimson"
        case .azure:   return "Azure"
        case .verdant: return "Verdant"
        case .amber:   return "Amber"
        }
    }

    /// A banner shape as well as a colour, so two players are never told apart
    /// by hue alone.
    var banner: String {
        switch self {
        case .crimson: return "flag.fill"
        case .azure:   return "shield.fill"
        case .verdant: return "leaf.fill"
        case .amber:   return "sun.max.fill"
        }
    }
}

// MARK: - Skills

enum KRPrimarySkill: String, Codable, CaseIterable, Hashable, Sendable, Identifiable {
    case attack, defence, power, knowledge

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .attack:    return "Attack"
        case .defence:   return "Defence"
        case .power:     return "Power"
        case .knowledge: return "Knowledge"
        }
    }

    var icon: String {
        switch self {
        case .attack:    return "burst.fill"
        case .defence:   return "shield.fill"
        case .power:     return "wand.and.stars"
        case .knowledge: return "book.fill"
        }
    }
}

/// Skill mastery. `none` is a real case so a hero's skill table can be total.
enum KRMastery: Int, Codable, CaseIterable, Hashable, Sendable, Comparable {
    case none = 0, basic, advanced, expert

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

    var displayName: String {
        switch self {
        case .none:     return "—"
        case .basic:    return "Basic"
        case .advanced: return "Advanced"
        case .expert:   return "Expert"
        }
    }
}

// MARK: - Armies

/// One stack: a creature and how many of it. Count is never zero — an empty
/// stack is represented by the slot being nil.
struct KRStack: Codable, Hashable, Sendable, Identifiable {
    var creatureID: String
    var count: Int

    var id: String { creatureID }

    var creature: KRCreature? { KRCatalog.shared.creature(creatureID) }

    /// Rough worth, used to price encounters and to let the AI compare armies.
    var power: Int { (creature?.power ?? 0) * count }
}

/// Seven slots, as the classic shape has it. Slots are positional so the player
/// can arrange their line and have it stay arranged.
struct KRArmy: Codable, Hashable, Sendable {
    static let slotCount = 7

    private(set) var slots: [KRStack?]

    init(_ slots: [KRStack?] = []) {
        var padded = Array(slots.prefix(Self.slotCount))
        while padded.count < Self.slotCount { padded.append(nil) }
        self.slots = padded
    }

    init(_ pairs: [(String, Int)]) {
        self.init(pairs.map { KRStack(creatureID: $0.0, count: $0.1) })
    }

    var isEmpty: Bool { slots.allSatisfy { $0 == nil } }
    var stacks: [KRStack] { slots.compactMap { $0 } }
    var totalPower: Int { stacks.reduce(0) { $0 + $1.power } }
    var creatureCount: Int { stacks.reduce(0) { $0 + $1.count } }

    subscript(index: Int) -> KRStack? {
        get { slots.indices.contains(index) ? slots[index] : nil }
        set {
            guard slots.indices.contains(index) else { return }
            slots[index] = (newValue?.count ?? 0) > 0 ? newValue : nil
        }
    }

    var firstEmptySlot: Int? { slots.firstIndex(where: { $0 == nil }) }

    /// Adds to an existing stack of the same creature, else takes a free slot.
    /// Returns false when the army is full of seven other kinds.
    @discardableResult
    mutating func add(creatureID: String, count: Int) -> Bool {
        guard count > 0 else { return true }
        if let i = slots.firstIndex(where: { $0?.creatureID == creatureID }) {
            slots[i]?.count += count
            return true
        }
        guard let free = firstEmptySlot else { return false }
        slots[free] = KRStack(creatureID: creatureID, count: count)
        return true
    }

    mutating func swapSlots(_ a: Int, _ b: Int) {
        guard slots.indices.contains(a), slots.indices.contains(b) else { return }
        slots.swapAt(a, b)
    }

    func canAccept(creatureID: String) -> Bool {
        slots.contains { $0?.creatureID == creatureID } || firstEmptySlot != nil
    }
}

// MARK: - Heroes

typealias KRHeroID = Int
typealias KRTownID = Int

struct KRHero: Codable, Hashable, Sendable, Identifiable {
    let id: KRHeroID
    var name: String
    var title: String
    var faction: String
    var owner: KRPlayerID
    var position: KRCoord

    var army = KRArmy()

    var primary: [KRPrimarySkill: Int] = [
        .attack: 1, .defence: 1, .power: 1, .knowledge: 1,
    ]
    var secondary: [String: KRMastery] = [:]
    var spells: Set<String> = []

    var experience: Int = 0
    var mana: Int = 10
    /// Movement points remaining today, in hundredths.
    var movement: Int = 1500

    /// Portrait glyph — heroes are told apart by icon as well as banner colour.
    var icon: String = "person.fill"

    // MARK: Derived

    var level: Int { Self.level(forExperience: experience) }

    subscript(skill: KRPrimarySkill) -> Int {
        get { primary[skill] ?? 0 }
        set { primary[skill] = max(0, newValue) }
    }

    func mastery(_ skillID: String) -> KRMastery { secondary[skillID] ?? .none }

    var maxMana: Int { self[.knowledge] * 10 }

    /// Base 1500 (fifteen tiles of grass) plus Logistics.
    var maxMovement: Int {
        let bonus: Int
        switch mastery("logistics") {
        case .none:     bonus = 0
        case .basic:    bonus = 150
        case .advanced: bonus = 300
        case .expert:   bonus = 450
        }
        return 1500 + bonus
    }

    var scoutingRadius: Int {
        switch mastery("scouting") {
        case .none:     return 4
        case .basic:    return 5
        case .advanced: return 6
        case .expert:   return 7
        }
    }

    var highestSpellLevelKnown: Int {
        switch mastery("wisdom") {
        case .none:     return 2
        case .basic:    return 3
        case .advanced: return 4
        case .expert:   return 5
        }
    }

    // MARK: Levelling

    /// A gently accelerating curve: 1000 to reach level 2, then ×1.4 a level.
    /// Arithmetic only — no table to fall out of step with the code.
    static func experienceRequired(forLevel level: Int) -> Int {
        guard level > 1 else { return 0 }
        var total = 0
        var step = 1000
        for _ in 2...level {
            total += step
            step = step * 14 / 10
        }
        return total
    }

    static func level(forExperience xp: Int) -> Int {
        var level = 1
        while level < 40, xp >= experienceRequired(forLevel: level + 1) { level += 1 }
        return level
    }

    var experienceIntoLevel: Int {
        experience - Self.experienceRequired(forLevel: level)
    }

    var experienceForNextLevel: Int {
        Self.experienceRequired(forLevel: level + 1) - Self.experienceRequired(forLevel: level)
    }

    /// Which primary a level-up raises. Fixed per faction and level so a run is
    /// reproducible and a player can plan around it.
    static func levelUpSkill(faction: String, level: Int) -> KRPrimarySkill {
        let mightFirst = ["meridian", "ashen"].contains(faction)
        let cycle: [KRPrimarySkill] = mightFirst
            ? [.attack, .defence, .attack, .knowledge, .defence, .power]
            : [.power, .knowledge, .attack, .power, .defence, .knowledge]
        return cycle[(level - 2 + cycle.count) % cycle.count]
    }
}

// MARK: - Towns

struct KRTown: Codable, Hashable, Sendable, Identifiable {
    let id: KRTownID
    var name: String
    var faction: String
    var owner: KRPlayerID?
    var position: KRCoord

    var built: Set<String> = ["hall1"]
    /// Creatures waiting to be recruited, by tier.
    var available: [Int: Int] = [:]
    var garrison = KRArmy()
    var visitingHeroID: KRHeroID?
    /// One building a day, as tradition demands.
    var builtToday = false

    // MARK: Derived

    var factionInfo: KRFaction? { KRCatalog.shared.faction(faction) }

    func has(_ buildingID: String) -> Bool { built.contains(buildingID) }

    var dailyIncome: Int {
        var gold = 0
        for id in built {
            gold += KRCatalog.shared.building(id)?.income ?? 0
        }
        return gold
    }

    /// The fort chain multiplies weekly growth: citadel +50%, castle +100%.
    var growthMultiplier: (numerator: Int, denominator: Int) {
        if has("fort3") { return (2, 1) }
        if has("fort2") { return (3, 2) }
        return (1, 1)
    }

    var fortLevel: Int {
        if has("fort3") { return 3 }
        if has("fort2") { return 2 }
        if has("fort1") { return 1 }
        return 0
    }

    var mageGuildLevel: Int {
        (1...5).reversed().first { has("guild\($0)") } ?? 0
    }

    /// Whether tier `t` is built, and whether its upgrade is.
    func dwellingBuilt(tier: Int) -> Bool { has("dwell\(tier)") }
    func dwellingUpgraded(tier: Int) -> Bool { has("dwell\(tier)u") }

    /// The creature this town currently recruits at a tier.
    func creature(tier: Int) -> KRCreature? {
        guard dwellingBuilt(tier: tier) else { return nil }
        return KRCatalog.shared.creature(faction: faction, tier: tier,
                                         upgraded: dwellingUpgraded(tier: tier))
    }

    /// Weekly refill, fort bonus included.
    mutating func applyWeeklyGrowth() {
        let m = growthMultiplier
        for tier in 1...7 where dwellingBuilt(tier: tier) {
            guard let creature = creature(tier: tier) else { continue }
            let growth = creature.growth * m.numerator / m.denominator
            available[tier, default: 0] += growth
        }
    }

    /// What a building would cost here, or nil if it cannot be built yet.
    func buildable(_ building: KRBuilding) -> Bool {
        !has(building.id)
            && building.requires.allSatisfy { has($0) }
            && !builtToday
    }
}

// MARK: - Player

struct KRPlayer: Codable, Sendable, Identifiable {
    let id: KRPlayerID
    var faction: String
    var isHuman: Bool
    var purse: KRPurse
    var fog = KRFog()
    /// Set when the player has lost every town and hero.
    var defeated = false

    init(id: KRPlayerID, faction: String, isHuman: Bool,
         purse: KRPurse = KRPurse([.gold: 15000, .timber: 20, .ore: 20,
                                   .quicksilver: 5, .brimstone: 5,
                                   .crystal: 5, .gems: 5])) {
        self.id = id
        self.faction = faction
        self.isHuman = isHuman
        self.purse = purse
    }
}

// MARK: - The whole game

struct KRGameState: Codable, Sendable {
    var map: KRMap
    var players: [KRPlayer]
    var heroes: [KRHero]
    var towns: [KRTown]

    /// Day one is the first day of week one.
    var day: Int = 1
    var currentPlayerIndex: Int = 0
    var winner: KRPlayerID?

    // MARK: Calendar

    var week: Int { (day - 1) / 7 + 1 }
    var dayOfWeek: Int { (day - 1) % 7 + 1 }

    var dateDescription: String { "Week \(week), Day \(dayOfWeek)" }

    // MARK: Access

    var currentPlayer: KRPlayer { players[currentPlayerIndex] }

    func player(_ id: KRPlayerID) -> KRPlayer? { players.first { $0.id == id } }

    func playerIndex(_ id: KRPlayerID) -> Int? { players.firstIndex { $0.id == id } }

    func hero(_ id: KRHeroID) -> KRHero? { heroes.first { $0.id == id } }

    func heroIndex(_ id: KRHeroID) -> Int? { heroes.firstIndex { $0.id == id } }

    func town(_ id: KRTownID) -> KRTown? { towns.first { $0.id == id } }

    func townIndex(_ id: KRTownID) -> Int? { towns.firstIndex { $0.id == id } }

    func heroes(of owner: KRPlayerID) -> [KRHero] { heroes.filter { $0.owner == owner } }

    func towns(of owner: KRPlayerID) -> [KRTown] { towns.filter { $0.owner == owner } }

    func hero(at c: KRCoord) -> KRHero? { heroes.first { $0.position == c } }

    func town(at c: KRCoord) -> KRTown? { towns.first { $0.position == c } }

    /// Daily income: halls, mines held, and any Estates the heroes carry.
    func income(for owner: KRPlayerID) -> KRPurse {
        var purse = KRPurse()
        for town in towns(of: owner) {
            purse[.gold] += town.dailyIncome
            if town.has("silo"), let rare = town.factionInfo?.rare {
                purse[rare] += 1
            }
        }
        for coord in map.allCoords {
            if case .mine(let resource, let mineOwner, _) = map.object(at: coord),
               mineOwner == owner {
                purse[resource] += resource == .gold ? 1000 : (resource.isRare ? 1 : 2)
            }
        }
        for hero in heroes(of: owner) {
            switch hero.mastery("estates") {
            case .none:     break
            case .basic:    purse[.gold] += 125
            case .advanced: purse[.gold] += 250
            case .expert:   purse[.gold] += 500
            }
        }
        return purse
    }

    /// A player is out when they hold no town and no hero.
    func isDefeated(_ id: KRPlayerID) -> Bool {
        towns(of: id).isEmpty && heroes(of: id).isEmpty
    }
}
