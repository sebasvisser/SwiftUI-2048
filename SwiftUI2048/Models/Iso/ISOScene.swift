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

    enum Kind: Equatable, Sendable {
        case floor          // walkable ground, takes the checker
        case block          // a wall, cliff or building mass
        case water          // sits slightly below floor, its own colours
        case accentFloor    // the one tile the eye should go to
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
    /// Water sits just below the floor so its edge catches the floor's side.
    static let waterDrop: Double = 0.18

    /// An interior takes its set with the sky subtracted — flat, no clouds, no
    /// stars. Nothing new is introduced; a device is removed.
    let isInterior: Bool

    init(map: TMMap, palette: ISOPalette? = nil, accentAt: TMPoint? = nil) {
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
                let blocked = map.isBlocked(point)
                let isWater = ISOScene.isWater(map.groundTile(at: point))

                let kind: ISOSolid.Kind
                if isWater && !blocked {
                    kind = .water
                } else if blocked {
                    kind = .block
                } else if point == accentAt {
                    kind = .accentFloor
                } else {
                    kind = .floor
                }

                switch kind {
                case .water:
                    built.append(ISOSolid(x: x, y: y, base: -ISOScene.waterDrop,
                                          height: 0, kind: .water))
                case .block:
                    // Deep water reads as a hole rather than a wall: it is
                    // blocked, but drawing it as a tower would wall the sea off.
                    if isWater {
                        built.append(ISOSolid(x: x, y: y, base: -ISOScene.waterDrop,
                                              height: 0, kind: .water))
                    } else {
                        built.append(ISOSolid(x: x, y: y, base: 0,
                                              height: ISOScene.blockHeight, kind: .block))
                    }
                case .floor, .accentFloor:
                    built.append(ISOSolid(x: x, y: y, base: 0, height: 0, kind: kind))
                }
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
