//
//  SunstoneTests.swift
//  SwiftUI2048Tests
//
//  The failure this game is uniquely prone to is an unwinnable run: an ability
//  locked behind a door that needs that ability. It is invisible to the
//  compiler, invisible to a map validator, and only shows up when somebody
//  plays for an hour and gets stuck. The reachability test at the bottom
//  simulates a whole playthrough to prove it cannot happen.
//

import XCTest
import SwiftUI

final class SunstoneTests: XCTestCase {

    private func shipped() throws -> GSContent {
        try GSContentLoader.loadBundled(Bundle(for: type(of: self)))
    }

    private func maps() throws -> [String: TMMap] {
        try TMMapLoader.loadAll(in: "Maps/Sunstone", bundle: Bundle(for: type(of: self)))
    }

    // MARK: - Puzzle rules

    func testAnAbilityMovesAnObjectToItsNextState() throws {
        let content = try shipped()
        let boulder = try XCTUnwrap(content.objectKind("boulder"))

        XCTAssertTrue(boulder.isSolid(in: nil), "it starts in the way")
        XCTAssertEqual(boulder.result(of: .lift, from: nil), "cleared")
        XCTAssertNil(boulder.result(of: .scorch, from: nil), "only one ability answers")
        XCTAssertFalse(boulder.isSolid(in: "cleared"))
    }

    /// An obstacle should teach exactly one ability. The single exception is the
    /// summit door, which is deliberately opened by lighting three braziers
    /// rather than by an ability — the game's one puzzle about searching.
    func testEachBlockingKindAnswersToExactlyOneAbility() throws {
        let content = try shipped()
        let flagOpened: Set<String> = ["summit_door"]

        for kind in content.objectKinds where kind.isSolid(in: nil) {
            let answers = kind.responders(from: nil)
            if flagOpened.contains(kind.id) {
                XCTAssertTrue(answers.isEmpty,
                              "\(kind.id) is meant to open on flags, not on an ability")
                XCTAssertTrue(kind.states.keys.contains { !kind.isSolid(in: $0) },
                              "\(kind.id) has no passable state, so it can never open at all")
            } else {
                XCTAssertEqual(answers.count, 1,
                               "\(kind.id) is blocked by \(answers.count) abilities; an obstacle "
                               + "should teach exactly one")
            }
        }
    }

    func testAnObjectCannotBeSolvedTwice() throws {
        let content = try shipped()
        let boulder = try XCTUnwrap(content.objectKind("boulder"))
        XCTAssertNil(boulder.result(of: .lift, from: "cleared"),
                     "a cleared boulder must not re-trigger and inflate the puzzle count")
    }

    func testBraziersSetTheirFlagsAndAreAllDistinct() throws {
        let content = try shipped()
        let braziers = content.objectKinds.filter { $0.id.hasPrefix("brazier") }
        XCTAssertEqual(braziers.count, 3)

        var flags: Set<String> = []
        for brazier in braziers {
            let lit = try XCTUnwrap(brazier.result(of: .scorch, from: nil))
            let flag = try XCTUnwrap(brazier.states[lit]?.flag, "\(brazier.id) sets no flag")
            XCTAssertFalse(brazier.isSolid(in: nil), "a brazier never blocks the way")
            flags.insert(flag)
        }
        XCTAssertEqual(flags.count, 3, "three braziers sharing a flag would open the door early")
    }

    func testEveryStateNamedByATransitionExists() throws {
        let content = try shipped()
        for kind in content.objectKinds {
            XCTAssertNotNil(kind.states[kind.initial], "\(kind.id) starts in an undefined state")
            for (from, byAbility) in kind.transitions {
                XCTAssertNotNil(kind.states[from], "\(kind.id) transitions from undefined '\(from)'")
                for (ability, to) in byAbility {
                    XCTAssertNotNil(kind.states[to],
                                    "\(kind.id): \(ability) leads to undefined state '\(to)'")
                    XCTAssertNotNil(GSAbility(rawValue: ability),
                                    "\(kind.id) names unknown ability '\(ability)'")
                }
            }
        }
    }

