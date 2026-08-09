//
//  ISOScene.swift
//  SwiftUI2048
//
//  Turns a TMMap into isometric geometry.
//
//  The maps were authored for a flat top-down grid, and none of them need
//  rewriting: a tile that blocks movement becomes a raised block, a tile that
//  does not becomes floor, and the whole map sits on a slab whose sides are
//  visible. That single reading turns every wall, cliff and building into
//  Monument-Valley massing for free, and it stays true to the collision data
//  the games already test against.
//
//  Height can still be authored explicitly when a map wants it — an `elevation`
//  layer overrides the derived value — but nothing is required to.
//

import Foundation

/// One solid to draw. Tile coordinates, not pixels; the renderer projects.
struct ISOSolid: Equatable, Sendable {
    let x: Int
    let y: Int
    /// Ground level of the top face, in tile-height units.
    let base: Double
    /// How tall the solid is. Zero draws only a top face.
    let height: Double
    let kind: Kind
    /// Decor index from the map, so bushes, doors and the prop set draw. Zero
    /// is nothing.
    var decor: Int = 0

    enum Kind: Equatable, Sendable {
        case floor          // walkable ground, takes the checker
        case block          // a wall, cliff or building mass
        case water          // sits slightly below floor, its own colours
        case accentFloor    // the one tile the eye should go to
        /// A tall thin silhouette rather than a box — Vesper's cypress. Drawn
        /// in `deep`, which is why a grove reads as shadow mass at a glance.
        case spire
    }
}

/// Everything needed to draw one map, in draw order.
struct ISOScene: Equatable, Sendable {

    let palette: ISOPalette
    let solids: [ISOSolid]
    let width: Int
    let height: Int

    /// The slab the map sits on. Nocturne's floor has visible sides, and that
    /// mass is most of why the scene reads as an object rather than a texture.
    let plinthDepth: Double

    // MARK: Construction

    /// Blocks are one tile tall by default: enough to read as mass, low enough
    /// that a wall never hides the tile behind it.
    static let blockHeight: Double = 1.0

    /// Height by material, in storeys.
    ///
    /// A single height for everything made buildings read as kerbs — the thing
    /// that most separated the first isometric pass from the reference, where
    /// massing is doing most of the work. A house is now taller than a wall,
    /// a crag taller than a cliff, and the skyline of a town has a shape.
    static func height(ground: Int?, decor: Int?) -> Double {
        // Decor wins: a tree standing on a paved square is a tree, not paving.
        switch decor {
        case 18: return 1.5      // olive tree
        case 19: return 2.4      // cypress — the tallest thing in the world
        case 20: return 0.7      // boulder, low enough to see over
        default: break
        }
        switch ground {
        case 14: return 1.3      // cliff
        case 15: return 2.0      // crag
        case 16: return 1.5      // interior wall
        case 17: return 2.6      // house roof — a building, not a doorstep
        default: return blockHeight
        }
    }

    /// Cypresses are drawn as a silhouette rather than a box.
    static func isSpire(decor: Int?) -> Bool { decor == 19 }
    /// Water sits just below the floor so its edge catches the floor's side.
    static let waterDrop: Double = 0.18

    /// An interior takes its set with the sky subtracted — flat, no clouds, no
    /// stars. Nothing new is introduced; a device is removed.
    let isInterior: Bool

    /// Where the eye should go, and nothing else.
    ///
    /// Rule 2 of the art bible: one warm accent per scene, used for exactly one
    /// thing — the goal, the door, the lamp — and for nothing else. Without
    /// this the maps are correctly coloured and completely undirected.
    ///
    /// The map already knows which of its objects is the reason you came, so
    /// this reads it rather than asking every game to declare it again.
    /// Why a scene's accent went where it did. Reported rather than inferred,
    /// because a warp tile can also carry an object — the Tide Shrine's door
    /// stands on the platform that gates it — and inspecting the tile afterwards
    /// cannot tell which of the two won.
    enum AccentReason: String, Equatable, Sendable {
        case light      // a brazier, a lamp, a place to rest
        case door       // the fight or the sealed door this room is about
        case wayOut     // failing all that, the way onward
        case none
    }

