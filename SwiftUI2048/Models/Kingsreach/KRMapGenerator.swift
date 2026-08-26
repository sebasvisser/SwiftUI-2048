//
//  KRMapGenerator.swift
//  SwiftUI2048
//
//  Kingsreach — building a realm to fight over.
//
//  Every map is a pure function of (seed, size, factions), drawn with an
//  injected `TMRandomSource`. Two seeds that match give identical realms, which
//  is what lets a test assert "this map is connected and has eight mines"
//  rather than hoping.
//
//  The generator is deliberately opinionated about fairness: the two starting
//  towns are placed in opposite corners, everything scattered afterwards is
//  mirrored through the centre, and the last step walks a path between the two
//  towns and carves one if the mountains closed it. A realm you cannot cross is
//  not a map, it is a bug.
//

import Foundation

enum KRMapGenerator {

    struct Result {
        var map: KRMap
        var towns: [KRTown]
        var startPositions: [KRCoord]
    }

    static let size = 36

    static func generate(factions: [String],
                         random: TMRandomSource) -> Result {

        var map = KRMap(width: size, height: size, fill: "grass")
        paintTerrain(&map, random: random)

        // Two corners, inset far enough that a town is never against the edge.
        let inset = 4
        let corners = [
            KRCoord(x: inset, y: size - inset - 1),
            KRCoord(x: size - inset - 1, y: inset),
        ]

        var towns: [KRTown] = []
        for (index, faction) in factions.prefix(2).enumerated() {
            let position = corners[index]
            clearArea(&map, around: position, radius: 2)
            let name = KRCatalog.shared.faction(faction)?.name ?? "Town"
            var town = KRTown(id: index, name: "\(name) Seat", faction: faction,
                              owner: KRPlayerID(rawValue: index), position: position)
            town.built = ["hall1", "fort1", "dwell1", "dwell2", "tavern"]
            town.available = [1: 14, 2: 9]
            towns.append(town)
            map.setObject(.town(town.id), at: position)
        }

        scatterMines(&map, random: random, avoiding: corners)
        scatterDwellings(&map, factions: factions, random: random, avoiding: corners)
        scatterTreasure(&map, random: random, avoiding: corners)
        scatterUtility(&map, random: random, avoiding: corners)

        ensureConnected(&map, from: corners[0], to: corners[1])

        return Result(map: map, towns: towns, startPositions: corners)
    }

    // MARK: Terrain

    private static func paintTerrain(_ map: inout KRMap, random: TMRandomSource) {
        // Blobs rather than per-tile noise: a realm should read as regions, not
        // static. Each blob is a random walk that drops its terrain as it goes.
        let blobs: [(terrain: String, count: Int, length: Int)] = [
            ("dirt",  6, 40),
            ("rough", 5, 30),
            ("sand",  4, 26),
            ("swamp", 3, 24),
            ("snow",  2, 20),
        ]
        for blob in blobs {
            for _ in 0..<blob.count {
                var walker = KRCoord(x: random.int(in: 0...(size - 1)),
                                     y: random.int(in: 0...(size - 1)))
                for _ in 0..<blob.length {
                    map.setTerrain(blob.terrain, at: walker)
                    for n in walker.neighbours where random.chance(35) {
                        map.setTerrain(blob.terrain, at: n)
                    }
                    let step = walker.neighbours[random.int(in: 0...7)]
                    walker = KRCoord(x: min(max(step.x, 0), size - 1),
                                     y: min(max(step.y, 0), size - 1))
                }
            }
        }

        // Mountains and lakes, the two things that actually shape a route.
        for _ in 0..<14 {
            let centre = KRCoord(x: random.int(in: 1...(size - 2)),
                                 y: random.int(in: 1...(size - 2)))
            let radius = random.int(in: 1...2)
            for dy in -radius...radius {
                for dx in -radius...radius where random.chance(70) {
                    map.setTerrain("rock", at: KRCoord(x: centre.x + dx, y: centre.y + dy))
                }
            }
        }
        for _ in 0..<5 {
            let centre = KRCoord(x: random.int(in: 2...(size - 3)),
                                 y: random.int(in: 2...(size - 3)))
            let radius = random.int(in: 1...3)
            for dy in -radius...radius {
                for dx in -radius...radius where dx * dx + dy * dy <= radius * radius {
                    map.setTerrain("water", at: KRCoord(x: centre.x + dx, y: centre.y + dy))
                }
            }
        }
    }

