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

// MARK: - The chart

/// The world, as a nautical chart: islands at unit coordinates, routes between
/// them. See docs/thalassa-voyage.md — there is no grid and no walking; the
/// chart IS the geography, and it is content, never code.
struct PKChart: Codable, Equatable, Sendable {
    let start: String
    let islands: [PKIsland]
    let routes: [PKRoute]
    /// The handful of recurring log lines the writer owns. Optional so the
    /// structure can ship ahead of the words.
    var texts: PKChartTexts?
    /// Sightings, flotsam, the steer-away lines and the Pale One. Optional
    /// for the same reason.
    var sea: PKSea?
    /// The rule changes captains grant.
    var favours: [PKFavour]?

    var allFavours: [PKFavour] { favours ?? [] }

    func island(_ id: String) -> PKIsland? { islands.first { $0.id == id } }
    func route(_ id: String) -> PKRoute? { routes.first { $0.id == id } }

    /// Every route touching an island, in content order.
    func routes(from islandID: String) -> [PKRoute] {
        routes.filter { $0.from == islandID || $0.to == islandID }
    }

    func route(between a: String, and b: String) -> PKRoute? {
        routes.first {
            ($0.from == a && $0.to == b) || ($0.from == b && $0.to == a)
        }
    }
}

struct PKIsland: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    /// Position on the chart in unit coordinates (0...1 each axis).
    let x: Double
    let y: Double
    let blurb: String
    /// Logged when the boat docks. The player's eye, not a narrator's.
    let arrival: String
    /// Vista painting name under Art/islands, when it exists.
    var art: String?
    let residents: [PKResident]
    /// Trainer id of the local captain, if one waits here.
    var captain: String?
    /// The island's named hunting ground, if it has one.
    var ground: PKGround?
    /// Item ids for sale here. Empty means no trade.
    var shop: [String] = []
    var heal: Bool = false
    /// The island's painted scenes. Optional so pre-Town content decodes;
    /// the shipped content always has them.
    var scenes: [PKScene]?

    var point: CGPoint { CGPoint(x: x, y: y) }

    var allScenes: [PKScene] { scenes ?? [] }
    func scene(_ id: String) -> PKScene? { allScenes.first { $0.id == id } }
}

struct PKResident: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let dialogue: String
}

// MARK: - Scenes (the Town)

/// One painted place on an island. The painting fills the screen height and
/// pans under the finger; hotspots are the touchable things in it.
/// See docs/thalassa-voyage.md — The Town.
struct PKScene: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    /// Painting name, looked up in Art/backdrops then Art/islands.
    let art: String
    let hotspots: [PKHotspot]
    /// The ground the player may walk on. Optional so a scene can ship
    /// before its mesh is authored; such a scene stays tap-only.
    var walk: PKWalkGrid?
    /// Where the figure stands when this scene opens. Snapped to the mesh.
    var spawn: [Double]?

    var spawnPoint: CGPoint? {
        guard let spawn, spawn.count == 2 else { return nil }
        return CGPoint(x: spawn[0], y: spawn[1])
    }
}

struct PKHotspot: Codable, Equatable, Sendable, Identifiable {

    enum Kind: String, Codable, Sendable {
        case person     // dialogue, and the captain's challenge if they are one
        case ground     // hunt the island's table
        case shop
        case heal
        case passage    // another scene of this island
        case sail       // back to the chart
        case look       // a line in the log
        case find       // once per run: line plus gift, then a look
    }

    let id: String
    let kind: Kind
    /// Unit position on the 16:9 painting.
    let x: Double
    let y: Double
    /// Short label under the dot. Persons fall back to their name.
    var label: String?
    /// Resident id, for `person`.
    var person: String?
    /// Scene id, for `passage`.
    var to: String?
    /// The writer's line, for `look` and `find`.
    var text: String?
    /// Flag set by a `find` — the give_ convention applies.
    var sets: String?

    var point: CGPoint { CGPoint(x: x, y: y) }
}

// MARK: - The sea (the Crossing)

/// What a crossing can say or surrender besides a fight.
///
/// The events are one weighted table, after Fallout 2's `EncounterTable`:
/// entries carry a relative `weight`, an optional `counter` (fires N times
/// per run, then removes itself) and optional `requires` conditions. The
/// pool is filtered by conditions BEFORE the weights are normalised, so
/// gating an event changes *what* you meet, never *how often* — the sea
/// stays equally busy while its contents change under you.
struct PKSea: Codable, Equatable, Sendable {
    let events: [PKSeaEvent]
    let steerShow: String
    let steerSuccess: String
    let steerFail: String
    /// The ambush line, when the sea gets the drop on you.
    var ambush: String?

