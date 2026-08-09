//
//  TilemapTests.swift
//  SwiftUI2048Tests
//
//  Two games are going to be built on this engine, so the failures worth
//  catching are the ones that would be indistinguishable from a content bug
//  later: walking through walls, a warp that drops you somewhere wrong, a
//  camera that shows the void, a "seeded" generator that is not reproducible.
//

import XCTest
import SwiftUI

final class TilemapTests: XCTestCase {

    // MARK: - Fixtures

    /// A room with a solid border, open inside.
    private func room(width: Int = 8, height: Int = 6,
                      warps: [TMWarp] = [], zones: [TMZone] = [],
                      objects: [TMObject] = [],
                      id: String = "room") -> TMMap {
        var collision = [Bool](repeating: false, count: width * height)
        for x in 0..<width {
            collision[x] = true
            collision[(height - 1) * width + x] = true
        }
        for y in 0..<height {
            collision[y * width] = true
            collision[y * width + width - 1] = true
        }
        return TMMap(id: id, name: id.capitalized, width: width, height: height,
                     tileset: "overworld", spawn: TMPoint(x: 1, y: 1),
                     ground: [Int](repeating: 1, count: width * height),
                     decor: nil, overlay: nil, collision: collision,
                     warps: warps.isEmpty ? nil : warps,
                     zones: zones.isEmpty ? nil : zones,
                     objects: objects.isEmpty ? nil : objects)
    }

    private func world(_ maps: [TMMap], start: String = "room", at: TMPoint? = nil) -> TMWorld {
        TMWorld(maps: Dictionary(uniqueKeysWithValues: maps.map { ($0.id, $0) }),
                startMap: start, start: at)
    }

    /// Walks a step to completion. The engine is driven by elapsed time, so a
    /// test has to supply it rather than wait for a run loop.
    private func completeStep(_ world: TMWorld) {
        world.advance(by: TMWorld.stepDuration)
    }

    // MARK: - Movement

    func testWalkingMovesOneTileAndSetsFacing() {
        let w = world([room()], at: TMPoint(x: 3, y: 3))
        XCTAssertTrue(w.walk(.right))
        XCTAssertEqual(w.position, TMPoint(x: 4, y: 3))
        XCTAssertEqual(w.facing, .right)
    }

    func testWalkingIntoAWallTurnsButDoesNotMove() {
        let w = world([room()], at: TMPoint(x: 1, y: 1))
        XCTAssertFalse(w.walk(.up), "the top row is solid")
        XCTAssertEqual(w.position, TMPoint(x: 1, y: 1))
        XCTAssertEqual(w.facing, .up, "turning is how you line up on a door")
    }

    func testAStepInProgressBlocksAnotherStep() {
        let w = world([room()], at: TMPoint(x: 3, y: 3))
        XCTAssertTrue(w.walk(.right))
        XCTAssertFalse(w.walk(.right), "already mid-step")
        XCTAssertEqual(w.position, TMPoint(x: 4, y: 3))
    }

    func testStepInterpolatesAndThenSettles() {
        let w = world([room()], at: TMPoint(x: 3, y: 3))
        w.walk(.right)

        w.advance(by: TMWorld.stepDuration / 2)
        XCTAssertTrue(w.isStepping)
        XCTAssertEqual(w.renderPosition.x, 3.5, accuracy: 0.01, "halfway between tiles")

        w.advance(by: TMWorld.stepDuration / 2)
        XCTAssertFalse(w.isStepping)
        XCTAssertEqual(w.renderPosition.x, 4.0, accuracy: 0.001)
    }

    func testLockedInputRefusesToWalk() {
        let w = world([room()], at: TMPoint(x: 3, y: 3))
        w.isInputLocked = true
        XCTAssertFalse(w.walk(.right))
        XCTAssertEqual(w.position, TMPoint(x: 3, y: 3))
    }

    func testWalkFrameAlternatesSoTheCycleReads() {
        let w = world([room()], at: TMPoint(x: 2, y: 3))
        let first = w.walkFrame
        w.walk(.right); completeStep(w)
        XCTAssertNotEqual(w.walkFrame, first)
        w.walk(.right); completeStep(w)
        XCTAssertEqual(w.walkFrame, first, "two frames, alternating")
    }