    static func accent(on map: TMMap) -> (reason: AccentReason, points: [TMPoint]) {
        // A light beats a door, a door beats a way out. Only the winning
        // category is lit, so a map with a lamp does not also glow at every
        // doorway — that would be a floodlight, not an accent.
        let lights = map.allObjects.filter { $0.kind.hasPrefix("brazier") || $0.kind == "heal" }
        if !lights.isEmpty { return (.light, lights.map(\.at)) }

        let doors = map.allObjects.filter { $0.kind == "fight" || $0.kind == "summit_door" }
        if !doors.isEmpty { return (.door, doors.map(\.at)) }

        let ways = map.allWarps.map(\.at)
        return ways.isEmpty ? (.none, []) : (.wayOut, ways)
    }

    static func accentPoints(on map: TMMap) -> [TMPoint] { accent(on: map).points }

    let accents: [TMPoint]

    init(map: TMMap, palette: ISOPalette? = nil, accentAt: TMPoint? = nil) {
        let lit = accentAt.map { [$0] } ?? ISOScene.accentPoints(on: map)
        self.accents = lit
        let litSet = Set(lit)
        self.palette = palette ?? ISOPalette.named(map.palette)
        self.isInterior = map.isInterior
        self.width = map.width
        self.height = map.height
        self.plinthDepth = 1.6

        var built: [ISOSolid] = []
        built.reserveCapacity(map.width * map.height)

        for y in 0..<map.height {
            for x in 0..<map.width {
                let point = TMPoint(x: x, y: y)
                let ground = map.groundTile(at: point)
                let decor = map.tile(map.decor, at: point)
                let blocked = map.isBlocked(point)
                let isWater = ISOScene.isWater(ground)

                // Water is a hole in the slab, never a tower — drawing deep sea
                // as a raised block would wall the coast off from its own beach.
                if isWater {
                    built.append(ISOSolid(x: x, y: y, base: -ISOScene.waterDrop,
                                          height: 0, kind: .water))
                    continue
                }

                // Props block movement without becoming architecture: a fence
                // is drawn ON the ground, not extruded into a wall of it. The
                // walk-through decor (bush, flowers, door) rides the same path.
                if let d = decor, (21...32).contains(d) {
                    built.append(ISOSolid(x: x, y: y, base: 0, height: 0,
                                          kind: .floor, decor: d))
                    continue
                }

                if blocked {
                    built.append(ISOSolid(
                        x: x, y: y, base: 0,
                        height: ISOScene.height(ground: ground, decor: decor),
                        kind: ISOScene.isSpire(decor: decor) ? .spire : .block))
                    continue
                }

                built.append(ISOSolid(x: x, y: y, base: 0, height: 0,
                                      kind: litSet.contains(point) ? .accentFloor : .floor))
            }
        }

        // Painter's algorithm: further from the camera first. In this projection
        // that is ascending (x + y), and within a cell, lower before higher.
        self.solids = built.sorted {
            ($0.x + $0.y, $0.base) < ($1.x + $1.y, $1.base)
        }
    }

    /// Water tiles by index in the shared tileset. Kept in one place so the
    /// legend and the renderer cannot drift apart silently.
    static let waterTileIndices: Set<Int> = [12, 13]

    static func isWater(_ tile: Int?) -> Bool {
        guard let tile else { return false }
        return waterTileIndices.contains(tile)
    }

    /// The floor checker: two tones in a diagonal alternation, exactly as the
    /// prototypes do it. Using (x + y) rather than (x ^ y) keeps the bands
    /// running along the isometric axes rather than fighting them.
    static func usesAltTone(x: Int, y: Int) -> Bool {
        (x + y) % 2 == 1
    }
}
