//
//  ThalassaTests.swift
//  SwiftUI2048Tests
//
//  This game has randomness, so the tests inject a seeded source and assert
//  exact numbers. Anything that reaches for `Int.random` directly would be
//  untestable here, which is the point of the injection.
//

import XCTest
import SwiftUI

final class ThalassaTests: XCTestCase {

    // MARK: - Fixtures

    private func chart() -> PKTypeChart {
        PKTypeChart(multipliers: [
            "sea":   ["ember": 200, "wind": 50],
            "ember": ["grove": 200, "sea": 50],
            "grove": ["stone": 200, "ember": 50],
            "salt":  ["sea": 200, "stone": 50],
        ])
    }

    private func species(_ id: String, types: [PKType],
                         hp: Int = 40, attack: Int = 40,
                         defence: Int = 40, speed: Int = 40,
                         catchRate: Int = 150,
                         moves: [PKLearnable] = [PKLearnable(move: "hit", level: 1)],
                         evolvesTo: String? = nil, evolvesAt: Int? = nil) -> PKSpecies {
        PKSpecies(id: id, name: id.capitalized, types: types, blurb: "",
                  baseHP: hp, baseAttack: attack, baseDefence: defence, baseSpeed: speed,
                  catchRate: catchRate, moves: moves,
                  evolvesTo: evolvesTo, evolvesAt: evolvesAt, art: nil)
    }

    private func content(species list: [PKSpecies],
                         moves: [PKMove]? = nil) -> PKContent {
        PKContent(
            version: 1, startMap: "m", typeChart: chart(),
            species: list,
            moves: moves ?? [
                PKMove(id: "hit", name: "Hit", type: .stone, power: 40,
                       accuracy: 100, uses: 20, blurb: "", effect: nil),
                PKMove(id: "wash", name: "Wash", type: .sea, power: 40,
                       accuracy: 100, uses: 20, blurb: "", effect: nil),
                PKMove(id: "weak", name: "Weak", type: .stone, power: 10,
                       accuracy: 100, uses: 20, blurb: "", effect: nil),
            ],
            items: [PKItem(id: "snare", name: "Snare", kind: .snare, blurb: "",
                           price: 10, power: 100, icon: "circle")],
            encounters: [], trainers: [], starters: [])
    }

    // MARK: - Type chart

    func testTheChartIsSymmetricalWhereItShouldBe() {
        let c = chart()
        XCTAssertEqual(c.percent(attacker: .sea, defender: .ember), 200)
        XCTAssertEqual(c.percent(attacker: .ember, defender: .sea), 50)
        XCTAssertEqual(c.percent(attacker: .sea, defender: .grove), 100, "unlisted means neutral")
    }

    func testDualTypesMultiplyTogether() {
        let c = chart()
        // Sea is strong into ember and weak into wind: the two cancel.
        XCTAssertEqual(c.percent(attacker: .sea, defenders: [.ember, .wind]), 100)
        // Strong into ember, neutral into stone.
        XCTAssertEqual(c.percent(attacker: .sea, defenders: [.ember, .stone]), 200)
        // Salt into a sea/stone creature: 200 * 50 = 100.
        XCTAssertEqual(c.percent(attacker: .salt, defenders: [.sea, .stone]), 100)
    }

    func testEffectivenessCarriesAWordNotJustANumber() {
        XCTAssertEqual(PKTypeChart.label(for: 200), "Super effective")
        XCTAssertEqual(PKTypeChart.label(for: 50), "Not very effective")
        XCTAssertNil(PKTypeChart.label(for: 100), "neutral needs no note")
    }

    // MARK: - Damage

    func testDamageIsExactlyReproducible() {
        let a = PKRules.damage(level: 20, power: 60, attack: 50, defence: 40,
                               typePercent: 100, sameTypeBonus: false, variance: 100)
        let b = PKRules.damage(level: 20, power: 60, attack: 50, defence: 40,
                               typePercent: 100, sameTypeBonus: false, variance: 100)
        XCTAssertEqual(a, b)
        XCTAssertGreaterThan(a, 0)
    }