    // MARK: - Objects

    func testASolidObjectBlocksTheTileItStandsOn() {
        let rock = TMObject(id: "rock", x: 4, y: 3, sprite: nil, kind: "boulder",
                            state: nil, script: nil, solid: true, requires: nil)
        let w = world([room(objects: [rock])], at: TMPoint(x: 3, y: 3))
        XCTAssertFalse(w.walk(.right))
        XCTAssertEqual(w.position, TMPoint(x: 3, y: 3))
    }

    func testANonSolidObjectCanBeWalkedOver() {
        let mat = TMObject(id: "mat", x: 4, y: 3, sprite: nil, kind: "decal",
                           state: nil, script: nil, solid: false, requires: nil)
        let w = world([room(objects: [mat])], at: TMPoint(x: 3, y: 3))
        XCTAssertTrue(w.walk(.right))
    }

    func testAnObjectGatedOnAMissingFlagIsNotThereYet() {
        let gate = TMObject(id: "gate", x: 4, y: 3, sprite: nil, kind: "gate",
                            state: nil, script: nil, solid: true, requires: "has_key")
        let w = world([room(objects: [gate])], at: TMPoint(x: 3, y: 3))

        XCTAssertTrue(w.walk(.right), "without the flag the gate does not exist")
        XCTAssertFalse(w.visibleObjects.contains { $0.id == "gate" })

        let blocked = world([room(objects: [gate])], at: TMPoint(x: 3, y: 3))
        blocked.flags.insert("has_key")
        XCTAssertFalse(blocked.walk(.right), "with the flag it is solid")
        XCTAssertTrue(blocked.visibleObjects.contains { $0.id == "gate" })
    }

    func testInteractingActsOnTheTileYouFace() {
        let sign = TMObject(id: "sign", x: 3, y: 2, sprite: nil, kind: "sign",
                            state: nil, script: nil, solid: true, requires: nil)
        let w = world([room(objects: [sign])], at: TMPoint(x: 3, y: 3))

        var touched: String?
        w.onInteract = { touched = $0.id }

        XCTAssertNil(w.interact(), "facing down, nothing there")
        w.walk(.up)                                     // blocked, but turns
        XCTAssertEqual(w.interact()?.id, "sign")
        XCTAssertEqual(touched, "sign")
    }

    // MARK: - Warps

    func testSteppingOntoAWarpMovesToTheOtherMap() {
        let warp = TMWarp(x: 4, y: 3, to: "cave", tx: 2, ty: 2, requires: nil)
        let w = world([room(warps: [warp]), room(id: "cave")], at: TMPoint(x: 3, y: 3))

        var taken: TMWarp?
        w.onWarp = { taken = $0 }

        w.walk(.right)
        completeStep(w)

        XCTAssertEqual(w.map.id, "cave")
        XCTAssertEqual(w.position, TMPoint(x: 2, y: 2))
        XCTAssertEqual(taken?.to, "cave")
        XCTAssertFalse(w.isStepping, "you arrive standing still, not mid-stride")
    }

    func testAWarpDoesNotFireUntilTheStepCompletes() {
        let warp = TMWarp(x: 4, y: 3, to: "cave", tx: 2, ty: 2, requires: nil)
        let w = world([room(warps: [warp]), room(id: "cave")], at: TMPoint(x: 3, y: 3))

        w.walk(.right)
        w.advance(by: TMWorld.stepDuration / 2)
        XCTAssertEqual(w.map.id, "room", "still walking onto the tile")

        w.advance(by: TMWorld.stepDuration / 2)
        XCTAssertEqual(w.map.id, "cave")
    }

    func testALockedWarpIsInertUntilTheFlagIsSet() {
        let warp = TMWarp(x: 4, y: 3, to: "cave", tx: 2, ty: 2, requires: "boat")
        let w = world([room(warps: [warp]), room(id: "cave")], at: TMPoint(x: 3, y: 3))

        w.walk(.right); completeStep(w)
        XCTAssertEqual(w.map.id, "room", "no flag, no passage")

        w.flags.insert("boat")
        w.teleport(to: TMPoint(x: 3, y: 3))
        w.walk(.right); completeStep(w)
        XCTAssertEqual(w.map.id, "cave")
    }