    // MARK: - Combat rules

    func testWeaknessDoublesAndResistanceHalves() {
        let plain = GSRules.damage(power: 30, attack: 24, defence: 16,
                                   weak: false, resisted: false, variance: 100)
        let weak = GSRules.damage(power: 30, attack: 24, defence: 16,
                                  weak: true, resisted: false, variance: 100)
        let resisted = GSRules.damage(power: 30, attack: 24, defence: 16,
                                      weak: false, resisted: true, variance: 100)
        XCTAssertEqual(weak, plain * 2, accuracy: 1)
        XCTAssertEqual(resisted, plain / 2, accuracy: 1)
    }

    func testAPlainAttackIsNeverWeakOrResisted() throws {
        let content = try shipped()
        let strike = try XCTUnwrap(content.move("strike"))
        let cinder = try XCTUnwrap(content.enemy("cinder"))
        let result = GSRules.multiplier(of: strike, against: cinder)
        XCTAssertFalse(result.weak)
        XCTAssertFalse(result.resisted, "a free attack stays useful when ether runs out")
    }

    func testAHitAlwaysDoesSomethingAndZeroPowerDoesNot() {
        XCTAssertGreaterThanOrEqual(
            GSRules.damage(power: 1, attack: 1, defence: 999, weak: false, resisted: true, variance: 90), 1)
        XCTAssertEqual(
            GSRules.damage(power: 0, attack: 50, defence: 10, weak: true, resisted: false, variance: 100), 0)
    }

    // MARK: - Battle

    private func battle(seed: UInt64 = 3, encounter: String = "enc_road") throws -> GSBattle {
        let content = try shipped()
        return try XCTUnwrap(GSBattle(party: [content.fighter("sela")!],
                                      encounter: content.encounter(encounter)!,
                                      content: content,
                                      random: TMSeededRandom(seed: seed)))
    }

    func testTheSameSeedPlaysOutIdentically() throws {
        func run() throws -> ([Int], [String]) {
            let b = try battle()
            b.use(b.availableMoves.first!, on: b.livingEnemies.first?.id)
            return (b.enemies.map(\.health), b.log)
        }
        let first = try run()
        let second = try run()
        XCTAssertEqual(first.0, second.0)
        XCTAssertEqual(first.1, second.1)
    }

    func testUsingAnAbilitySpendsEther() throws {
        let b = try battle()
        let move = try XCTUnwrap(b.availableMoves.first { $0.cost > 0 })
        let before = try XCTUnwrap(b.activeAlly?.ether)
        b.use(move, on: b.livingEnemies.first?.id)
        XCTAssertEqual(b.allies[0].ether, before - move.cost)
    }

    func testAMoveYouCannotAffordDoesNothing() throws {
        let b = try battle()
        let move = try XCTUnwrap(b.availableMoves.first { $0.cost > 0 })
        // Drain the pool by repeatedly casting.
        var guard_ = 0
        while b.canAfford(move), b.outcome == .ongoing, guard_ < 20 {
            b.use(move, on: b.livingEnemies.first?.id)
            guard_ += 1
        }
        if b.outcome == .ongoing {
            let health = b.enemies.map(\.health)
            b.use(move, on: b.livingEnemies.first?.id)
            XCTAssertEqual(b.enemies.map(\.health), health, "an unaffordable move must be inert")
        }
    }

    func testHoldingRestoresEtherWithoutExceedingTheMaximum() throws {
        let b = try battle()
        let move = try XCTUnwrap(b.availableMoves.first { $0.cost > 0 })
        b.use(move, on: b.livingEnemies.first?.id)
        let spent = b.allies[0].ether
        b.defend()
        XCTAssertGreaterThan(b.allies[0].ether, spent)
        XCTAssertLessThanOrEqual(b.allies[0].ether, b.allies[0].maxEther)
    }