    func testTypeAdvantageAndMatchingTypeBothRaiseDamage() {
        let plain = PKRules.damage(level: 20, power: 60, attack: 50, defence: 40,
                                   typePercent: 100, sameTypeBonus: false, variance: 100)
        let strong = PKRules.damage(level: 20, power: 60, attack: 50, defence: 40,
                                    typePercent: 200, sameTypeBonus: false, variance: 100)
        let matched = PKRules.damage(level: 20, power: 60, attack: 50, defence: 40,
                                     typePercent: 100, sameTypeBonus: true, variance: 100)

        XCTAssertEqual(strong, plain * 2, accuracy: 1)
        XCTAssertGreaterThan(matched, plain)
        XCTAssertLessThan(matched, strong)
    }

    func testAHitThatLandsAlwaysDoesSomething() {
        let tiny = PKRules.damage(level: 1, power: 5, attack: 1, defence: 999,
                                  typePercent: 50, sameTypeBonus: false, variance: 85)
        XCTAssertGreaterThanOrEqual(tiny, 1, "a landed hit is never free")
    }

    func testAZeroPowerMoveDoesNoDamage() {
        XCTAssertEqual(PKRules.damage(level: 20, power: 0, attack: 50, defence: 40,
                                      typePercent: 200, sameTypeBonus: true, variance: 100), 0)
    }

    func testImmunityBeatsTheMinimumOfOne() {
        XCTAssertEqual(PKRules.damage(level: 20, power: 60, attack: 50, defence: 40,
                                      typePercent: 0, sameTypeBonus: false, variance: 100), 0,
                       "no effect must mean no effect, not one")
    }

    func testHigherLevelHitsHarder() {
        let low = PKRules.damage(level: 5, power: 50, attack: 30, defence: 30,
                                 typePercent: 100, sameTypeBonus: false, variance: 100)
        let high = PKRules.damage(level: 40, power: 50, attack: 30, defence: 30,
                                  typePercent: 100, sameTypeBonus: false, variance: 100)
        XCTAssertGreaterThan(high, low)
    }

    // MARK: - Capture

    func testWeakeningATargetMattersMoreThanTheSnare() {
        let healthy = PKRules.capturePercent(catchRate: 150, health: 100, maxHealth: 100,
                                             snarePower: 100, level: 10)
        let hurt = PKRules.capturePercent(catchRate: 150, health: 10, maxHealth: 100,
                                          snarePower: 100, level: 10)
        let betterSnare = PKRules.capturePercent(catchRate: 150, health: 100, maxHealth: 100,
                                                 snarePower: 175, level: 10)
        XCTAssertGreaterThan(hurt, healthy)
        XCTAssertGreaterThan(hurt, betterSnare, "fighting first should beat buying a better snare")
    }

    func testCaptureOddsStayWithinTheirBounds() {
        let hopeless = PKRules.capturePercent(catchRate: 3, health: 100, maxHealth: 100,
                                              snarePower: 100, level: 60)
        let certain = PKRules.capturePercent(catchRate: 255, health: 1, maxHealth: 100,
                                             snarePower: 255, level: 2)
        XCTAssertGreaterThanOrEqual(hopeless, 5, "nothing is impossible")
        XCTAssertLessThanOrEqual(certain, 95, "nothing is guaranteed")
    }

    func testAZeroHealthTargetDoesNotDivideByZero() {
        XCTAssertEqual(PKRules.capturePercent(catchRate: 100, health: 0, maxHealth: 0,
                                              snarePower: 100, level: 5), 0)
    }

    // MARK: - Creature stats

    func testStatsGrowWithLevelAndHealthIsAlwaysPositive() {
        let s = species("a", types: [.sea])
        let young = PKCreature(species: "a", level: 1)
        let older = PKCreature(species: "a", level: 30)
        XCTAssertGreaterThan(older.maxHealth(s), young.maxHealth(s))
        XCTAssertGreaterThan(young.maxHealth(s), 0)
        XCTAssertGreaterThan(older.attack(s), young.attack(s))
    }

    func testAFreshCreatureIsAtFullHealthWithFullUses() {
        let c = content(species: [species("a", types: [.sea])])
        let creature = PKCreature.fresh(c.species("a")!, level: 10, content: c)
        XCTAssertEqual(creature.health, creature.maxHealth(c.species("a")!))
        XCTAssertEqual(creature.moveUses["hit"], 20)
        XCTAssertFalse(creature.isFainted)
    }