    /// Named risk tiers, so a route says "uncommon" rather than 15.
    var tiers: [String: Int]?

    static let defaultTiers = ["none": 0, "rare": 5, "uncommon": 15,
                               "common": 30, "frequent": 50]

    func percent(forTier tier: String) -> Int? {
        (tiers ?? PKSea.defaultTiers)[tier]
    }
}

struct PKSeaEvent: Codable, Equatable, Sendable, Identifiable {

    enum Kind: String, Codable, Sendable {
        case creature   // the route's own table
        case sighting   // a line, and the sea moves on
        case flotsam    // something aboard
        case special    // a named creature the tables would never roll
    }

    let id: String
    let kind: Kind
    /// Relative, never a percentage: adding an entry never forces a rebalance.
    let weight: Int
    var requires: PKSeaCondition?
    /// Times this may fire per run. Nil means always.
    var counter: Int?

    // sighting / flotsam
    var text: String?
    var item: String?
    var coin: Int?

    // special
    var species: String?
    var level: Int?
    var title: String?
}

/// The deterministic facts an event may ask about. No random condition:
/// that is what `weight` is for, and it would cost the determinism argument.
struct PKSeaCondition: Codable, Equatable, Sendable {
    /// A flag the run must hold.
    var flag: String?
    /// A flag the run must NOT hold.
    var notFlag: String?
    /// Minimum crossings of the deep waters.
    var deepCrossings: Int?
    /// Minimum crossings overall.
    var crossings: Int?
    /// Only on routes whose table is one of these.
    var tables: [String]?
    /// Minimum species caught.
    var caught: Int?

    func isMet(flags: Set<String>, crossings: Int, deepCrossings: Int,
               caught: Int, table: String) -> Bool {
        if let flag, !flags.contains(flag) { return false }
        if let notFlag, flags.contains(notFlag) { return false }
        if let deep = self.deepCrossings, deepCrossings < deep { return false }
        if let all = self.crossings, crossings < all { return false }
        if let tables, !tables.contains(table) { return false }
        if let need = self.caught, caught < need { return false }
        return true
    }
}

/// A permanent change to a world rule, won from a captain. RuneScape's
/// diaries: the reward is never a number on a creature, it is something the
/// player can say out loud about how the world now works.
struct PKFavour: Codable, Equatable, Sendable, Identifiable {
    let id: String
    /// The captain's flag that grants it.
    let flag: String
    let name: String
    let detail: String
}

struct PKGround: Codable, Equatable, Sendable {
    let table: String
    let blurb: String
}

struct PKRoute: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let from: String
    let to: String
    /// Waypoints the rhumb line bends through, in unit coordinates.
    var via: [[Double]] = []
    /// Encounter table rolled while crossing.
    let table: String
    /// Percent chance of one event per crossing. Prefer `tier`. Declared
    /// Optional, not defaulted: a property default does NOT make a synthesized
    /// Codable key optional, and a missing `risk` must decode, not throw.
    var risk: Int?
    /// Named risk tier, resolved against the sea's tier table. Wins over
    /// `risk` when both are present.
    var tier: String?

    /// The route's own event chance, tier first.
    func riskPercent(in sea: PKSea?) -> Int {
        if let tier, let percent = sea?.percent(forTier: tier) ?? PKSea.defaultTiers[tier] {
            return percent
        }
        return risk ?? 0
    }
    /// Flag that must be held before this route can be sailed.
    var requires: String?
    /// Shown when the player taps the locked line: who holds this chart.
    var hint: String?

    func other(than islandID: String) -> String {
        islandID == from ? to : from
    }

    func isOpen(flags: Set<String>) -> Bool {
        guard let requires else { return true }
        return flags.contains(requires)
    }
}

struct PKChartTexts: Codable, Equatable, Sendable {
    var chartDrawn: String?
    var setSail: String?
    var wipeReturn: String?
    var firstLight: String?
}

// MARK: - Content bundle

struct PKContent: Codable, Equatable, Sendable {
    let version: Int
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
    /// The world. Optional so logic-only test fixtures need not build one;
    /// the shipped content always has it.
    var chart: PKChart?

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