    func testAWarpToAnUnknownMapIsIgnoredRatherThanCrashing() {
        let warp = TMWarp(x: 4, y: 3, to: "nowhere", tx: 2, ty: 2, requires: nil)
        let w = world([room(warps: [warp])], at: TMPoint(x: 3, y: 3))
        w.walk(.right); completeStep(w)
        XCTAssertEqual(w.map.id, "room")
        XCTAssertEqual(w.position, TMPoint(x: 4, y: 3))
    }

    // MARK: - Zones

    func testEnteringAZoneReportsItOnce() {
        let zone = TMZone(kind: .encounter, key: "shore", x: 4, y: 1, w: 2, h: 4)
        let w = world([room(zones: [zone])], at: TMPoint(x: 3, y: 3))

        var hits: [String] = []
        w.onZone = { zone, _ in hits.append(zone.key) }

        w.walk(.right); completeStep(w)
        XCTAssertEqual(hits, ["shore"])

        w.walk(.left); completeStep(w)
        XCTAssertEqual(hits, ["shore"], "leaving the zone must not report again")
    }

    func testZoneMembershipIsRectangular() {
        let zone = TMZone(kind: .encounter, key: "z", x: 2, y: 2, w: 3, h: 2)
        XCTAssertTrue(zone.contains(TMPoint(x: 2, y: 2)))
        XCTAssertTrue(zone.contains(TMPoint(x: 4, y: 3)))
        XCTAssertFalse(zone.contains(TMPoint(x: 5, y: 3)), "w is a count, not an inclusive bound")
        XCTAssertFalse(zone.contains(TMPoint(x: 4, y: 4)))
    }

    // MARK: - Camera

    func testCameraFollowsThePlayerInTheMiddleOfALargeMap() {
        let big = room(width: 40, height: 40)
        let w = world([big], at: TMPoint(x: 20, y: 20))
        let origin = w.cameraOrigin(viewportTiles: CGSize(width: 10, height: 10))
        XCTAssertEqual(origin.x, 15.5, accuracy: 0.01)
        XCTAssertEqual(origin.y, 15.5, accuracy: 0.01)
    }

    func testCameraClampsAtTheEdgesRatherThanShowingTheVoid() {
        let big = room(width: 40, height: 40)
        let w = world([big], at: TMPoint(x: 1, y: 1))
        let topLeft = w.cameraOrigin(viewportTiles: CGSize(width: 10, height: 10))
        XCTAssertEqual(topLeft.x, 0, accuracy: 0.001)
        XCTAssertEqual(topLeft.y, 0, accuracy: 0.001)

        w.teleport(to: TMPoint(x: 38, y: 38))
        let bottomRight = w.cameraOrigin(viewportTiles: CGSize(width: 10, height: 10))
        XCTAssertEqual(bottomRight.x, 30, accuracy: 0.001)
        XCTAssertEqual(bottomRight.y, 30, accuracy: 0.001)
    }

    func testAMapSmallerThanTheViewportIsCentredNotCornered() {
        let w = world([room(width: 6, height: 6)], at: TMPoint(x: 3, y: 3))
        let origin = w.cameraOrigin(viewportTiles: CGSize(width: 12, height: 12))
        XCTAssertEqual(origin.x, -3, accuracy: 0.001, "centred, so equal margins either side")
        XCTAssertEqual(origin.y, -3, accuracy: 0.001)
    }

    // MARK: - Map integrity

    func testACleanMapReportsNoProblems() {
        XCTAssertEqual(room().integrityProblems(knownMaps: ["room"]), [])
    }