    func testASweepHitsEveryLivingEnemy() throws {
        let content = try shipped()
        let b = try XCTUnwrap(GSBattle(party: [content.fighter("sela")!],
                                       encounter: content.encounter("enc_road")!,
                                       content: content, random: TMSeededRandom(seed: 5)))
        let sweep = try XCTUnwrap(b.availableMoves.first { $0.isSweep })
        let before = b.enemies.map(\.health)
        b.use(sweep, on: nil)
        for (index, health) in b.enemies.enumerated() where before[index] > 0 {
            XCTAssertLessThan(health.health, before[index], "enemy \(index) was not hit")
        }
    }

    func testKillingEverythingWinsAndLosingEveryoneLoses() throws {
        let content = try shipped()

        let winnable = try XCTUnwrap(GSBattle(party: content.fighters,
                                              encounter: content.encounter("enc_road")!,
                                              content: content, random: TMSeededRandom(seed: 11)))
        var guard_ = 0
        while winnable.outcome == .ongoing, guard_ < 200 {
            winnable.use(winnable.availableMoves.first!, on: winnable.livingEnemies.first?.id)
            guard_ += 1
        }
        XCTAssertEqual(winnable.outcome, .won)

        let doomed = try XCTUnwrap(GSBattle(party: [content.fighter("tessa")!],
                                            encounter: content.encounter("enc_summit")!,
                                            content: content, random: TMSeededRandom(seed: 2)))
        guard_ = 0
        while doomed.outcome == .ongoing, guard_ < 400 {
            doomed.use(doomed.availableMoves.first!, on: doomed.livingEnemies.first?.id)
            guard_ += 1
        }
        XCTAssertEqual(doomed.outcome, .lost, "one fighter should not beat the finale")
    }

    func testAnEmptyPartyOrEmptyEncounterCannotStartAFight() throws {
        let content = try shipped()
        XCTAssertNil(GSBattle(party: [], encounter: content.encounter("enc_road")!,
                              content: content, random: TMSeededRandom(seed: 1)))
    }

    func testAWoundCarriedInIsNeverFatalBeforeTheFightStarts() throws {
        let b = try battle()
        b.setHealth(of: 0, to: -50)
        XCTAssertEqual(b.allies[0].health, 1,
                       "starting a fight already down would be unwinnable through no choice made")
        b.setHealth(of: 0, to: 9_999)
        XCTAssertEqual(b.allies[0].health, b.allies[0].maxHealth)
    }

    // MARK: - Save

    func testASaveRoundTripsLosslessly() throws {
        var state = GSSaveState(startMap: "village", at: TMPoint(x: 4, y: 5), seed: 88)
        state.abilities = [.lift, .scorch]
        state.flags = ["beat_road", "lit_a"]
        state.objectStates[GSSaveState.key(map: "village", object: "v_gap")] = "bridged"
        state.puzzlesSolved = 3
        state.facingDirection = .right

        let restored = try JSONDecoder().decode(
            GSSaveState.self, from: try JSONEncoder().encode(state))
        XCTAssertEqual(restored, state)
        XCTAssertEqual(restored.abilities, [.lift, .scorch])
        XCTAssertEqual(restored.facingDirection, .right)
    }

    func testObjectStateIsScopedToItsMap() {
        var state = GSSaveState(startMap: "village", at: TMPoint(x: 0, y: 0), seed: 1)
        state.objectStates[GSSaveState.key(map: "village", object: "boulder")] = "cleared"
        state.objectStates[GSSaveState.key(map: "stone_deep", object: "boulder")] = "idle"
        XCTAssertEqual(state.objectStates["village/boulder"], "cleared")
        XCTAssertEqual(state.objectStates["stone_deep/boulder"], "idle",
                       "two maps must be able to reuse an object id")
    }