    func testACreatureOnlyKnowsItsFourMostRecentMoves() {
        let s = species("a", types: [.sea], moves: [
            PKLearnable(move: "m1", level: 1), PKLearnable(move: "m2", level: 5),
            PKLearnable(move: "m3", level: 10), PKLearnable(move: "m4", level: 15),
            PKLearnable(move: "m5", level: 20),
        ])
        XCTAssertEqual(s.movesKnown(atLevel: 3), ["m1"])
        XCTAssertEqual(s.movesKnown(atLevel: 25).count, 4)
        XCTAssertEqual(s.movesKnown(atLevel: 25), ["m2", "m3", "m4", "m5"])
    }

    // MARK: - Battle

    private func duel(playerLevel: Int = 10, enemyLevel: Int = 10,
                      playerTypes: [PKType] = [.sea], enemyTypes: [PKType] = [.ember],
                      enemyHP: Int = 40, seed: UInt64 = 1)
    -> (PKBattle, PKContent) {
        let c = content(species: [
            species("mine", types: playerTypes,
                    moves: [PKLearnable(move: "wash", level: 1), PKLearnable(move: "weak", level: 1)]),
            species("theirs", types: enemyTypes, hp: enemyHP,
                    moves: [PKLearnable(move: "hit", level: 1)]),
        ])
        let mine = PKCreature.fresh(c.species("mine")!, level: playerLevel, content: c)
        let theirs = PKCreature.fresh(c.species("theirs")!, level: enemyLevel, content: c)
        let battle = PKBattle(party: [mine], enemies: [theirs], opponent: .wild,
                              content: c, random: TMSeededRandom(seed: seed))!
        return (battle, c)
    }

    func testTheSameSeedPlaysOutIdentically() {
        func run() -> (Int, Int, [String]) {
            let (battle, _) = duel(seed: 77)
            battle.useMove(battle.availableMoves.first { $0.id == "wash" }!)
            return (battle.player.health, battle.enemy.health, battle.log)
        }
        let first = run()
        let second = run()
        XCTAssertEqual(first.0, second.0)
        XCTAssertEqual(first.1, second.1)
        XCTAssertEqual(first.2, second.2)
    }

    func testUsingAMoveSpendsExactlyOneUse() {
        let (battle, _) = duel()
        let move = battle.availableMoves.first { $0.id == "wash" }!
        let before = battle.uses(of: move)
        battle.useMove(move)
        XCTAssertEqual(battle.uses(of: move), before - 1)
    }

    func testAMoveWithNoUsesLeftDoesNothing() {
        let (battle, _) = duel()
        let move = battle.availableMoves.first { $0.id == "weak" }!
        for _ in 0..<25 where battle.outcome == .ongoing {
            battle.useMove(move)
        }
        let health = battle.enemy.health
        battle.useMove(move)
        XCTAssertEqual(battle.enemy.health, health, "an exhausted move must be inert")
    }

    func testKillingTheLastEnemyWins() {
        let (battle, _) = duel(playerLevel: 40, enemyLevel: 2, enemyHP: 8)
        battle.useMove(battle.availableMoves.first { $0.id == "wash" }!)
        XCTAssertEqual(battle.outcome, .won)
        XCTAssertGreaterThan(battle.experienceEarned, 0)
    }

    func testLosingEveryCreatureIsADefeat() {
        let (battle, _) = duel(playerLevel: 2, enemyLevel: 50)
        var guard_ = 0
        while battle.outcome == .ongoing && guard_ < 50 {
            battle.useMove(battle.availableMoves.first { $0.id == "weak" }!)
            guard_ += 1
        }
        XCTAssertEqual(battle.outcome, .lost)
    }

    func testFleeingIsPossibleFromAWildFightAndNotFromATrainer() {
        let (wild, _) = duel()
        XCTAssertTrue(wild.canFlee)
        XCTAssertTrue(wild.flee())
        XCTAssertEqual(wild.outcome, .fled)

        let c = content(species: [species("mine", types: [.sea]), species("theirs", types: [.ember])])
        let trainer = PKBattle(party: [PKCreature.fresh(c.species("mine")!, level: 5, content: c)],
                               enemies: [PKCreature.fresh(c.species("theirs")!, level: 5, content: c)],
                               opponent: .trainer("t"), content: c, random: TMSeededRandom(seed: 1))!
        XCTAssertFalse(trainer.canFlee)
        XCTAssertFalse(trainer.flee())
        XCTAssertEqual(trainer.outcome, .ongoing)
    }