    func testIntegrityCatchesTheMistakesAMapEditorMakes() {
        let broken = TMMap(id: "broken", name: "Broken", width: 4, height: 4,
                           tileset: "t", spawn: nil,
                           ground: [1, 1, 1],                      // too short
                           decor: nil, overlay: nil,
                           collision: [Bool](repeating: false, count: 16),
                           warps: [TMWarp(x: 99, y: 0, to: "gone", tx: 0, ty: 0, requires: nil)],
                           zones: [TMZone(kind: .trigger, key: "empty", x: 0, y: 0, w: 0, h: 2)],
                           objects: [TMObject(id: "lost", x: -1, y: 0, sprite: nil, kind: "k",
                                              state: nil, script: nil, solid: nil, requires: nil)])
        let problems = broken.integrityProblems(knownMaps: ["broken"])

        XCTAssertTrue(problems.contains { $0.contains("ground") }, "\(problems)")
        XCTAssertTrue(problems.contains { $0.contains("off the map") }, "\(problems)")
        XCTAssertTrue(problems.contains { $0.contains("unknown map") }, "\(problems)")
        XCTAssertTrue(problems.contains { $0.contains("no area") }, "\(problems)")
    }

    func testOffMapCountsAsBlocked() {
        let map = room()
        XCTAssertTrue(map.isBlocked(TMPoint(x: -1, y: 0)))
        XCTAssertTrue(map.isBlocked(TMPoint(x: 0, y: -1)))
        XCTAssertTrue(map.isBlocked(TMPoint(x: 999, y: 0)))
    }

    // MARK: - Decoding

    func testAMinimalMapDecodesFromJSON() throws {
        let json = """
        {"id":"m","name":"M","width":2,"height":2,"tileset":"t",
         "ground":[1,1,1,1],"collision":[false,false,false,true]}
        """.data(using: .utf8)!

        let map = try JSONDecoder().decode(TMMap.self, from: json)
        XCTAssertEqual(map.width, 2)
        XCTAssertNil(map.decor, "optional layers stay optional")
        XCTAssertTrue(map.isBlocked(TMPoint(x: 1, y: 1)))
        XCTAssertFalse(map.isBlocked(TMPoint(x: 0, y: 0)))
        XCTAssertEqual(map.allWarps, [])
    }

    // MARK: - Randomness

    func testTheSameSeedGivesTheSameSequence() {
        let a = TMSeededRandom(seed: 42)
        let b = TMSeededRandom(seed: 42)
        let first = (0..<50).map { _ in a.int(in: 1...100) }
        let second = (0..<50).map { _ in b.int(in: 1...100) }
        XCTAssertEqual(first, second)
    }

    func testDifferentSeedsDiverge() {
        let a = TMSeededRandom(seed: 1)
        let b = TMSeededRandom(seed: 2)
        XCTAssertNotEqual((0..<20).map { _ in a.int(in: 1...1000) },
                          (0..<20).map { _ in b.int(in: 1...1000) })
    }

    func testTheGeneratorStaysInsideItsRange() {
        let r = TMSeededRandom(seed: 7)
        for _ in 0..<2000 {
            let value = r.int(in: 3...9)
            XCTAssertGreaterThanOrEqual(value, 3)
            XCTAssertLessThanOrEqual(value, 9)
        }
    }

    func testASingleValueRangeIsNotAnInfiniteLoop() {
        let r = TMSeededRandom(seed: 3)
        XCTAssertEqual(r.int(in: 5...5), 5)
    }

    /// Modulo without rejection biases the low end, which would quietly drag
    /// every damage roll in both games toward its minimum.
    func testTheDistributionIsNotSkewed() {
        let r = TMSeededRandom(seed: 99)
        var buckets = [Int](repeating: 0, count: 6)
        let rolls = 60_000
        for _ in 0..<rolls { buckets[r.int(in: 0...5)] += 1 }

        let expected = Double(rolls) / 6
        for (face, count) in buckets.enumerated() {
            let drift = abs(Double(count) - expected) / expected
            XCTAssertLessThan(drift, 0.05, "face \(face) came up \(count) times, expected ~\(Int(expected))")
        }
    }

    func testShuffleIsReproducibleAndKeepsEveryElement() {
        let source = Array(1...20)
        let a = TMSeededRandom(seed: 11).shuffled(source)
        let b = TMSeededRandom(seed: 11).shuffled(source)
        XCTAssertEqual(a, b)
        XCTAssertEqual(a.sorted(), source, "a shuffle must not lose or duplicate anything")
        XCTAssertNotEqual(a, source, "and it should actually shuffle")
    }