    func testAnOlderSaveIsDiscarded() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("GSStoreTest-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = GSSaveStore(directory: directory)
        var state = GSSaveState(startMap: "village", at: TMPoint(x: 1, y: 1), seed: 2)
        state.version = GSSaveState.currentVersion + 1
        XCTAssertTrue(store.save(state))
        XCTAssertNil(store.load())
    }

    // MARK: - Shipped content

    func testEveryEncounterFieldsRealEnemies() throws {
        let content = try shipped()
        for encounter in content.encounters {
            XCTAssertFalse(encounter.enemies.isEmpty, "\(encounter.id) has no enemies")
            for id in encounter.enemies {
                XCTAssertNotNil(content.enemy(id), "\(encounter.id) fields unknown enemy '\(id)'")
            }
        }
    }

    func testEveryFighterAndEnemyKnowsRealMoves() throws {
        let content = try shipped()
        for fighter in content.fighters {
            XCTAssertFalse(fighter.moves.isEmpty, "\(fighter.id) has no moves")
            XCTAssertTrue(fighter.moves.contains { content.move($0)?.cost == 0 },
                          "\(fighter.id) has no free move and would be useless without ether")
            for id in fighter.moves {
                XCTAssertNotNil(content.move(id), "\(fighter.id) knows unknown move '\(id)'")
            }
        }
        for enemy in content.enemies {
            for id in enemy.moves {
                XCTAssertNotNil(content.move(id), "\(enemy.id) knows unknown move '\(id)'")
            }
        }
    }

    func testEveryAbilityIsGrantedExactlyOnce() throws {
        let content = try shipped()
        let granted = content.encounters.compactMap(\.grants)
        XCTAssertEqual(Set(granted).count, GSAbility.allCases.count,
                       "missing: \(Set(GSAbility.allCases).subtracting(granted))")
        XCTAssertEqual(granted.count, Set(granted).count, "an ability is granted twice")
    }

    func testEveryEndingIsReachableInPrinciple() throws {
        let content = try shipped()
        XCTAssertFalse(content.endings.isEmpty)
        let obtainable = Set(content.encounters.compactMap(\.flag))
            .union(content.encounters.compactMap(\.reward))
            .union(content.objectKinds.flatMap { $0.states.values.compactMap(\.flag) })
        for ending in content.endings {
            for flag in ending.requires {
                XCTAssertTrue(obtainable.contains(flag),
                              "ending \(ending.id) needs '\(flag)', which nothing grants")
            }
        }
    }

    // MARK: - Maps

    func testShippedMapsAreStructurallySound() throws {
        let all = try maps()
        XCTAssertFalse(all.isEmpty)
        var problems: [String] = []
        for map in all.values {
            problems.append(contentsOf: map.integrityProblems(knownMaps: Set(all.keys)))
        }
        XCTAssertEqual(problems, [], "\(problems)")
    }

    func testEveryPlacedObjectAndEncounterIsReal() throws {
        let content = try shipped()
        for map in try maps().values {
            for object in map.allObjects {
                switch object.kind {
                case "sign", "rest":
                    continue
                case "npc":
                    XCTAssertNotNil(object.script.flatMap { content.dialogue($0) },
                                    "\(map.id) places npc with unknown dialogue '\(object.script ?? "nil")'")
                case "fight":
                    XCTAssertNotNil(object.script.flatMap { content.encounter($0) },
                                    "\(map.id) places unknown encounter '\(object.script ?? "nil")'")
                default:
                    XCTAssertNotNil(content.objectKind(object.kind),
                                    "\(map.id) places object of unknown kind '\(object.kind)'")
                }
            }
        }
    }

    // MARK: - The run is finishable


