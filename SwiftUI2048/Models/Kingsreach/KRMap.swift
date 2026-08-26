//
//  KRMap.swift
//  SwiftUI2048
//
//  Kingsreach — the adventure map.
//
//  A square grid of terrain with at most one object to a tile. Two rules keep
//  the rest of the game simple:
//
//  1. Movement is priced in hundredths of a point, so terrain can cost 1.75
//     tiles' worth without floating-point drift creeping into a saved game.
//  2. Every interaction is triggered by *stepping onto* the object's tile.
//     There is no separate "adjacent and facing" state to get wrong, and a
//     path is therefore always just a list of tiles.
//

import Foundation

// MARK: - Coordinates

struct KRCoord: Codable, Hashable, Sendable {
    var x: Int
    var y: Int

    static let zero = KRCoord(x: 0, y: 0)

    /// Chebyshev distance — the map allows diagonal steps at the same cost, so
    /// this is the true number of steps between two tiles.
    func distance(to other: KRCoord) -> Int {
        max(abs(x - other.x), abs(y - other.y))
    }

    var neighbours: [KRCoord] {
        var out: [KRCoord] = []
        out.reserveCapacity(8)
        for dy in -1...1 {
            for dx in -1...1 where !(dx == 0 && dy == 0) {
                out.append(KRCoord(x: x + dx, y: y + dy))
            }
        }
        return out
    }
}

// MARK: - Objects on the map

/// What sits on a tile. The payload travels with the case so a tile needs no
/// side table, and the whole map stays one `Codable` value.
enum KRMapObject: Codable, Hashable, Sendable {
    case resourcePile(KRResource, amount: Int)
    case campfire(KRPurse)
    /// A mine yields its resource to whoever holds it, every day.
    case mine(KRResource, owner: KRPlayerID?, guards: KRArmy)
    case dwelling(faction: String, tier: Int, available: Int)
    case town(KRTownID)
    case guardBand(KRArmy)
    case treasure(KRPurse, guards: KRArmy)
    case shrine(spellID: String)
    case obelisk(revealed: Bool)
    case windmill(lastHarvestedWeek: Int)
    case scholar(skill: KRPrimarySkill, used: Bool)
    case monolith(pairID: Int)

    /// Whether the tile stops a hero rather than being walked over. Everything
    /// blocking is also something you interact with by trying to enter it.
    var isBlocking: Bool {
        switch self {
        case .resourcePile, .campfire: return false
        default: return true
        }
    }

    var catalogID: String {
        switch self {
        case .resourcePile: return "resourcePile"
        case .campfire:     return "campfire"
        case .mine:         return "mine"
        case .dwelling:     return "dwelling"
        case .town:         return "town"
        case .guardBand:    return "guard"
        case .treasure:     return "treasure"
        case .shrine:       return "shrine"
        case .obelisk:      return "obelisk"
        case .windmill:     return "windmill"
        case .scholar:      return "scholar"
        case .monolith:     return "monolith"
        }
    }

    var displayName: String {
        switch self {
        case .resourcePile(let r, let n): return "\(n) \(r.displayName)"
        case .campfire:                   return "Campfire"
        case .mine(let r, _, _):          return "\(r.displayName) Mine"
        case .dwelling:                   return "Dwelling"
        case .town:                       return "Town"
        case .guardBand:                  return "Wandering band"
        case .treasure:                   return "Guarded treasure"
        case .shrine:                     return "Shrine"
        case .obelisk:                    return "Obelisk"
        case .windmill:                   return "Windmill"
        case .scholar:                    return "Scholar"
        case .monolith:                   return "Monolith"
        }
    }

    var icon: String {
        KRCatalog.shared.content.mapObjects.first { $0.id == catalogID }?.icon ?? "questionmark"
    }
}

// MARK: - Tiles

struct KRTile: Codable, Hashable, Sendable {
    var terrain: String
    var object: KRMapObject?

    var terrainInfo: KRTerrain { KRCatalog.shared.terrain(terrain) ?? .fallback }

    /// A tile a hero could stand on, ignoring who is standing there now.
    var isPassable: Bool { terrainInfo.passable }

    /// Movement cost to enter, in hundredths of a movement point.
    var moveCost: Int { max(1, terrainInfo.cost) }
}

extension KRTerrain {
    static let fallback = KRTerrain(id: "grass", name: "Grass", cost: 100,
                                    passable: true, water: false)
}

// MARK: - The map

struct KRMap: Codable, Sendable {
    let width: Int
    let height: Int
    private(set) var tiles: [KRTile]

    init(width: Int, height: Int, fill: String = "grass") {
        self.width = width
        self.height = height
        self.tiles = Array(repeating: KRTile(terrain: fill, object: nil),
                           count: width * height)
    }

    func contains(_ c: KRCoord) -> Bool {
        c.x >= 0 && c.y >= 0 && c.x < width && c.y < height
    }