    func testChanceHonoursItsBounds() {
        let r = TMSeededRandom(seed: 5)
        XCTAssertFalse(r.chance(0), "zero per cent never happens")
        for _ in 0..<100 { XCTAssertTrue(r.chance(100), "a hundred per cent always happens") }
    }
}

// MARK: - Isometric rendering

/// The isometric world is a port of the Vesper prototype rather than an
/// interpretation of it, so these check the port landed: the projection maths,
/// the fit, and that a scene actually draws pixels in the right colours.
final class ISORenderTests: XCTestCase {

    private func bundle() -> Bundle { Bundle(for: type(of: self)) }

    // MARK: Projection

    func testTheProjectionMatchesThePrototypeExactly() {
        let p = ISOProjection(scale: 1, origin: .zero, bob: 0)
        // px = (x - y) * 27, py = ((x + y) * 13.5 - z * 21)
        XCTAssertEqual(p.point(0, 0, 0), CGPoint(x: 0, y: 0))
        XCTAssertEqual(p.point(1, 0, 0), CGPoint(x: 27, y: 13.5))
        XCTAssertEqual(p.point(0, 1, 0), CGPoint(x: -27, y: 13.5))
        XCTAssertEqual(p.point(1, 1, 0), CGPoint(x: 0, y: 27))
        XCTAssertEqual(p.point(0, 0, 1), CGPoint(x: 0, y: -21), "one storey is 21 points up")
    }

    func testOffsetsAreScreenSpaceAndDoNotZoom() {
        let p = ISOProjection(scale: 2, origin: CGPoint(x: 100, y: 50), bob: 5)
        // Scale multiplies the geometry; origin and bob are added afterwards.
        XCTAssertEqual(p.point(1, 0, 0), CGPoint(x: 27 * 2 + 100, y: 13.5 * 2 + 50 + 5))
    }

    func testATopFaceIsATwoToOneDiamond() {
        let p = ISOProjection(scale: 1, origin: .zero, bob: 0)
        let c = p.corners(0, 0, 0)
        XCTAssertEqual(c.e.x - c.w.x, 54, "54 wide")
        XCTAssertEqual(c.s.y - c.n.y, 27, "27 tall — a true 2:1 isometric")
        XCTAssertEqual(c.n.x, c.s.x, accuracy: 0.001, "north and south share an x")
    }

    func testFittingFramesTheWholeMapInsideTheViewport() {
        let size = CGSize(width: 400, height: 800)
        let p = ISOProjection.fitting(width: 20, height: 20, plinth: 1.6, in: size)

        XCTAssertGreaterThan(p.scale, 0)
        XCTAssertLessThanOrEqual(p.scale, 2.4, "scale is clamped")

        // Every corner of the map must land on screen, with padding to spare.
        for (x, y) in [(0.0, 0.0), (20.0, 0.0), (20.0, 20.0), (0.0, 20.0)] {
            let point = p.point(x, y, 0)
            XCTAssertTrue((0...size.width).contains(point.x), "x \(point.x) off screen")
            XCTAssertTrue((0...size.height).contains(point.y), "y \(point.y) off screen")
        }
    }

    func testAWideMapIsNotClippedAtTheTips() {
        // The prototype's fitView never sampled the east and west tips and
        // under-measured the width; this port does, so a wide map still fits.
        let size = CGSize(width: 400, height: 400)
        let p = ISOProjection.fitting(width: 32, height: 8, plinth: 1.6, in: size)
        let east = p.point(32, 0, 0), west = p.point(0, 8, 0)
        XCTAssertGreaterThanOrEqual(west.x, 0)
        XCTAssertLessThanOrEqual(east.x, size.width)
    }

    // MARK: Scene