    /// Every tile you could walk to on this map, given which puzzles are solved.
    ///
    /// Objects that are still solid block the flood fill, which is what makes
    /// this a real reachability check rather than a per-tile spot check.
    private func reachableTiles(on map: TMMap, content: GSContent,
                                solved: Set<String>, mapID: String) -> Set<TMPoint> {
        func blocked(_ point: TMPoint) -> Bool {
            if map.isBlocked(point) { return true }
            guard let object = map.object(at: point),
                  let kind = content.objectKind(object.kind) else { return false }
            if solved.contains("\(mapID)/\(object.id)") { return false }
            return kind.isSolid(in: object.state)
        }

        // Start from every warp and every spawn: a map is entered through one of
        // them, and which one depends on the route taken.
        var frontier = map.allWarps.map(\.at)
        if let spawn = map.spawn { frontier.append(spawn) }
        frontier = frontier.filter { !blocked($0) }

        var seen = Set(frontier)
        while let current = frontier.popLast() {
            for direction in GridDirection.allCases {
                let next = current.stepped(direction)
                guard map.contains(next), !seen.contains(next), !blocked(next) else { continue }
                seen.insert(next)
                frontier.append(next)
            }
        }
        return seen
    }

    /// Walking to a shrine's door is not the same as walking onto its altar.
    /// Walks the whole game the way a player would: from the start map, keep
    /// taking every route currently open and every fight currently reachable,
    /// gaining abilities as they are granted, until nothing new opens. If the
    /// finale is not reached, an ability is locked behind itself.
    func testTheGameCanActuallyBeFinished() throws {
        let content = try shipped()
        let all = try maps()

        var abilities: Set<GSAbility> = []
        var acquisitionOrder: [GSAbility] = []
        var flags: Set<String> = []
        var reachedMaps: Set<String> = [content.startMap]
        var solved: Set<String> = []          // "map/object"
        var progressed = true

        while progressed {
            progressed = false

            // Everything reachable right now, walking through cleared obstacles.
            for mapID in reachedMaps.sorted() {
                guard let map = all[mapID] else { continue }

                // Clear whatever the current abilities can clear.
                for object in map.allObjects {
                    let key = "\(mapID)/\(object.id)"
                    guard !solved.contains(key),
                          let kind = content.objectKind(object.kind) else { continue }
                    for ability in abilities {
                        guard let next = kind.result(of: ability, from: object.state) else { continue }
                        solved.insert(key)
                        if let flag = kind.states[next]?.flag { flags.insert(flag) }
                        progressed = true
                        break
                    }
                }

                // The summit door opens on three flags rather than an ability.
                if flags.isSuperset(of: ["lit_a", "lit_b", "lit_c"]) {
                    for object in map.allObjects where object.kind == "summit_door" {
                        let key = "\(mapID)/\(object.id)"
                        if solved.insert(key).inserted { progressed = true }
                    }
                }

                // Fight whatever is here and take what it gives. Reachability
                // matters here too — an encounter behind a wall grants nothing.
                let fightable = reachableTiles(on: map, content: content,
                                               solved: solved, mapID: mapID)
                for object in map.allObjects where object.kind == "fight" {
                    guard fightable.contains(where: { $0.stepped(.up) == object.at
                        || $0.stepped(.down) == object.at
                        || $0.stepped(.left) == object.at
                        || $0.stepped(.right) == object.at || $0 == object.at }) else { continue }
                    guard let id = object.script, let encounter = content.encounter(id) else { continue }
                    guard !(encounter.flag.map { flags.contains($0) } ?? false) else { continue }
                    if let flag = encounter.flag { flags.insert(flag) }
                    if let granted = encounter.grants, abilities.insert(granted).inserted {
                        acquisitionOrder.append(granted)
                    }
                    if let reward = encounter.reward { flags.insert(reward) }
                    progressed = true
                }
                for zone in map.allZones where zone.kind == .trigger {
                    guard let encounter = content.encounter(zone.key) else { continue }
                    guard !(encounter.flag.map { flags.contains($0) } ?? false) else { continue }
                    if let flag = encounter.flag { flags.insert(flag) }
                    if let granted = encounter.grants, abilities.insert(granted).inserted {
                        acquisitionOrder.append(granted)
                    }
                    if let reward = encounter.reward { flags.insert(reward) }
                    progressed = true
                }

                // Take every warp that is flag-open AND actually walkable to.
                //
                // Checking only for a blocker sitting on the warp tile is not
                // enough, and this is not hypothetical: the Tide Shrine's door
                // was gated by a platform standing beside it rather than on it,
                // so the shrine that grants Douse could be walked into with no
                // abilities at all. A spot check passed; a flood fill does not.
                let walkable = reachableTiles(on: map, content: content,
                                              solved: solved, mapID: mapID)
                for warp in map.allWarps {
                    if let required = warp.requires, !flags.contains(required) { continue }
                    guard walkable.contains(warp.at) else { continue }
                    if reachedMaps.insert(warp.to).inserted { progressed = true }
                }
            }
        }

        // The designed progression. A gate that does not gate shows up here as
        // an ability arriving early — which is exactly how the Tide Shrine bug
        // presented: its door sat beside the platform meant to block it rather
        // than behind it, so Douse was available from the first minute.
        //
        // Asserting only "the game is finishable" cannot catch that: removing a
        // gate makes a game MORE finishable, not less. The order is the property
        // that actually encodes the design.
        XCTAssertEqual(acquisitionOrder, [.lift, .scorch, .gale, .douse],
                       "abilities came in the wrong order — a gate is not gating")

        XCTAssertEqual(abilities.count, GSAbility.allCases.count,
                       "unobtainable abilities: \(Set(GSAbility.allCases).subtracting(abilities))")
        XCTAssertEqual(reachedMaps, Set(all.keys),
                       "unreachable maps: \(Set(all.keys).subtracting(reachedMaps))")
        XCTAssertTrue(flags.contains("beat_keeper"), "the finale is not reachable")

        // And the best ending, which needs all three braziers as well.
        let best = try XCTUnwrap(content.endings.first)
        XCTAssertTrue(flags.isSuperset(of: best.requires),
                      "the best ending needs \(Set(best.requires).subtracting(flags)), "
                      + "which a complete playthrough never obtains")
    }
}