    func testCapturingEndsTheFightAndYieldsTheCreature() {
        let c = content(species: [
            species("mine", types: [.sea], moves: [PKLearnable(move: "wash", level: 1)]),
            species("theirs", types: [.ember], catchRate: 255),
        ])
        var weakened = PKCreature.fresh(c.species("theirs")!, level: 2, content: c)
        weakened.health = 1

        let battle = PKBattle(party: [PKCreature.fresh(c.species("mine")!, level: 20, content: c)],
                              enemies: [weakened], opponent: .wild,
                              content: c, random: TMSeededRandom(seed: 4))!

        var caught = false
        for _ in 0..<40 where battle.outcome == .ongoing {
            if battle.attemptCapture(with: c.item("snare")!) { caught = true; break }
        }
        XCTAssertTrue(caught, "a nearly-dead easy target should be catchable within forty tries")
        if case .caught(let creature) = battle.outcome {
            XCTAssertEqual(creature.species, "theirs")
        } else {
            XCTFail("outcome should be .caught, was \(battle.outcome)")
        }
    }

    func testYouCannotCaptureATrainersCreature() {
        let c = content(species: [species("mine", types: [.sea]), species("theirs", types: [.ember])])
        let battle = PKBattle(party: [PKCreature.fresh(c.species("mine")!, level: 5, content: c)],
                              enemies: [PKCreature.fresh(c.species("theirs")!, level: 5, content: c)],
                              opponent: .trainer("t"), content: c, random: TMSeededRandom(seed: 1))!
        XCTAssertFalse(battle.attemptCapture(with: c.item("snare")!))
        XCTAssertEqual(battle.outcome, .ongoing)
    }

    func testTheFasterCreatureStrikesFirst() {
        let c = content(species: [
            species("quick", types: [.stone], speed: 90,
                    moves: [PKLearnable(move: "hit", level: 1)]),
            species("slow", types: [.stone], hp: 12, speed: 10,
                    moves: [PKLearnable(move: "hit", level: 1)]),
        ])
        // The quick one out-damages the slow one's whole health in a turn, so if
        // it truly goes first the slow one never gets to swing.
        let battle = PKBattle(party: [PKCreature.fresh(c.species("quick")!, level: 40, content: c)],
                              enemies: [PKCreature.fresh(c.species("slow")!, level: 2, content: c)],
                              opponent: .wild, content: c, random: TMSeededRandom(seed: 9))!
        let before = battle.player.health
        battle.useMove(battle.availableMoves.first!)
        XCTAssertEqual(battle.outcome, .won)
        XCTAssertEqual(battle.player.health, before, "the slow creature should never have acted")
    }

    func testAnEmptyPartyCannotStartABattle() {
        let c = content(species: [species("theirs", types: [.ember])])
        XCTAssertNil(PKBattle(party: [], enemies: [PKCreature.fresh(c.species("theirs")!, level: 5, content: c)],
                              opponent: .wild, content: c, random: TMSeededRandom(seed: 1)))
    }

    func testAPartyOfOnlyFaintedCreaturesCannotStartABattle() {
        let c = content(species: [species("mine", types: [.sea]), species("theirs", types: [.ember])])
        var downed = PKCreature.fresh(c.species("mine")!, level: 5, content: c)
        downed.health = 0
        XCTAssertNil(PKBattle(party: [downed],
                              enemies: [PKCreature.fresh(c.species("theirs")!, level: 5, content: c)],
                              opponent: .wild, content: c, random: TMSeededRandom(seed: 1)))
    }

    func testTheOpponentPicksItsBestMoveDeterministically() {
        let c = content(species: [
            species("mine", types: [.grove]),
            species("theirs", types: [.stone],
                    moves: [PKLearnable(move: "weak", level: 1), PKLearnable(move: "hit", level: 1)]),
        ])
        let attacker = PKCreature.fresh(c.species("theirs")!, level: 20, content: c)
        let defender = PKCreature.fresh(c.species("mine")!, level: 20, content: c)

        let chosen = PKRules.bestMove(for: attacker, species: c.species("theirs")!,
                                      against: defender, defenderSpecies: c.species("mine")!,
                                      content: c)
        XCTAssertEqual(chosen?.id, "hit", "power 40 beats power 10")
    }