    private func room(width: Int = 6, height: Int = 6) -> TMMap {
        var collision = [Bool](repeating: false, count: width * height)
        for x in 0..<width { collision[x] = true; collision[(height - 1) * width + x] = true }
        for y in 0..<height { collision[y * width] = true; collision[y * width + width - 1] = true }
        return TMMap(id: "r", name: "R", width: width, height: height, tileset: "t",
                     spawn: TMPoint(x: 1, y: 1),
                     ground: [Int](repeating: 1, count: width * height),
                     decor: nil, overlay: nil, collision: collision,
                     warps: nil, zones: nil, objects: nil)
    }

    func testBlockedTilesBecomeRaisedBlocksAndTheRestFloor() {
        let scene = ISOScene(map: room(), palette: .dawn)
        XCTAssertEqual(scene.solids.count, 36)

        let corner = try? XCTUnwrap(scene.solids.first { $0.x == 0 && $0.y == 0 })
        XCTAssertEqual(corner?.kind, .block, "a wall tile rises")
        XCTAssertEqual(corner?.height, ISOScene.blockHeight)

        let inside = scene.solids.first { $0.x == 2 && $0.y == 2 }
        XCTAssertEqual(inside?.kind, .floor, "an open tile is flat")
        XCTAssertEqual(inside?.height, 0)
    }

    func testSolidsAreSortedBackToFront() {
        let scene = ISOScene(map: room(), palette: .dawn)
        // The painter's key is x + y ascending. Anything else and near blocks
        // are painted over by far ones.
        let keys = scene.solids.map { $0.x + $0.y }
        XCTAssertEqual(keys, keys.sorted(), "draw order must ascend in x + y")
    }

    /// Rule 2 of the art bible: one accent per scene, on exactly one kind of
    /// thing. A map that lights everything is as undirected as one that lights
    /// nothing, so the priority order matters more than the colour does.
    func testTheAccentGoesToOneKindOfThingOnly() throws {
        let bundle = Bundle(for: type(of: self))
        for subdirectory in ["Maps/Thalassa", "Maps/Sunstone"] {
            for map in try TMMapLoader.loadAll(in: subdirectory, bundle: bundle).values {
                let (reason, accents) = ISOScene.accent(on: map)
                XCTAssertNotEqual(reason, .none, "\(map.id) directs the eye nowhere")
                XCTAssertFalse(accents.isEmpty, "\(map.id) claims a reason but lights nothing")
                XCTAssertLessThanOrEqual(accents.count, 6,
                                         "\(map.id) lights \(accents.count) tiles — that is a floodlight")
            }
        }
    }

    func testALightBeatsADoorAndADoorBeatsAWayOut() {
        let brazier = TMObject(id: "b", x: 2, y: 2, sprite: nil, kind: "brazier_a",
                               state: nil, script: nil, solid: false, requires: nil)
        let fight = TMObject(id: "f", x: 3, y: 3, sprite: nil, kind: "fight",
                             state: nil, script: nil, solid: false, requires: nil)
        let warp = TMWarp(x: 1, y: 1, to: "elsewhere", tx: 0, ty: 0, requires: nil)

        func map(_ objects: [TMObject]) -> TMMap {
            TMMap(id: "m", name: "M", width: 6, height: 6, tileset: "t",
                  spawn: nil, ground: [Int](repeating: 1, count: 36), decor: nil,
                  overlay: nil, collision: [Bool](repeating: false, count: 36),
                  warps: [warp], zones: nil, objects: objects.isEmpty ? nil : objects)
        }

        XCTAssertEqual(ISOScene.accent(on: map([brazier, fight])).reason, .light, "a light wins")
        XCTAssertEqual(ISOScene.accent(on: map([brazier, fight])).points, [TMPoint(x: 2, y: 2)])
        XCTAssertEqual(ISOScene.accent(on: map([fight])).reason, .door, "then a door")
        XCTAssertEqual(ISOScene.accent(on: map([])).reason, .wayOut, "then the way out")
    }

    func testTheCheckerRunsAlongTheIsometricAxes() {
        XCTAssertFalse(ISOScene.usesAltTone(x: 0, y: 0))
        XCTAssertTrue(ISOScene.usesAltTone(x: 1, y: 0))
        XCTAssertTrue(ISOScene.usesAltTone(x: 0, y: 1))
        XCTAssertFalse(ISOScene.usesAltTone(x: 1, y: 1))
    }

    // MARK: Palettes