// MARK: - Rendering

/// Sunstone's object sprites are named in three places — the state table in
/// JSON, the maps, and the packed atlas — and nothing but a test connects them.
final class SunstoneRenderTests: XCTestCase {

    private func bundle() -> Bundle { Bundle(for: type(of: self)) }

    func testEverySpriteNamedByAStateExistsInTheAtlas() throws {
        let content = try GSContentLoader.loadBundled(bundle())
        let atlas = try XCTUnwrap(TMSpriteAtlas(name: "sunstone_sprites", bundle: bundle()),
                                  "the packed Sunstone atlas is not in the bundle")

        for kind in content.objectKinds {
            for (name, state) in kind.states {
                guard let sprite = state.sprite else { continue }
                XCTAssertNotNil(atlas.frame(sprite),
                                "\(kind.id) in state '\(name)' draws '\(sprite)', "
                                + "which is not in the atlas")
            }
        }
    }

    func testEverySpritePlacedOnAMapExists() throws {
        let atlas = try XCTUnwrap(TMSpriteAtlas(name: "sunstone_sprites", bundle: bundle()))
        let maps = try TMMapLoader.loadAll(in: "Maps/Sunstone", bundle: bundle())

        for map in maps.values {
            for object in map.allObjects {
                guard let sprite = object.sprite else { continue }
                XCTAssertNotNil(atlas.frame(sprite),
                                "\(map.id) places '\(sprite)', which is not in the atlas")
            }
        }
    }