    private func index(_ c: KRCoord) -> Int { c.y * width + c.x }

    subscript(c: KRCoord) -> KRTile {
        get { contains(c) ? tiles[index(c)] : KRTile(terrain: "rock", object: nil) }
        set { if contains(c) { tiles[index(c)] = newValue } }
    }

    func object(at c: KRCoord) -> KRMapObject? { self[c].object }

    mutating func setObject(_ object: KRMapObject?, at c: KRCoord) {
        guard contains(c) else { return }
        tiles[index(c)].object = object
    }

    mutating func setTerrain(_ terrain: String, at c: KRCoord) {
        guard contains(c) else { return }
        tiles[index(c)].terrain = terrain
    }

    var allCoords: [KRCoord] {
        (0..<height).flatMap { y in (0..<width).map { KRCoord(x: $0, y: y) } }
    }

    /// Where a hero may finish a step. A blocking object is *reachable* — you
    /// step onto it to trigger it — but never passed through, so it can only
    /// ever be the last tile of a path.
    func isEnterable(_ c: KRCoord) -> Bool {
        contains(c) && self[c].isPassable
    }

    func isTraversable(_ c: KRCoord) -> Bool {
        isEnterable(c) && !(self[c].object?.isBlocking ?? false)
    }
}

// MARK: - Pathfinding

enum KRPathfinder {

    /// A* over the grid. `blocked` lets the caller veto tiles the map itself has
    /// no opinion about — another hero standing in the way, say.
    ///
    /// The goal tile is allowed to hold a blocking object; intermediate tiles are
    /// not. That single asymmetry is what makes "walk over and open it" work.
    static func path(from start: KRCoord,
                     to goal: KRCoord,
                     in map: KRMap,
                     blocked: (KRCoord) -> Bool = { _ in false }) -> [KRCoord] {

        guard start != goal, map.isEnterable(goal), !blocked(goal) else { return [] }

        var openSet: [KRCoord: Int] = [start: 0]          // fScore of frontier
        var cameFrom: [KRCoord: KRCoord] = [:]
        var gScore: [KRCoord: Int] = [start: 0]
        var closed: Set<KRCoord> = []

        while let current = openSet.min(by: { $0.value < $1.value })?.key {
            openSet.removeValue(forKey: current)
            if current == goal { return reconstruct(cameFrom, from: goal) }
            closed.insert(current)

            for next in current.neighbours {
                guard map.isEnterable(next), !closed.contains(next), !blocked(next) else { continue }
                // Only the goal may be a blocking object; anything else would
                // have the hero walking through a mountain of a town.
                if next != goal, !map.isTraversable(next) { continue }

                let tentative = (gScore[current] ?? .max) + map[next].moveCost
                if tentative < (gScore[next] ?? .max) {
                    cameFrom[next] = current
                    gScore[next] = tentative
                    openSet[next] = tentative + heuristic(next, goal)
                }
            }
        }
        return []
    }

    /// Cheapest possible remaining cost, so A* stays admissible.
    private static func heuristic(_ a: KRCoord, _ b: KRCoord) -> Int {
        a.distance(to: b) * 100
    }

    private static func reconstruct(_ cameFrom: [KRCoord: KRCoord],
                                    from goal: KRCoord) -> [KRCoord] {
        var path = [goal]
        var node = goal
        while let previous = cameFrom[node] {
            path.append(previous)
            node = previous
        }
        return path.reversed().dropFirst().map { $0 }   // drop the start tile
    }

    /// How far along a path the hero can actually get with the points they have.
    static func reachablePrefix(_ path: [KRCoord],
                                in map: KRMap,
                                movement: Int) -> [KRCoord] {
        var spent = 0
        var out: [KRCoord] = []
        for step in path {
            spent += map[step].moveCost
            if spent > movement { break }
            out.append(step)
        }
        return out
    }

    static func cost(of path: [KRCoord], in map: KRMap) -> Int {
        path.reduce(0) { $0 + map[$1].moveCost }
    }
}

// MARK: - Fog of war

/// What one player has seen. Kept as a set of revealed tiles rather than a
/// per-tile flag so it survives map edits and serialises small.
struct KRFog: Codable, Sendable {
    private(set) var revealed: Set<KRCoord> = []

    func isRevealed(_ c: KRCoord) -> Bool { revealed.contains(c) }

    mutating func reveal(around centre: KRCoord, radius: Int, in map: KRMap) {
        for dy in -radius...radius {
            for dx in -radius...radius {
                let c = KRCoord(x: centre.x + dx, y: centre.y + dy)
                // A circular reveal, so scouting range does not look square.
                guard map.contains(c), dx * dx + dy * dy <= radius * radius + radius else { continue }
                revealed.insert(c)
            }
        }
    }

    mutating func revealAll(in map: KRMap) {
        revealed.formUnion(map.allCoords)
    }
}