    func testEveryPaletteIsCompleteAndDistinct() {
        XCTAssertEqual(ISOPalette.all.count, 6)
        XCTAssertEqual(Set(ISOPalette.all.map(\.id)).count, 6, "ids must be unique")
        for palette in ISOPalette.all {
            XCTAssertNotEqual(palette.skyTop, palette.skyBottom, "\(palette.id): sky is a gradient")
            XCTAssertNotEqual(palette.leftFace, palette.rightFace,
                              "\(palette.id): the two faces must differ or the form goes flat")
            XCTAssertNotEqual(palette.surfaceTop, palette.surfaceAlt,
                              "\(palette.id): the checker needs two tones")
        }
    }

    func testAnUnknownPaletteNameFallsBackRatherThanCrashing() {
        XCTAssertEqual(ISOPalette.named("no_such_palette").id, "dawn")
        XCTAssertEqual(ISOPalette.named(nil).id, "dawn")
        XCTAssertEqual(ISOPalette.named("night").id, "night")
    }

    // MARK: Drawing

    /// Renders the real shipped maps so the art direction can be looked at
    /// rather than asserted about.
    @MainActor
    func testRendersEveryShippedMapForReview() throws {
        for (game, subdirectory) in [("thalassa", "Maps/Thalassa"), ("sunstone", "Maps/Sunstone")] {
            let maps = try TMMapLoader.loadAll(in: subdirectory, bundle: bundle())
            XCTAssertFalse(maps.isEmpty, "no \(game) maps in the test bundle")

            for map in maps.values.sorted(by: { $0.id < $1.id }) {
                let world = TMWorld(maps: [map.id: map], startMap: map.id)
                let renderer = ImageRenderer(
                    content: ISOWorldView(scene: ISOScene(map: map), world: world)
                        .frame(width: 480, height: 480))
                renderer.scale = 2

                #if canImport(UIKit)
                let image = try XCTUnwrap(renderer.uiImage, "\(map.id) produced no image")
                let url = URL(fileURLWithPath: NSTemporaryDirectory())
                    .appendingPathComponent("iso_\(game)_\(map.id).png")
                try XCTUnwrap(image.pngData()).write(to: url)
                XCTAssertGreaterThan(image.size.width, 0)
                #endif
            }
            print("RENDERED \(game): \(maps.count) maps")
        }
    }

    @MainActor
    func testTheWorldDrawsAndIsNotEmpty() throws {
        let maps = ["r": room(width: 10, height: 10)]
        let world = TMWorld(maps: maps, startMap: "r")
        let scene = ISOScene(map: maps["r"]!, palette: .waterGarden)

        let renderer = ImageRenderer(
            content: ISOWorldView(scene: scene, world: world).frame(width: 400, height: 400))
        renderer.scale = 2

        #if canImport(UIKit)
        let image = try XCTUnwrap(renderer.uiImage, "the isometric world produced no image")
        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("iso_world.png")
        try XCTUnwrap(image.pngData()).write(to: url)
        print("ISO RENDERED: \(url.path)")
        XCTAssertEqual(image.size.width, 400, accuracy: 1)
        #endif
    }
}

// MARK: - Dialogue

/// The dialogue engine's failure mode is mid-sentence, in front of the player:
/// an option that goes nowhere, an entry that never matches, a locked door
/// with no explanation. The integrity checker runs over every shipped
/// conversation so those fail here instead.
final class TMDialogueTests: XCTestCase {

    private func bundle() -> Bundle { Bundle(for: type(of: self)) }

    // MARK: Runner

    private var sample: TMDialogue {
        TMDialogue(id: "d", entries: [
            TMDialogueEntry(line: "after", requires: ["done"]),
            TMDialogueEntry(line: "start", requires: nil),
        ], lines: [
            TMDialogueLine(id: "start", speaker: "A", text: "Before.", options: [
                TMDialogueOption(id: "o1", text: "Do the thing", requires: nil,
                                 hint: nil, sets: ["done"], next: "mid"),
                TMDialogueOption(id: "o2", text: "Locked", requires: ["key"],
                                 hint: "Needs the key", sets: nil, next: nil),
            ]),
            TMDialogueLine(id: "mid", speaker: "A", text: "Middle.", options: []),
            TMDialogueLine(id: "after", speaker: "A", text: "After.", options: nil),
        ])
    }

