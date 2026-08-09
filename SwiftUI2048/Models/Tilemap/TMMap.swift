//
//  TMMap.swift
//  SwiftUI2048
//
//  A tilemap, decoded from JSON.
//
//  Maps are content, so they live in Resources/Maps and never in Swift — the
//  same rule Salt and Rust follows. Editing a map, moving a warp or retuning an
//  encounter zone must not mean a recompile.
//
//  Coordinates are (x, y) with the origin top-left, because that is what every
//  tile editor and every exported layer array uses. `GridPosition` in
//  Models/Shared is (row, col) and is left alone for the board games.
//

import Foundation

// MARK: - Point

struct TMPoint: Codable, Hashable, Sendable {
    var x: Int
    var y: Int

    init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }

    func stepped(_ direction: GridDirection) -> TMPoint {
        TMPoint(x: x + direction.dx, y: y + direction.dy)
    }
}

extension GridDirection {
    /// Screen-space deltas. `up` is toward the top of the map, so y decreases.
    var dx: Int {
        switch self {
        case .left:  return -1
        case .right: return 1
        case .up, .down: return 0
        }
    }

    var dy: Int {
        switch self {
        case .up:   return -1
        case .down: return 1
        case .left, .right: return 0
        }
    }

    /// Row within a character sheet laid out down / up / left / right.
    var spriteRow: Int {
        switch self {
        case .down:  return 0
        case .up:    return 1
        case .left:  return 2
        case .right: return 3
        }
    }
}

// MARK: - Map furniture

struct TMLook: Codable, Equatable, Sendable {
    let x: Int
    let y: Int
    let text: String
}

struct TMFind: Codable, Equatable, Sendable {
    let x: Int
    let y: Int
    let text: String
    /// Optionally remembered by the run.
    let sets: String?
}

struct TMWarp: Codable, Equatable, Sendable {
    let x: Int
    let y: Int
    /// Destination map id, and where in it the player lands.
    let to: String
    let tx: Int
    let ty: Int
    /// Hidden until this flag is set — how a locked route opens.
    let requires: String?

    var at: TMPoint { TMPoint(x: x, y: y) }
    var destination: TMPoint { TMPoint(x: tx, y: ty) }
}

/// A rectangle that means something: wild encounters, a script trigger, a
/// change of music. `key` is interpreted by whichever game owns the map.
struct TMZone: Codable, Equatable, Sendable {

    enum Kind: String, Codable, Sendable {
        case encounter
        case trigger
    }

    let kind: Kind
    let key: String
    let x: Int
    let y: Int
    let w: Int
    let h: Int

    func contains(_ point: TMPoint) -> Bool {
        point.x >= x && point.x < x + w && point.y >= y && point.y < y + h
    }
}

/// Something standing on the map that is not the player: a person, a sign, a
/// boulder. Sunstone's puzzle objects are these with a `state`.
struct TMObject: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let x: Int
    let y: Int
    /// Frame name in the map's sprite atlas.
    let sprite: String?
    /// Interpreted by the owning game — "npc", "boulder", "brazier", "sign".
    let kind: String
    /// Mutable puzzle state. The map ships the initial value; the run owns the rest.
    let state: String?
    /// Dialogue or script id.
    let script: String?
    /// Whether the player can walk through it, independent of the collision layer.
    let solid: Bool?
    let requires: String?

    var at: TMPoint { TMPoint(x: x, y: y) }
    var blocks: Bool { solid ?? true }
}

// MARK: - The map

struct TMMap: Codable, Equatable, Sendable, Identifiable {

    let id: String
    let name: String
    let width: Int
    let height: Int
    /// Tileset image stem. Retained for the flat renderer; the isometric one
    /// draws everything and ignores it.
    let tileset: String
    /// Which scene palette this place uses — see ISOPalette and art-bible §2.
    /// A map picks one set and stays inside it; that is what makes seventeen
    /// independently-authored maps read as one world.
    ///
    /// `var` rather than `let` so Swift gives it a nil default in the memberwise
    /// init and existing fixtures keep compiling — the same reason SRNode.art is
    /// a var.
    var palette: String?
    /// Interiors take their set with the sky subtracted: a flat field of
    /// skyBottom, and no clouds, stars or moon. Nothing new is introduced.
    var interior: Bool?
    /// Where a new game starts, if this is the starting map.
    let spawn: TMPoint?

    /// Flat row-major arrays of tile indices, `width * height` long.
    /// Index 0 means "nothing here" on every layer except ground.
    let ground: [Int]
    let decor: [Int]?
    /// Drawn after the actors, so a treetop can overlap the player's head.
    let overlay: [Int]?

    /// Row-major, `width * height`. True means the tile cannot be walked on.
    let collision: [Bool]

    let warps: [TMWarp]?
    let zones: [TMZone]?
    let objects: [TMObject]?

    /// The world's murmur: a line for looking at a spot, a one-time find for
    /// searching it. This is Fallout's message-log trick — "You search the
    /// pot." — and it is most of what makes exploring feel like exploring.
    // `var` so the memberwise init defaults them to nil and the dozens of
    // existing test fixtures keep compiling — the third time this lesson has
    // been paid for in this codebase (SRNode.art, TMMap.palette, now these).
    var looks: [TMLook]?
    var finds: [TMFind]?
    /// Printed when the player arrives on this map.
    var enterText: String?