    /// A town needs open ground around it, whatever the terrain pass decided.
    private static func clearArea(_ map: inout KRMap, around centre: KRCoord, radius: Int) {
        for dy in -radius...radius {
            for dx in -radius...radius {
                let c = KRCoord(x: centre.x + dx, y: centre.y + dy)
                guard map.contains(c) else { continue }
                if !map[c].isPassable { map.setTerrain("grass", at: c) }
                map.setObject(nil, at: c)
            }
        }
    }

    // MARK: Scattering

    /// Mirrors a coordinate through the centre, so whatever one player gets the
    /// other gets too.
    private static func mirror(_ c: KRCoord) -> KRCoord {
        KRCoord(x: size - 1 - c.x, y: size - 1 - c.y)
    }

    private static func freeSpot(_ map: KRMap,
                                 random: TMRandomSource,
                                 avoiding: [KRCoord],
                                 minimumDistance: Int = 3) -> KRCoord? {
        for _ in 0..<200 {
            let c = KRCoord(x: random.int(in: 1...(size - 2)),
                            y: random.int(in: 1...(size - 2)))
            guard map.isTraversable(c),
                  map.object(at: c) == nil,
                  avoiding.allSatisfy({ $0.distance(to: c) >= minimumDistance }),
                  // Never wall a thing in: it must have a way out.
                  c.neighbours.contains(where: { map.isTraversable($0) })
            else { continue }
            return c
        }
        return nil
    }

    /// Places an object and its mirror image, so both players face the same map.
    private static func placePair(_ map: inout KRMap,
                                  random: TMRandomSource,
                                  avoiding: [KRCoord],
                                  make: (KRCoord) -> KRMapObject) {
        guard let spot = freeSpot(map, random: random, avoiding: avoiding) else { return }
        let twin = mirror(spot)
        map.setObject(make(spot), at: spot)
        if map.isTraversable(twin), map.object(at: twin) == nil {
            map.setObject(make(twin), at: twin)
        }
    }

    private static func scatterMines(_ map: inout KRMap,
                                     random: TMRandomSource,
                                     avoiding: [KRCoord]) {
        // Two ungarrisoned mines near each start, then contested ones out in the
        // middle with something living on top of them.
        for (index, corner) in avoiding.enumerated() {
            for resource in [KRResource.timber, .ore] {
                if let spot = nearbyFreeSpot(map, around: corner, random: random) {
                    map.setObject(.mine(resource,
                                        owner: KRPlayerID(rawValue: index),
                                        guards: KRArmy()),
                                  at: spot)
                }
            }
        }
        let contested: [KRResource] = [.gold, .gold, .crystal, .gems, .brimstone,
                                       .quicksilver, .timber, .ore]
        for resource in contested {
            placePair(&map, random: random, avoiding: avoiding) { _ in
                .mine(resource, owner: nil,
                      guards: band(worth: resource == .gold ? 2600 : 1800, random: random))
            }
        }
    }

    private static func nearbyFreeSpot(_ map: KRMap,
                                       around centre: KRCoord,
                                       random: TMRandomSource) -> KRCoord? {
        for _ in 0..<80 {
            let c = KRCoord(x: centre.x + random.int(in: -5...5),
                            y: centre.y + random.int(in: -5...5))
            guard map.isTraversable(c), map.object(at: c) == nil,
                  c.distance(to: centre) >= 2 else { continue }
            return c
        }
        return nil
    }

    private static func scatterDwellings(_ map: inout KRMap,
                                         factions: [String],
                                         random: TMRandomSource,
                                         avoiding: [KRCoord]) {
        for tier in [1, 2, 3, 4] {
            placePair(&map, random: random, avoiding: avoiding) { spot in
                // Which faction's dwelling depends on where it stands, so the
                // north half recruits differently from the south.
                let faction = spot.y < size / 2 ? factions[0] : factions[min(1, factions.count - 1)]
                let creature = KRCatalog.shared.creature(faction: faction, tier: tier, upgraded: false)
                return .dwelling(faction: faction, tier: tier,
                                 available: creature?.growth ?? 4)
            }
        }
    }