    func testEntryGatingPicksTheFirstMatch() {
        XCTAssertEqual(sample.entryLine(flags: [])?.id, "start")
        XCTAssertEqual(sample.entryLine(flags: ["done"])?.id, "after",
                       "a character says something different once you have done the thing")
    }

    @MainActor
    func testChoosingSetsFlagsAndAdvances() {
        let runner = TMDialogueRunner()
        var setFlags: [String] = []
        runner.onSetFlag = { setFlags.append($0) }

        runner.begin(sample, speaker: "a", flags: [])
        XCTAssertEqual(runner.line?.id, "start")

        let options = runner.options(flags: [])
        XCTAssertEqual(options.count, 2)
        XCTAssertFalse(options[1].isAvailable)
        XCTAssertEqual(options[1].hint, "Needs the key", "a locked option explains itself")

        runner.choose(options[0])
        XCTAssertEqual(setFlags, ["done"])
        XCTAssertEqual(runner.line?.id, "mid")
    }

    @MainActor
    func testChoosingALockedOptionIsInert() {
        let runner = TMDialogueRunner()
        runner.begin(sample, speaker: "a", flags: [])
        let locked = runner.options(flags: []).first { !$0.isAvailable }!
        runner.choose(locked)
        XCTAssertEqual(runner.line?.id, "start", "a locked door does not open by pushing")
    }

    @MainActor
    func testAnOptionWithNoNextEndsTheConversation() {
        let runner = TMDialogueRunner()
        var ended = false
        runner.onEnd = { ended = true }
        runner.begin(sample, speaker: "a", flags: ["key"])
        let open = runner.options(flags: ["key"])[1]
        XCTAssertTrue(open.isAvailable)
        runner.choose(open)
        XCTAssertFalse(runner.isActive)
        XCTAssertTrue(ended)
    }

    // MARK: Shipped content

    func testEveryShippedDialogueSurvivesTheIntegrityChecker() throws {
        var checked = 0
        if let url = bundle().url(forResource: "thalassa_content", withExtension: "json") {
            let content = try PKContentLoader.load(contentsOf: url)
            for dialogue in content.allDialogues {
                XCTAssertEqual(TMDialogueRunner.integrityProblems(in: dialogue), [],
                               "thalassa/\(dialogue.id)")
                checked += 1
            }
        }
        if let url = bundle().url(forResource: "sunstone_content", withExtension: "json") {
            let content = try GSContentLoader.load(contentsOf: url)
            for dialogue in content.allDialogues {
                XCTAssertEqual(TMDialogueRunner.integrityProblems(in: dialogue), [],
                               "sunstone/\(dialogue.id)")
                checked += 1
            }
        }
        // Zero dialogues is legal before the writing lands; after it lands this
        // number should be well into double figures.
        print("DIALOGUES CHECKED: \(checked)")
    }

    /// Every npc object on every map must name a dialogue that exists — the
    /// alternative is a person who turns to face you and says nothing.
    func testEveryPlacedNPCHasItsConversation() throws {
        let pairs: [(String, Set<String>)] = try [
            ("Maps/Thalassa", Set((bundle().url(forResource: "thalassa_content", withExtension: "json")
                .map { try PKContentLoader.load(contentsOf: $0).allDialogues.map(\.id) } ?? []))),
            ("Maps/Sunstone", Set((bundle().url(forResource: "sunstone_content", withExtension: "json")
                .map { try GSContentLoader.load(contentsOf: $0).allDialogues.map(\.id) } ?? []))),
        ]
        for (subdirectory, known) in pairs {
            for map in try TMMapLoader.loadAll(in: subdirectory, bundle: bundle()).values {
                for object in map.allObjects where object.kind == "npc" {
                    XCTAssertTrue(known.contains(object.script ?? ""),
                                  "\(map.id)/\(object.id) names missing dialogue '\(object.script ?? "nil")'")
                }
            }
        }
    }
}