    func testEveryFighterAndEnemyHasItsPicture() throws {
        let content = try GSContentLoader.loadBundled(bundle())
        let atlas = try XCTUnwrap(TMSpriteAtlas(name: "sunstone_sprites", bundle: bundle()))

        for fighter in content.fighters {
            let art = try XCTUnwrap(fighter.art, "\(fighter.id) has no art name")
            XCTAssertNotNil(atlas.frame(art), "\(fighter.id) draws missing '\(art)'")
        }
        for enemy in content.enemies {
            let art = try XCTUnwrap(enemy.art, "\(enemy.id) has no art name")
            XCTAssertNotNil(TMImageLoader.cgImage(named: art, subdirectory: "Art/battlers",
                                                  bundle: bundle()),
                            "\(enemy.id) draws missing battler '\(art)'")
        }
    }

    /// The overworld player is drawn from the atlas by name, and a missing frame
    /// degrades silently to a placeholder blob rather than failing — which is
    /// exactly what happened the first time this atlas was packed.
    func testThePlayerHasAnOverworldSpriteInEveryDirection() throws {
        let atlas = try XCTUnwrap(TMSpriteAtlas(name: "sunstone_sprites", bundle: bundle()))
        for facing in GridDirection.allCases {
            XCTAssertNotNil(atlas.walkFrame("player", facing: facing, step: 0),
                            "the player has no sprite facing \(facing); the map would show a blob")
        }
    }

    @MainActor
    func testTheWorldRendersActualPixels() throws {
        let maps = try TMMapLoader.loadAll(in: "Maps/Sunstone", bundle: bundle())
        let world = TMWorld(maps: maps, startMap: "village")

        let view = TilemapCanvasView(world: world,
                                     tileset: TMTileset(name: "thalassa_overworld", bundle: bundle()),
                                     sprites: TMSpriteAtlas(name: "sunstone_sprites", bundle: bundle()),
                                     tileSide: 32)
            .frame(width: 384, height: 384)

        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("sunstone_world.png")

        #if canImport(UIKit)
        let image = try XCTUnwrap(renderer.uiImage, "the map produced no image")
        try XCTUnwrap(image.pngData()).write(to: url)
        #else
        let image = try XCTUnwrap(renderer.nsImage)
        let rep = try XCTUnwrap(NSBitmapImageRep(data: image.tiffRepresentation ?? Data()))
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: url)
        #endif

        print("SUNSTONE RENDERED: \(url.path)")
        XCTAssertEqual(image.size.width, 384, accuracy: 1)
    }
}

/// One render at the village plaza — the densest composed spot — because the
/// spawn shots the review test takes are deliberately quiet entrances and
/// judging density from them alone rejected a good plan once already.
final class SunstonePlazaRenderTests: XCTestCase {
    @MainActor
    func testRendersThePlazaForReview() throws {
        let bundle = Bundle(for: type(of: self))
        let maps = try TMMapLoader.loadAll(in: "Maps/Sunstone", bundle: bundle)
        let world = TMWorld(maps: maps, startMap: "village")
        let sign = maps["village"]!.allObjects.first { $0.id == "v_sign" }!
        world.teleport(to: TMPoint(x: sign.x + 1, y: sign.y + 1))

        let renderer = ImageRenderer(
            content: ISOWorldView(scene: ISOScene(map: world.map), world: world)
                .frame(width: 480, height: 480))
        renderer.scale = 2
        #if canImport(UIKit)
        let image = try XCTUnwrap(renderer.uiImage)
        let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("plaza.png")
        try XCTUnwrap(image.pngData()).write(to: url)
        print("PLAZA: \(url.path)")
        #endif
    }
}

// MARK: - Golden Sun rendering

/// The tileset is index-addressed and its order is a contract with the map
/// compiler. If those two disagree the world still renders — just wrongly —
/// so this draws real maps and writes them out to be looked at.
final class SunstoneTileRenderTests: XCTestCase {

    private func bundle() -> Bundle { Bundle(for: type(of: self)) }