    func testAnOpponentWithNoUsesLeftHesitatesRatherThanCrashing() {
        let c = content(species: [species("mine", types: [.sea]), species("theirs", types: [.ember])])
        var spent = PKCreature.fresh(c.species("theirs")!, level: 10, content: c)
        spent.moveUses = ["hit": 0]
        XCTAssertNil(PKRules.bestMove(for: spent, species: c.species("theirs")!,
                                      against: PKCreature.fresh(c.species("mine")!, level: 10, content: c),
                                      defenderSpecies: c.species("mine")!, content: c))
    }

    // MARK: - Save state

    func testAddingBeyondThePartyLimitOverflowsToTheBox() {
        let c = content(species: [species("a", types: [.sea])])
        var state = PKSaveState(startMap: "m", at: TMPoint(x: 0, y: 0), seed: 1)
        for _ in 0..<(PKSaveState.partyLimit + 2) {
            state.add(PKCreature.fresh(c.species("a")!, level: 5, content: c))
        }
        XCTAssertEqual(state.party.count, PKSaveState.partyLimit)
        XCTAssertEqual(state.box.count, 2, "nothing is ever lost, it just goes to the box")
        XCTAssertTrue(state.caught.contains("a"))
    }

    func testInventoryCannotGoNegative() {
        var state = PKSaveState(startMap: "m", at: TMPoint(x: 0, y: 0), seed: 1)
        state.give("snare", 2)
        XCTAssertTrue(state.take("snare", 2))
        XCTAssertFalse(state.take("snare"), "there were none left")
        XCTAssertEqual(state.itemCount("snare"), 0)
    }

    func testWipeoutIsOnlyTrueWithAPartyThatIsAllDown() {
        let c = content(species: [species("a", types: [.sea])])
        var state = PKSaveState(startMap: "m", at: TMPoint(x: 0, y: 0), seed: 1)
        XCTAssertFalse(state.isWipedOut, "an empty party is not a wipe")

        state.add(PKCreature.fresh(c.species("a")!, level: 5, content: c))
        XCTAssertFalse(state.isWipedOut)
        state.party[0].health = 0
        XCTAssertTrue(state.isWipedOut)
        XCTAssertNil(state.leadIndex)
    }

    func testASaveRoundTripsLosslessly() throws {
        let c = content(species: [species("a", types: [.sea])])
        var state = PKSaveState(startMap: "m", at: TMPoint(x: 3, y: 4), seed: 12345)
        state.add(PKCreature.fresh(c.species("a")!, level: 7, content: c))
        state.give("snare", 3)
        state.flags.insert("beat_kid")
        state.coin = 250
        state.facingDirection = .left

        let data = try JSONEncoder().encode(state)
        let restored = try JSONDecoder().decode(PKSaveState.self, from: data)

        XCTAssertEqual(restored, state)
        XCTAssertEqual(restored.facingDirection, .left)
        XCTAssertEqual(restored.position, TMPoint(x: 3, y: 4))
        XCTAssertEqual(restored.seed, 12345, "the run must resume the same stream of luck")
    }

    func testAnOlderSaveIsDiscardedRatherThanGuessedAt() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("PKStoreTest-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = PKSaveStore(directory: directory)
        var state = PKSaveState(startMap: "m", at: TMPoint(x: 1, y: 1), seed: 5)
        state.version = PKSaveState.currentVersion + 1
        XCTAssertTrue(store.save(state))
        XCTAssertNil(store.load(), "a save from a newer shape must not be loaded")
    }

    // MARK: - Shipped content

    private func shipped() throws -> PKContent {
        try PKContentLoader.loadBundled(Bundle(for: type(of: self)))
    }

    func testShippedContentDecodes() throws {
        let c = try shipped()
        XCTAssertEqual(c.species.count, 24)
        XCTAssertFalse(c.moves.isEmpty)
        XCTAssertFalse(c.trainers.isEmpty)
    }

    func testEveryMoveASpeciesLearnsExists() throws {
        let c = try shipped()
        for species in c.species {
            for learnable in species.moves {
                XCTAssertNotNil(c.move(learnable.move),
                                "\(species.id) learns missing move '\(learnable.move)'")
            }
        }
    }