    private static func scatterTreasure(_ map: inout KRMap,
                                        random: TMRandomSource,
                                        avoiding: [KRCoord]) {
        // Free pickups: enough to make exploring the first week worthwhile.
        for _ in 0..<10 {
            placePair(&map, random: random, avoiding: avoiding) { _ in
                let resource = [KRResource.timber, .ore, .gold][random.int(in: 0...2)]
                let amount = resource == .gold ? random.int(in: 3...8) * 100 : random.int(in: 3...6)
                return .resourcePile(resource, amount: amount)
            }
        }
        for _ in 0..<5 {
            placePair(&map, random: random, avoiding: avoiding) { _ in
                .campfire(KRPurse([.gold: random.int(in: 4...7) * 100,
                                   [KRResource.timber, .ore][random.int(in: 0...1)]: random.int(in: 2...4)]))
            }
        }
        // Guarded chests, worth taking a real army to.
        for _ in 0..<4 {
            placePair(&map, random: random, avoiding: avoiding) { _ in
                let rare: KRResource = [.crystal, .gems, .brimstone, .quicksilver][random.int(in: 0...3)]
                return .treasure(KRPurse([.gold: random.int(in: 15...25) * 100, rare: random.int(in: 3...6)]),
                                 guards: band(worth: 2200, random: random))
            }
        }
        // Wandering bands, standing between you and the good ground.
        for _ in 0..<7 {
            placePair(&map, random: random, avoiding: avoiding) { _ in
                .guardBand(band(worth: random.int(in: 900...3000), random: random))
            }
        }
    }

    private static func scatterUtility(_ map: inout KRMap,
                                       random: TMRandomSource,
                                       avoiding: [KRCoord]) {
        for spellID in ["boltOfFire", "stoneskin", "hasten", "mend"] {
            placePair(&map, random: random, avoiding: avoiding) { _ in .shrine(spellID: spellID) }
        }
        for _ in 0..<2 {
            placePair(&map, random: random, avoiding: avoiding) { _ in .windmill(lastHarvestedWeek: 0) }
        }
        for _ in 0..<2 {
            placePair(&map, random: random, avoiding: avoiding) { _ in
                .scholar(skill: KRPrimarySkill.allCases[random.int(in: 0...3)], used: false)
            }
        }
        for _ in 0..<3 {
            placePair(&map, random: random, avoiding: avoiding) { _ in .obelisk(revealed: false) }
        }
    }

    /// A neutral band worth roughly `worth` power, drawn from the wilds.
    private static func band(worth: Int, random: TMRandomSource) -> KRArmy {
        // Neutral bands are drawn from the low tiers of every faction, so they
        // read as wildlife and bandits rather than someone's standing army.
        let pool = KRCatalog.shared.content.creatures.filter {
            !$0.upgraded && $0.tier <= 3
        }
        guard let creature = random.element(from: pool), creature.power > 0 else { return KRArmy() }
        let count = max(2, worth / max(1, creature.power))
        var army = KRArmy()
        army.add(creatureID: creature.id, count: count)
        return army
    }

    // MARK: Connectivity

    /// Walks from one town to the other and carves a corridor if the terrain
    /// pass sealed the route. Cheaper and more reliable than re-rolling the map.
    private static func ensureConnected(_ map: inout KRMap, from: KRCoord, to: KRCoord) {
        guard KRPathfinder.path(from: from, to: to, in: map).isEmpty else { return }

        // Straight-ish corridor: step toward the goal, opening whatever blocks.
        var cursor = from
        var guardCounter = 0
        while cursor != to, guardCounter < size * 4 {
            guardCounter += 1
            let dx = (to.x - cursor.x).signum()
            let dy = (to.y - cursor.y).signum()
            cursor = KRCoord(x: cursor.x + dx, y: cursor.y + dy)
            if !map[cursor].isPassable {
                map.setTerrain("dirt", at: cursor)
            }
            if map.object(at: cursor)?.isBlocking == true {
                map.setObject(nil, at: cursor)
            }
            // Widen a little so the corridor is not a single-tile thread.
            for n in cursor.neighbours where !map[n].isPassable && random30(cursor, n) {
                map.setTerrain("dirt", at: n)
            }
        }
    }

    /// A cheap positional hash rather than a random draw — `ensureConnected` runs
    /// after the seeded pass and must not consume from the same stream.
    private static func random30(_ a: KRCoord, _ b: KRCoord) -> Bool {
        ((a.x &* 73856093) ^ (a.y &* 19349663) ^ (b.x &* 83492791) ^ (b.y &* 2971215073)) % 10 < 3
    }
}