    func testTheTilesetLoadsEveryIndexTheLegendUses() throws {
        let tileset = try XCTUnwrap(TMTileset(name: "sunstone_tiles", bundle: bundle()),
                                    "no tileset in the bundle")
        // LEGEND runs 1...17 for terrain, DECOR_LEGEND 18...32 for props.
        for index in 1...32 {
            XCTAssertNotNil(tileset.tile(index),
                            "tile \(index) is missing — the sheet is short of the legend")
        }
    }

    @MainActor
    func testTheVillageRendersInTiles() throws {
        let maps = try TMMapLoader.loadAll(in: "Maps/Sunstone", bundle: bundle())
        let map = try XCTUnwrap(maps["village"])
        let world = TMWorld(maps: [map.id: map], startMap: map.id)
        let tileset = TMTileset(name: "sunstone_tiles", bundle: bundle())
        let sprites = TMSpriteAtlas(name: "sunstone_sprites", bundle: bundle())

        let view = TilemapCanvasView(world: world, tileset: tileset, sprites: sprites,
                                     actorName: "hero", tileSide: 48)
            .frame(width: 528, height: 800)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2

        let url = GSRenderOut.url("sunstone_village.png")
        #if canImport(UIKit)
        let image = try XCTUnwrap(renderer.uiImage, "the village produced no image")
        try XCTUnwrap(image.pngData()).write(to: url)
        #else
        let image = try XCTUnwrap(renderer.nsImage)
        let rep = try XCTUnwrap(NSBitmapImageRep(data: image.tiffRepresentation ?? Data()))
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: url)
        #endif
        print("VILLAGE RENDERED: \(url.path)")
        XCTAssertGreaterThan(image.size.width, 0)
    }
}

enum GSRenderOut {
    static func url(_ name: String) -> URL {
        let here = URL(fileURLWithPath: #filePath)
        let root = here.deletingLastPathComponent().deletingLastPathComponent()
        let directory = root.appendingPathComponent("build/renders", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent(name)
    }
}

/// The forge's whole claim is that a tile is a pure function of its inputs.
/// If that stops being true the art drifts silently between builds.
final class SunstoneForgeTests: XCTestCase {

    private func bundle() -> Bundle { Bundle(for: type(of: self)) }

    func testEveryInterlockingMaterialHasAllTwoHundredAndFiftySixArrangements() throws {
        let tileset = try XCTUnwrap(TMTileset(name: "sunstone_tiles", bundle: bundle()))
        var found = 0
        for index in 1...17 {
            guard let edge = tileset.edgeSet(for: index) else { continue }
            found += 1
            XCTAssertEqual(edge.tiles.count, 256,
                           "tile \(index) cannot answer for every neighbourhood")
            XCTAssertNotNil(edge.tiles[255], "tile \(index) has no fully-surrounded form")
            XCTAssertNotNil(edge.tiles[0], "tile \(index) has no wholly-isolated form")
            XCTAssertNotNil(tileset.tile(edge.beneath),
                            "tile \(index) is drawn over a tile that is not there")
        }
        XCTAssertGreaterThanOrEqual(found, 4, "the terrain has stopped interlocking")
    }

    func testScatterIsStableAndActuallyScatters() throws {
        let tileset = try XCTUnwrap(TMTileset(name: "sunstone_tiles", bundle: bundle()))
        // Same place, same tile, every time — the scatter is a hash of the
        // position, never a roll.
        for _ in 0..<3 {
            XCTAssertEqual(tileset.variant(of: 1, x: 7, y: 11),
                           tileset.variant(of: 1, x: 7, y: 11))
        }
        // And across a field it must actually vary, or the grid shows.
        var seen: Set<Int> = []
        for y in 0..<16 {
            for x in 0..<16 { seen.insert(tileset.variant(of: 1, x: x, y: y)) }
        }
        XCTAssertGreaterThan(seen.count, 1, "the ground is stamped, not scattered")
    }
}