    func testEveryEvolutionTargetExistsAndMovesForward() throws {
        let c = try shipped()
        for species in c.species {
            guard let target = species.evolvesTo else { continue }
            XCTAssertNotNil(c.species(target), "\(species.id) evolves into missing '\(target)'")
            XCTAssertNotNil(species.evolvesAt, "\(species.id) has a target but no level")
            XCTAssertNotEqual(target, species.id, "\(species.id) evolves into itself")
        }
    }

    func testNoEvolutionLoops() throws {
        let c = try shipped()
        for species in c.species {
            var seen: Set<String> = [species.id]
            var current = species
            while let next = current.evolvesTo, let target = c.species(next) {
                XCTAssertFalse(seen.contains(next), "evolution loop at \(next)")
                seen.insert(next)
                current = target
            }
        }
    }

    func testEveryEncounterAndTrainerReferencesRealSpecies() throws {
        let c = try shipped()
        for table in c.encounters {
            XCTAssertFalse(table.entries.isEmpty, "table \(table.id) is empty")
            XCTAssertLessThanOrEqual(table.minLevel, table.maxLevel, "table \(table.id) level range is inverted")
            for entry in table.entries {
                XCTAssertNotNil(c.species(entry.species),
                                "table \(table.id) spawns missing '\(entry.species)'")
                XCTAssertGreaterThan(entry.weight, 0, "table \(table.id) has a zero-weight entry")
            }
        }
        for trainer in c.trainers {
            XCTAssertFalse(trainer.team.isEmpty, "trainer \(trainer.id) has no team")
            for member in trainer.team {
                XCTAssertNotNil(c.species(member.species),
                                "trainer \(trainer.id) fields missing '\(member.species)'")
            }
        }
    }

    func testEveryStarterExistsAndEveryTypeIsRepresented() throws {
        let c = try shipped()
        for starter in c.starters {
            XCTAssertNotNil(c.species(starter), "missing starter '\(starter)'")
        }
        let covered = Set(c.species.flatMap(\.types))
        XCTAssertEqual(covered.count, PKType.allCases.count,
                       "every type needs at least one creature: missing \(Set(PKType.allCases).subtracting(covered))")
    }

    /// A type that beats nothing, or loses to nothing, is a type nobody thinks
    /// about — the chart is the whole tactical layer.
    func testEveryTypeHasBothAnAdvantageAndAWeakness() throws {
        let c = try shipped()
        for type in PKType.allCases {
            let beats = PKType.allCases.filter { c.typeChart.percent(attacker: type, defender: $0) > 100 }
            let losesTo = PKType.allCases.filter { c.typeChart.percent(attacker: $0, defender: type) > 100 }
            XCTAssertFalse(beats.isEmpty, "\(type.rawValue) is strong against nothing")
            XCTAssertFalse(losesTo.isEmpty, "\(type.rawValue) is weak to nothing")
        }
    }

    func testEveryTrainerHasAUniqueFlag() throws {
        let c = try shipped()
        let flags = c.trainers.map(\.flag)
        XCTAssertEqual(Set(flags).count, flags.count,
                       "two trainers sharing a flag would defeat each other")
    }

    // MARK: - Shipped maps

    private func shippedMaps() throws -> [String: TMMap] {
        try TMMapLoader.loadAll(in: "Maps/Thalassa", bundle: Bundle(for: type(of: self)))
    }

    func testShippedMapsAreStructurallySound() throws {
        let maps = try shippedMaps()
        XCTAssertFalse(maps.isEmpty, "no Thalassa maps in the test bundle")

        let known = Set(maps.keys)
        var problems: [String] = []
        for map in maps.values {
            problems.append(contentsOf: map.integrityProblems(knownMaps: known))
        }
        XCTAssertEqual(problems, [], "map problems: \(problems)")
    }

    func testEveryMapIsReachableFromTheStart() throws {
        let content = try shipped()
        let maps = try shippedMaps()

        var reached: Set<String> = [content.startMap]
        var frontier = [content.startMap]
        while let current = frontier.popLast() {
            for warp in maps[current]?.allWarps ?? [] where !reached.contains(warp.to) {
                reached.insert(warp.to)
                frontier.append(warp.to)
            }
        }
        XCTAssertEqual(reached, Set(maps.keys),
                       "unreachable maps: \(Set(maps.keys).subtracting(reached))")
    }

