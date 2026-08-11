//
//  TMWorld.swift
//  SwiftUI2048
//
//  Walking around a tilemap.
//
//  Movement is tile-to-tile with the step interpolated for smoothness, which is
//  the grammar these games are built on: the player is always either standing on
//  a tile or moving between exactly two.
//
//  There is no Timer and no CADisplayLink. The view drives this from
//  `TimelineView(.animation)` by calling `advance(to:)`, so nothing on the run
//  loop holds a reference to the world and there is no pause method to forget.
//

import Foundation
import Observation

@Observable
final class TMWorld {

    /// Seconds to cross one tile. Slow enough to read, quick enough not to nag.
    static let stepDuration: TimeInterval = 0.18

    // MARK: State

    private(set) var maps: [String: TMMap]
    private(set) var map: TMMap

    private(set) var position: TMPoint
    private(set) var facing: GridDirection = .down

    /// Where the current step began, and how far through it we are (0...1).
    private(set) var previousPosition: TMPoint
    private(set) var stepProgress: Double = 1

    /// Alternates each completed step so the walk cycle reads as walking.
    private(set) var walkFrame: Int = 0

    /// Flags the owning game has set. Warps and objects can require them.
    var flags: Set<String> = []

    /// Per-run object state, keyed by object id. The map ships the initial value
    /// and the run owns everything after that — a boulder that has been lifted
    /// stays lifted without the map being rewritten.
    var objectStates: [String: String] = [:]

    /// Supplied by the owning game: given an object and its current state, does
    /// it block movement? Sunstone's puzzles turn solid things passable, which
    /// the engine has no opinion about. Nil falls back to the object's own flag.
    var isSolid: ((TMObject, String?) -> Bool)?

    /// Blocks input while a script, battle or transition owns the screen.
    var isInputLocked = false

    /// Where wandering NPCs currently stand, keyed by object id. An NPC drifts
    /// a step every few seconds within a small radius of home, which is the
    /// difference between a village and a diorama of one.
    private(set) var objectOffsets: [String: TMPoint] = [:]
    private var wanderClock: TimeInterval = 0
    var wanderRandom: TMRandomSource?

    /// The tile an object currently occupies, wander included.
    func currentPosition(of object: TMObject) -> TMPoint {
        objectOffsets[object.id] ?? object.at
    }

    // MARK: Events out

    /// Called when a step finishes on a tile inside a zone.
    var onZone: ((TMZone, TMPoint) -> Void)?
    /// Called after a warp has moved the player.
    var onWarp: ((TMWarp) -> Void)?
    /// Called when the player interacts with an object they are facing.
    var onInteract: ((TMObject) -> Void)?

    // MARK: Init

    init(maps: [String: TMMap], startMap: String, start: TMPoint? = nil) {
        self.maps = maps
        guard let first = maps[startMap] else {
            preconditionFailure("TMWorld started on unknown map '\(startMap)'")
        }
        self.map = first
        let spawn = start ?? first.spawn ?? TMPoint(x: 0, y: 0)
        self.position = spawn
        self.previousPosition = spawn
    }

    // MARK: Queries

    var isStepping: Bool { stepProgress < 1 }

    /// Where to draw the actor, in tiles, part-way between two cells.
    var renderPosition: CGPoint {
        let t = stepProgress
        return CGPoint(
            x: Double(previousPosition.x) + (Double(position.x) - Double(previousPosition.x)) * t,
            y: Double(previousPosition.y) + (Double(position.y) - Double(previousPosition.y)) * t
        )
    }

    /// The tile the player would interact with — the one they face.
    var facedPoint: TMPoint { position.stepped(facing) }

    func canEnter(_ point: TMPoint) -> Bool {
        guard map.contains(point), !map.isBlocked(point) else { return false }
        if let object = map.object(at: point), isPresent(object), blocks(object) { return false }
        return true
    }

    /// The object's current state: the run's value if it has one, otherwise
    /// whatever the map shipped.
    func state(of object: TMObject) -> String? {
        objectStates[object.id] ?? object.state
    }

    func blocks(_ object: TMObject) -> Bool {
        isSolid?(object, state(of: object)) ?? object.blocks
    }

    /// An object gated behind a flag the player does not have is not there yet.
    private func isPresent(_ object: TMObject) -> Bool {
        guard let required = object.requires else { return true }
        return flags.contains(required)
    }

    private func isOpen(_ warp: TMWarp) -> Bool {
        guard let required = warp.requires else { return true }
        return flags.contains(required)
    }

    var visibleObjects: [TMObject] {
        map.allObjects.filter(isPresent)
    }

    // MARK: Input