    var allLooks: [TMLook] { looks ?? [] }
    var allFinds: [TMFind] { finds ?? [] }

    func look(at point: TMPoint) -> TMLook? {
        allLooks.first { $0.x == point.x && $0.y == point.y }
    }

    func find(at point: TMPoint) -> TMFind? {
        allFinds.first { $0.x == point.x && $0.y == point.y }
    }

    var isInterior: Bool { interior ?? false }

    var allWarps: [TMWarp] { warps ?? [] }
    var allZones: [TMZone] { zones ?? [] }
    var allObjects: [TMObject] { objects ?? [] }

    // MARK: Queries

    func contains(_ point: TMPoint) -> Bool {
        point.x >= 0 && point.x < width && point.y >= 0 && point.y < height
    }

    private func index(_ point: TMPoint) -> Int? {
        guard contains(point) else { return nil }
        return point.y * width + point.x
    }

    /// Off-map counts as blocked, so nothing has to special-case the edges.
    func isBlocked(_ point: TMPoint) -> Bool {
        guard let index = index(point), index < collision.count else { return true }
        return collision[index]
    }

    func tile(_ layer: [Int]?, at point: TMPoint) -> Int? {
        guard let layer, let index = index(point), index < layer.count else { return nil }
        let value = layer[index]
        return value == 0 ? nil : value
    }

    func groundTile(at point: TMPoint) -> Int? {
        guard let index = index(point), index < ground.count else { return nil }
        return ground[index]
    }

    func warp(at point: TMPoint) -> TMWarp? {
        allWarps.first { $0.at == point }
    }

    func zones(at point: TMPoint) -> [TMZone] {
        allZones.filter { $0.contains(point) }
    }

    func object(at point: TMPoint) -> TMObject? {
        allObjects.first { $0.at == point }
    }

    /// Everything that is wrong with this map, in words. Used by the unit tests
    /// and by the Python map validators — a map with a warp to nowhere fails at
    /// the worst possible moment otherwise.
    func integrityProblems(knownMaps: Set<String>) -> [String] {
        var problems: [String] = []
        let expected = width * height

        if width <= 0 || height <= 0 {
            problems.append("\(id): degenerate size \(width)x\(height)")
            return problems
        }
        if ground.count != expected {
            problems.append("\(id): ground has \(ground.count) tiles, expected \(expected)")
        }
        if collision.count != expected {
            problems.append("\(id): collision has \(collision.count) entries, expected \(expected)")
        }
        for (label, layer) in [("decor", decor), ("overlay", overlay)] {
            if let layer, layer.count != expected {
                problems.append("\(id): \(label) has \(layer.count) tiles, expected \(expected)")
            }
        }
        for warp in allWarps {
            if !contains(warp.at) {
                problems.append("\(id): warp at (\(warp.x), \(warp.y)) is off the map")
            }
            if !knownMaps.isEmpty && !knownMaps.contains(warp.to) {
                problems.append("\(id): warp leads to unknown map '\(warp.to)'")
            }
            if isBlocked(warp.at) {
                problems.append("\(id): warp at (\(warp.x), \(warp.y)) sits on a blocked tile")
            }
        }
        for object in allObjects where !contains(object.at) {
            problems.append("\(id): object '\(object.id)' is off the map")
        }
        for zone in allZones where zone.w <= 0 || zone.h <= 0 {
            problems.append("\(id): zone '\(zone.key)' has no area")
        }
        if let spawn, isBlocked(spawn) {
            problems.append("\(id): spawn point is inside a wall")
        }
        return problems
    }
}

// MARK: - Loading

enum TMMapLoader {

    enum LoadError: LocalizedError {
        case missing(String)
        case unreadable(String, underlying: Error)

        var errorDescription: String? {
            switch self {
            case .missing(let name):
                return "Map '\(name)' is not in the bundle."
            case .unreadable(let name, let underlying):
                return "Map '\(name)' could not be read: \(underlying.localizedDescription)"
            }
        }
    }

    static func load(contentsOf url: URL) throws -> TMMap {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(TMMap.self, from: data)
    }

    /// Loads every map in a bundle subdirectory, keyed by id.
    static func loadAll(in subdirectory: String,
                        bundle: Bundle = TMBundle.current) throws -> [String: TMMap] {
        let urls = bundle.urls(forResourcesWithExtension: "json", subdirectory: subdirectory) ?? []
        var maps: [String: TMMap] = [:]
        for url in urls.sorted(by: { $0.lastPathComponent < $1.lastPathComponent }) {
            let name = url.deletingPathExtension().lastPathComponent
            do {
                let map = try load(contentsOf: url)
                maps[map.id] = map
            } catch {
                throw LoadError.unreadable(name, underlying: error)
            }
        }
        return maps
    }
}

/// Resolves to the app bundle in the app and the test bundle under test, for
/// the same reason `SRArtCatalog` does.
private final class TMBundleMarker {}

enum TMBundle {
    static let current = Bundle(for: TMBundleMarker.self)
}