    func testEveryEncounterZoneNamesARealTable() throws {
        let content = try shipped()
        for map in try shippedMaps().values {
            for zone in map.allZones where zone.kind == .encounter {
                XCTAssertNotNil(content.encounterTable(zone.key),
                                "\(map.id) has an encounter zone for missing table '\(zone.key)'")
            }
        }
    }

    func testEveryTrainerObjectNamesARealTrainer() throws {
        let content = try shipped()
        for map in try shippedMaps().values {
            for object in map.allObjects where object.kind == "trainer" {
                XCTAssertNotNil(object.script.flatMap { content.trainer($0) },
                                "\(map.id) places unknown trainer '\(object.script ?? "nil")'")
            }
        }
    }

    func testEveryItemObjectNamesARealItem() throws {
        let content = try shipped()
        for map in try shippedMaps().values {
            for object in map.allObjects where object.kind == "item" {
                XCTAssertNotNil(object.script.flatMap { content.item($0) },
                                "\(map.id) places unknown item '\(object.script ?? "nil")'")
            }
        }
    }
}

// MARK: - Rendering

/// The canvas renderer is where a correct model can still show nothing at all:
/// a wrong tile index, a missing atlas, a camera off the map. These render the
/// real view and write it out so it can be looked at.
final class ThalassaRenderTests: XCTestCase {

    private func bundle() -> Bundle { Bundle(for: type(of: self)) }

    func testTilesetLoadsAndIsIndexAddressable() throws {
        let tileset = try XCTUnwrap(TMTileset(name: "thalassa_overworld", bundle: bundle()),
                                    "the packed tileset is not in the bundle")
        XCTAssertNil(tileset.tile(0), "index 0 is reserved for empty")
        XCTAssertNotNil(tileset.tile(1), "index 1 must be the first packed tile")
        XCTAssertNotNil(tileset.tile(15), "every tile the map legend uses must exist")
        XCTAssertNil(tileset.tile(999))
    }

    func testSpriteAtlasResolvesTheFramesTheMapsAskFor() throws {
        let atlas = try XCTUnwrap(TMSpriteAtlas(name: "thalassa_sprites", bundle: bundle()))
        let maps = try TMMapLoader.loadAll(in: "Maps/Thalassa", bundle: bundle())

        for map in maps.values {
            for object in map.allObjects {
                guard let sprite = object.sprite else { continue }
                XCTAssertNotNil(atlas.frame(sprite),
                                "\(map.id) places sprite '\(sprite)', which is not in the atlas")
            }
        }
        XCTAssertNotNil(atlas.walkFrame("player", facing: .down, step: 0),
                        "the player has no sprite, so the map would show a placeholder")
    }

    func testEveryTileIndexUsedByAMapExistsInTheTileset() throws {
        let tileset = try XCTUnwrap(TMTileset(name: "thalassa_overworld", bundle: bundle()))
        let maps = try TMMapLoader.loadAll(in: "Maps/Thalassa", bundle: bundle())

        for map in maps.values {
            let used = Set(map.ground + (map.decor ?? []) + (map.overlay ?? [])).subtracting([0])
            for index in used {
                XCTAssertNotNil(tileset.tile(index),
                                "\(map.id) uses tile \(index), which the tileset does not have")
            }
        }
    }

    @MainActor
    func testTheWorldRendersActualPixels() throws {
        let maps = try TMMapLoader.loadAll(in: "Maps/Thalassa", bundle: bundle())
        let world = TMWorld(maps: maps, startMap: "harbour_town")

        let view = TilemapCanvasView(world: world,
                                     tileset: TMTileset(name: "thalassa_overworld", bundle: bundle()),
                                     sprites: TMSpriteAtlas(name: "thalassa_sprites", bundle: bundle()),
                                     tileSide: 32)
            .frame(width: 384, height: 384)

        let renderer = ImageRenderer(content: view)
        renderer.scale = 2

        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("thalassa_world.png")

        #if canImport(UIKit)
        let image = try XCTUnwrap(renderer.uiImage, "the map produced no image at all")
        try XCTUnwrap(image.pngData()).write(to: url)
        #else
        let image = try XCTUnwrap(renderer.nsImage)
        let rep = try XCTUnwrap(NSBitmapImageRep(data: image.tiffRepresentation ?? Data()))
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: url)
        #endif

        print("WORLD RENDERED: \(url.path)")
        XCTAssertEqual(image.size.width, 384, accuracy: 1)
    }
}