    /// Begins a step, or turns on the spot when the way is blocked.
    ///
    /// Turning still happens when the move fails, because walking into a wall
    /// and ending up facing it is what lets a player line up on a door or a
    /// sign without a separate control.
    @discardableResult
    func walk(_ direction: GridDirection) -> Bool {
        guard !isInputLocked, !isStepping else { return false }

        facing = direction
        let target = position.stepped(direction)
        guard canEnter(target) else { return false }

        previousPosition = position
        position = target
        stepProgress = 0
        return true
    }

    /// Acts on whatever the player is facing.
    @discardableResult
    func interact() -> TMObject? {
        guard !isInputLocked, !isStepping else { return nil }
        guard let object = map.object(at: facedPoint), isPresent(object) else { return nil }
        onInteract?(object)
        return object
    }

    // MARK: Clock

    /// Advances the current step. `delta` is seconds since the last call.
    func advance(by delta: TimeInterval) {
        advanceWanderers(by: delta)
        guard isStepping, delta > 0 else { return }

        stepProgress = min(1, stepProgress + delta / TMWorld.stepDuration)
        guard stepProgress >= 1 else { return }

        previousPosition = position
        walkFrame = (walkFrame + 1) % 2
        arrive()
    }

    private func advanceWanderers(by delta: TimeInterval) {
        guard delta > 0, let random = wanderRandom else { return }
        wanderClock += delta
        guard wanderClock >= 2.8 else { return }
        wanderClock = 0

        for object in map.allObjects where object.kind == "npc" {
            // Half of them stand still each beat; a village where everyone
            // moves at once reads as a dance.
            guard random.chance(50) else { continue }
            let home = object.at
            let current = currentPosition(of: object)
            guard let direction = random.element(from: GridDirection.allCases) else { continue }
            let target = current.stepped(direction)

            guard abs(target.x - home.x) <= 2, abs(target.y - home.y) <= 2,
                  map.contains(target), !map.isBlocked(target),
                  map.object(at: target) == nil,
                  target != position,
                  !map.allObjects.contains(where: { currentPosition(of: $0) == target })
            else { continue }
            // Never drift to a tile with a solid directly to its screen-front:
            // the isometric painter draws that solid after the figure, and a
            // villager half-swallowed by a wall reads as a spawn bug, not a
            // stroll.
            //
            // This also happens to keep villagers out of doorways, which
            // would otherwise wall off half a map with no way to ask them to
            // move: every one-tile gap has two opposite blocked neighbours,
            // so either its south or its east is solid and the rule above
            // already refuses it. A separate chokepoint check was written,
            // measured against this, and deleted as dead code.
            let south = TMPoint(x: target.x, y: target.y + 1)
            let east = TMPoint(x: target.x + 1, y: target.y)
            if map.contains(south), map.isBlocked(south) { continue }
            if map.contains(east), map.isBlocked(east) { continue }
            objectOffsets[object.id] = target
        }
    }

    /// Everything that happens because the player is now standing here.
    private func arrive() {
        if let warp = map.warp(at: position), isOpen(warp) {
            take(warp)
            return
        }
        for zone in map.zones(at: position) {
            onZone?(zone, position)
        }
    }

    private func take(_ warp: TMWarp) {
        guard let destination = maps[warp.to] else { return }
        map = destination
        position = warp.destination
        previousPosition = warp.destination
        stepProgress = 1
        onWarp?(warp)
    }

    /// Moves the player without walking — for a script, a battle return, or a
    /// loaded save.
    func teleport(to point: TMPoint, on mapID: String? = nil, facing newFacing: GridDirection? = nil) {
        if let mapID, let destination = maps[mapID] {
            map = destination
        }
        position = point
        previousPosition = point
        stepProgress = 1
        if let newFacing { facing = newFacing }
    }

    // MARK: Camera

    /// Top-left of the visible window, in tiles.
    ///
    /// Centred on the player, then clamped so the view never runs off the edge
    /// of the map. A map smaller than the viewport is centred instead, because
    /// clamping a too-small map pins it into a corner.
    func cameraOrigin(viewportTiles size: CGSize) -> CGPoint {
        let actor = renderPosition
        var x = actor.x + 0.5 - size.width / 2
        var y = actor.y + 0.5 - size.height / 2

        if Double(map.width) <= size.width {
            x = (Double(map.width) - size.width) / 2
        } else {
            x = min(max(0, x), Double(map.width) - size.width)
        }

        if Double(map.height) <= size.height {
            y = (Double(map.height) - size.height) / 2
        } else {
            y = min(max(0, y), Double(map.height) - size.height)
        }

        return CGPoint(x: x, y: y)
    }
}
