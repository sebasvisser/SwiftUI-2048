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
            version: 1, typeChart: chart(),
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
        var state = PKSaveState(startIsland: "harbour", seed: 1)
        for _ in 0..<(PKSaveState.partyLimit + 2) {
            state.add(PKCreature.fresh(c.species("a")!, level: 5, content: c))
        }
        XCTAssertEqual(state.party.count, PKSaveState.partyLimit)
        XCTAssertEqual(state.box.count, 2, "nothing is ever lost, it just goes to the box")
        XCTAssertTrue(state.caught.contains("a"))
    }

    func testInventoryCannotGoNegative() {
        var state = PKSaveState(startIsland: "harbour", seed: 1)
        state.give("snare", 2)
        XCTAssertTrue(state.take("snare", 2))
        XCTAssertFalse(state.take("snare"), "there were none left")
        XCTAssertEqual(state.itemCount("snare"), 0)
    }

    func testWipeoutIsOnlyTrueWithAPartyThatIsAllDown() {
        let c = content(species: [species("a", types: [.sea])])
        var state = PKSaveState(startIsland: "harbour", seed: 1)
        XCTAssertFalse(state.isWipedOut, "an empty party is not a wipe")

        state.add(PKCreature.fresh(c.species("a")!, level: 5, content: c))
        XCTAssertFalse(state.isWipedOut)
        state.party[0].health = 0
        XCTAssertTrue(state.isWipedOut)
        XCTAssertNil(state.leadIndex)
    }

    func testASaveRoundTripsLosslessly() throws {
        let c = content(species: [species("a", types: [.sea])])
        var state = PKSaveState(startIsland: "harbour", seed: 12345)
        state.add(PKCreature.fresh(c.species("a")!, level: 7, content: c))
        state.give("snare", 3)
        state.flags.insert("beat_kid")
        state.coin = 250
        state.islandID = "pans"
        state.discovered.insert("pans")

        let data = try JSONEncoder().encode(state)
        let restored = try JSONDecoder().decode(PKSaveState.self, from: data)

        XCTAssertEqual(restored, state)
        XCTAssertEqual(restored.islandID, "pans")
        XCTAssertEqual(restored.discovered, ["harbour", "pans"])
        XCTAssertEqual(restored.seed, 12345, "the run must resume the same stream of luck")
    }

    func testAnOlderSaveIsDiscardedRatherThanGuessedAt() throws {
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("PKStoreTest-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = PKSaveStore(directory: directory)
        var state = PKSaveState(startIsland: "harbour", seed: 5)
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

    // MARK: - The shipped chart

    private func shippedChart() throws -> (PKContent, PKChart) {
        let c = try shipped()
        return (c, try XCTUnwrap(c.chart, "the shipped content must carry the chart"))
    }

    func testTheChartIsStructurallySound() throws {
        let (c, chart) = try shippedChart()
        let islandIDs = chart.islands.map(\.id)
        XCTAssertEqual(Set(islandIDs).count, islandIDs.count, "duplicate island ids")
        XCTAssertNotNil(chart.island(chart.start), "the start island must exist")

        for island in chart.islands {
            XCTAssertTrue((0...1).contains(island.x) && (0...1).contains(island.y),
                          "\(island.id) is off the chart")
            if let ground = island.ground {
                XCTAssertNotNil(c.encounterTable(ground.table),
                                "\(island.id) hunts missing table '\(ground.table)'")
            }
            if let captain = island.captain {
                XCTAssertNotNil(c.trainer(captain), "\(island.id) hosts missing captain '\(captain)'")
            }
            for resident in island.residents {
                XCTAssertNotNil(c.dialogue(resident.dialogue),
                                "\(island.id)/\(resident.id) speaks missing dialogue '\(resident.dialogue)'")
            }
            for itemID in island.shop {
                XCTAssertNotNil(c.item(itemID), "\(island.id) sells missing item '\(itemID)'")
            }
        }

        let routeIDs = chart.routes.map(\.id)
        XCTAssertEqual(Set(routeIDs).count, routeIDs.count, "duplicate route ids")
        for route in chart.routes {
            XCTAssertNotNil(chart.island(route.from), "\(route.id) starts nowhere")
            XCTAssertNotNil(chart.island(route.to), "\(route.id) ends nowhere")
            XCTAssertNotNil(c.encounterTable(route.table),
                            "\(route.id) rolls missing table '\(route.table)'")
            XCTAssertTrue((0...100).contains(route.riskPercent(in: chart.sea)),
                          "\(route.id) risk out of range")
            for pair in route.via {
                XCTAssertEqual(pair.count, 2, "\(route.id) has a malformed waypoint")
            }
            if route.requires != nil {
                XCTAssertNotNil(route.hint, "\(route.id) is locked but never explains itself")
            }
        }
    }

    /// Every gate must be a captain's flag: the chart opens by beating people,
    /// never by a flag nothing grants.
    func testEveryRouteGateIsSomeCaptainsFlag() throws {
        let (c, chart) = try shippedChart()
        let grantable = Set(c.trainers.map(\.flag))
        for route in chart.routes {
            guard let requires = route.requires else { continue }
            XCTAssertTrue(grantable.contains(requires),
                          "\(route.id) requires '\(requires)', which no captain grants")
        }
    }

    private func reachable(on chart: PKChart, flags: Set<String>) -> Set<String> {
        var reached: Set<String> = [chart.start]
        var frontier = [chart.start]
        while let current = frontier.popLast() {
            for route in chart.routes(from: current) where route.isOpen(flags: flags) {
                let other = route.other(than: current)
                if !reached.contains(other) {
                    reached.insert(other)
                    frontier.append(other)
                }
            }
        }
        return reached
    }

    /// The voyage in fast-forward: beat every captain you can reach, take the
    /// charts they draw, sail on. The whole archipelago must open, and it must
    /// take more than one round — an all-open chart has no journey in it.
    func testTheArchipelagoOpensCompletelyAndInOrder() throws {
        let (c, chart) = try shippedChart()

        var flags: Set<String> = []
        var rounds = 0
        while rounds < 12 {
            rounds += 1
            let reached = reachable(on: chart, flags: flags)
            var gained = false
            for islandID in reached {
                guard let trainerID = chart.island(islandID)?.captain,
                      let trainer = c.trainer(trainerID),
                      !flags.contains(trainer.flag) else { continue }
                flags.insert(trainer.flag)
                gained = true
            }
            if !gained { break }
        }

        XCTAssertEqual(reachable(on: chart, flags: flags), Set(chart.islands.map(\.id)),
                       "islands nobody can ever dock at")
        XCTAssertEqual(flags.count, c.trainers.count, "captains nobody can ever fight")
        XCTAssertGreaterThan(rounds, 2, "the whole sea opened at once — where is the voyage?")
    }

    /// The specific gates the pacing depends on.
    func testTheGatesActuallyGate() throws {
        let (c, chart) = try shippedChart()
        let everything = Set(c.trainers.map(\.flag))

        XCTAssertFalse(reachable(on: chart, flags: []).contains("pans"),
                       "the Pans must wait for Zoe's chart")
        XCTAssertFalse(reachable(on: chart, flags: everything.subtracting(["beat_diver"]))
                        .contains("lamp"),
                       "the Lamp must wait for Mira's chart, whatever else is won")
        XCTAssertTrue(reachable(on: chart, flags: []).contains("terraces"),
                      "the first crossing must be free or the game never starts")
    }

    /// No species may be locked out of the run: grounds, sea crossings,
    /// starters and evolution must cover the whole book of beasts.
    func testEverySpeciesRemainsObtainable() throws {
        let (c, chart) = try shippedChart()

        var obtainable = Set(c.starters)
        for island in chart.islands {
            guard let ground = island.ground,
                  let table = c.encounterTable(ground.table) else { continue }
            obtainable.formUnion(table.entries.map(\.species))
        }
        for route in chart.routes {
            guard let table = c.encounterTable(route.table) else { continue }
            obtainable.formUnion(table.entries.map(\.species))
        }
        var grew = true
        while grew {
            grew = false
            for id in obtainable {
                if let next = c.species(id)?.evolvesTo, !obtainable.contains(next) {
                    obtainable.insert(next)
                    grew = true
                }
            }
        }
        XCTAssertEqual(obtainable, Set(c.species.map(\.id)),
                       "unobtainable: \(Set(c.species.map(\.id)).subtracting(obtainable))")
    }

    /// Everyone the writer gave a voice must stand somewhere on the chart.
    func testEveryDialogueBelongsToSomeResident() throws {
        let (c, chart) = try shippedChart()
        let spoken = Set(chart.islands.flatMap { $0.residents.map(\.dialogue) })
        for dialogue in c.allDialogues {
            XCTAssertTrue(spoken.contains(dialogue.id),
                          "dialogue '\(dialogue.id)' belongs to nobody on any island")
        }
    }

    /// The Town: every island's scenes must carry everything the island
    /// offers, and nothing may point at a person, scene or painting that is
    /// not there. A hotspot that goes nowhere is a dead pixel in a world.
    func testTheTownIsFullyStaffed() throws {
        let (c, chart) = try shippedChart()

        for island in chart.islands {
            let scenes = island.allScenes
            XCTAssertFalse(scenes.isEmpty, "\(island.id) has no scenes — nowhere to stand")
            let sceneIDs = Set(scenes.map(\.id))
            let spots = scenes.flatMap { scene in scene.hotspots.map { (scene, $0) } }
            let kinds = spots.map(\.1.kind)

            // Staffing: the people, the trade, the bed, the hunt, the boat.
            let placed = spots.compactMap { $0.1.person }
            XCTAssertEqual(Set(placed), Set(island.residents.map(\.id)),
                           "\(island.id): residents and person hotspots disagree")
            XCTAssertEqual(placed.count, Set(placed).count,
                           "\(island.id): somebody stands in two places at once")
            XCTAssertEqual(!island.shop.isEmpty, kinds.contains(.shop),
                           "\(island.id): shop mismatch")
            XCTAssertEqual(island.heal, kinds.contains(.heal),
                           "\(island.id): heal mismatch")
            XCTAssertEqual(island.ground != nil, kinds.contains(.ground),
                           "\(island.id): ground mismatch")
            XCTAssertTrue(kinds.contains(.sail), "\(island.id): no way back to the boat")

            for (scene, spot) in spots {
                XCTAssertTrue((0...1).contains(spot.x) && (0...1).contains(spot.y),
                              "\(island.id)/\(scene.id)/\(spot.id) is off the painting")
                switch spot.kind {
                case .passage:
                    let to = try XCTUnwrap(spot.to, "\(island.id)/\(spot.id): passage to nowhere")
                    XCTAssertTrue(sceneIDs.contains(to),
                                  "\(island.id)/\(spot.id): passage to unknown scene '\(to)'")
                    // Every door works from both sides.
                    let returns = island.scene(to)!.hotspots
                        .contains { $0.kind == .passage && $0.to == scene.id }
                    XCTAssertTrue(returns,
                                  "\(island.id): \(scene.id) → \(to) has no way back")
                case .look, .find:
                    XCTAssertNotNil(spot.text,
                                    "\(island.id)/\(scene.id)/\(spot.id): nothing to say")
                case .person:
                    XCTAssertNotNil(spot.person, "\(island.id)/\(spot.id): person unset")
                default:
                    break
                }
            }
        }

        let sea = try XCTUnwrap(chart.sea, "the sea events are missing")
        let ids = sea.events.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count, "duplicate sea event ids")
        XCTAssertGreaterThanOrEqual(sea.events.filter { $0.kind == .sighting }.count, 6)
        XCTAssertTrue(sea.events.contains { $0.kind == .creature },
                      "a sea with no creatures in it is a postcard")

        for event in sea.events {
            XCTAssertGreaterThan(event.weight, 0, "\(event.id) is weightless")
            switch event.kind {
            case .sighting:
                XCTAssertNotNil(event.text, "\(event.id) says nothing")
            case .flotsam:
                XCTAssertNotNil(event.text, "\(event.id) says nothing")
                XCTAssertTrue(event.item != nil || event.coin != nil,
                              "\(event.id) gives nothing — that is a sighting")
                if let item = event.item {
                    XCTAssertNotNil(c.item(item), "\(event.id) names missing item '\(item)'")
                }
            case .special:
                let species = try XCTUnwrap(event.species, "\(event.id) has no species")
                XCTAssertNotNil(c.species(species), "\(event.id) names missing '\(species)'")
                XCTAssertNotNil(event.counter, "a special with no counter is a common event")
            case .creature:
                break
            }
        }

        // Every route must name a tier the sea knows, or carry a raw risk.
        for route in chart.routes {
            XCTAssertGreaterThan(route.riskPercent(in: sea), 0,
                                 "\(route.id) can never meet anything")
        }

        // Favours: each one a captain's, each one legible.
        let trainerFlags = Set(c.trainers.map(\.flag))
        for favour in chart.allFavours {
            XCTAssertTrue(trainerFlags.contains(favour.flag),
                          "favour \(favour.id) hangs on '\(favour.flag)', which no captain grants")
            XCTAssertFalse(favour.detail.isEmpty, "favour \(favour.id) explains nothing")
        }
        XCTAssertEqual(Set(chart.allFavours.map(\.flag)).count, chart.allFavours.count,
                       "two favours on one captain")
    }
}

// MARK: - Walking

/// The walkable ground is authored by hand over a painting, which is exactly
/// the kind of data that goes quietly wrong. These check the geometry, and
/// the shipped meshes against the shipped hotspots.
final class ThalassaWalkTests: XCTestCase {

    /// A room with a wall down the middle and a gap at the bottom.
    private func room() -> PKWalkGrid {
        var rows: [String] = []
        for row in 0..<10 {
            if row < 5 {
                rows.append("##########")
            } else if row < 9 {
                rows.append("...##.....")
            } else {
                rows.append("..........")
            }
        }
        return PKWalkGrid(columns: 10, rows: 10, cells: rows)
    }

    func testWalkableGroundKnowsItsOwnShape() {
        let grid = room()
        XCTAssertTrue(grid.isWalkable(CGPoint(x: 0.05, y: 0.55)))
        XCTAssertFalse(grid.isWalkable(CGPoint(x: 0.35, y: 0.55)), "that is the wall")
        XCTAssertFalse(grid.isWalkable(CGPoint(x: 0.5, y: 0.1)), "that is above the ground")
    }

    func testATapOnAWallSnapsToTheGroundBesideIt() {
        let grid = room()
        let snapped = try? XCTUnwrap(grid.nearestWalkable(to: CGPoint(x: 0.35, y: 0.55)))
        XCTAssertNotNil(snapped)
        if let snapped { XCTAssertTrue(grid.isWalkable(snapped)) }
    }

    func testTheRouteGoesRoundTheWallRatherThanThroughIt() throws {
        let grid = room()
        let start = CGPoint(x: 0.05, y: 0.55)
        let end = CGPoint(x: 0.85, y: 0.55)
        let route = try XCTUnwrap(grid.path(from: start, to: end), "no way round")

        for step in route {
            XCTAssertTrue(grid.isWalkable(step), "the route walks through a wall at \(step)")
        }
        // The only way past the wall is the open bottom row, so the path must
        // dip into it rather than cutting straight across.
        XCTAssertTrue(route.contains { $0.y > 0.9 }, "the route ignored the doorway")
    }

    func testGroundThatDoesNotConnectHasNoRoute() {
        let grid = PKWalkGrid(columns: 6, rows: 3,
                              cells: ["..##..", "..##..", "..##.."])
        XCTAssertNil(grid.path(from: CGPoint(x: 0.1, y: 0.5), to: CGPoint(x: 0.9, y: 0.5)),
                     "two islands of ground are not one room")
    }

    func testTheFigureShrinksAsItWalksUpstage() {
        let near = PKPerspective.height(at: 0.95, near: 1, far: 0.5)
        let far = PKPerspective.height(at: 0.55, near: 1, far: 0.5)
        XCTAssertGreaterThan(near, far, "a figure that never changes size is a sticker")
        XCTAssertEqual(near, PKPerspective.nearHeight, accuracy: 0.02)
        XCTAssertEqual(far, PKPerspective.farHeight, accuracy: 0.02)
    }

    func testWalkingArrivesAndRunsItsErrandExactlyOnce() {
        let walker = PKWalker(at: CGPoint(x: 0, y: 1))
        walker.walk([CGPoint(x: 0, y: 0.5)], errand: "well")

        var errands: [String] = []
        for _ in 0..<400 {
            if let errand = walker.advance(by: 0.05) { errands.append(errand) }
        }
        XCTAssertEqual(errands, ["well"], "the errand must fire once, on arrival")
        XCTAssertFalse(walker.isWalking)
        XCTAssertEqual(walker.position.y, 0.5, accuracy: 0.001)
        XCTAssertEqual(walker.facing, .away, "walking up the painting faces away")
    }

    func testTheFigureTurnsToTheWayItIsGoing() {
        let walker = PKWalker(at: CGPoint(x: 0.5, y: 0.9))
        walker.walk([CGPoint(x: 0.9, y: 0.9)])
        walker.advance(by: 0.2)
        XCTAssertEqual(walker.facing, .right)

        walker.walk([CGPoint(x: 0.1, y: 0.9)])
        walker.advance(by: 0.2)
        XCTAssertEqual(walker.facing, .left)
    }

    // MARK: The shipped ground

    func testEverySceneHasGroundYouCanStandOnAndReachEverythingFrom() throws {
        let content = try PKContentLoader.loadBundled(Bundle(for: type(of: self)))
        let chart = try XCTUnwrap(content.chart)

        for island in chart.islands {
            for scene in island.allScenes {
                let grid = try XCTUnwrap(scene.walk,
                                         "\(island.id)/\(scene.id) has no ground to walk on")
                XCTAssertGreaterThan(grid.walkableCells.count, 60,
                                     "\(island.id)/\(scene.id): nowhere to walk")

                let spawn = try XCTUnwrap(scene.spawnPoint, "\(island.id)/\(scene.id): no spawn")
                let start = try XCTUnwrap(grid.nearestWalkable(to: spawn))
                XCTAssertTrue(grid.isWalkable(start))

                // Everything in the scene must be reachable on foot from the
                // spawn — an unreachable hotspot is a quest that cannot be
                // finished, and it would never show up in a screenshot.
                for spot in scene.hotspots {
                    let below = CGPoint(x: spot.x, y: min(1, spot.y + 0.06))
                    let target = try XCTUnwrap(grid.nearestWalkable(to: below),
                                               "\(island.id)/\(scene.id)/\(spot.id): nowhere to stand")
                    XCTAssertNotNil(grid.path(from: start, to: target),
                                    "\(island.id)/\(scene.id)/\(spot.id) cannot be walked to")
                }

                let range = grid.verticalRange
                XCTAssertGreaterThan(range.near, range.far,
                                     "\(island.id)/\(scene.id): ground has no depth")
            }
        }
    }
}

// MARK: - The voyage

final class ThalassaVoyageTests: XCTestCase {

    private func fixtureChart(risk: Int = 100, requires: String? = nil,
                              table: String = "t") -> PKChart {
        PKChart(start: "a",
                islands: [
                    PKIsland(id: "a", name: "A", x: 0.2, y: 0.5, blurb: "",
                             arrival: "A again.", residents: []),
                    PKIsland(id: "b", name: "B", x: 0.8, y: 0.5, blurb: "",
                             arrival: "B at last.", residents: []),
                ],
                routes: [
                    PKRoute(id: "ab", name: "The Crossing", from: "a", to: "b",
                            via: [[0.5, 0.35]], table: table, risk: risk,
                            requires: requires, hint: requires.map { _ in "Locked." }),
                ])
    }

    func testTheBoatCrossesMeetsItsEncounterOnceAndArrives() {
        let chart = fixtureChart()
        let voyage = PKVoyage(chart: chart, at: "a")
        var arrivals: [String] = []
        var encounters: [String] = []
        voyage.onArrive = { arrivals.append($0) }
        voyage.onEncounter = { encounters.append($0.table) }

        voyage.beginSailing(chart.routes[0], encounterAt: 0.5)
        XCTAssertTrue(voyage.isSailing)

        var safety = 0
        while voyage.sailing?.paused != true, safety < 500 {
            voyage.advance(by: 0.05)
            safety += 1
        }
        XCTAssertEqual(encounters, ["t"], "the encounter fires at its point")
        XCTAssertTrue(voyage.isSailing, "a battle does not finish the crossing")

        let held = voyage.sailing!.progress
        voyage.advance(by: 5)
        XCTAssertEqual(voyage.sailing!.progress, held, "a paused boat holds its water")

        voyage.resume()
        safety = 0
        while voyage.isSailing, safety < 500 {
            voyage.advance(by: 0.05)
            safety += 1
        }
        XCTAssertEqual(arrivals, ["b"])
        XCTAssertEqual(voyage.islandID, "b")
        XCTAssertEqual(encounters, ["t"], "one roll per crossing, never two")
    }

    func testACalmCrossingJustArrives() {
        let chart = fixtureChart()
        let voyage = PKVoyage(chart: chart, at: "a")
        var encounters = 0
        voyage.onEncounter = { _ in encounters += 1 }

        voyage.beginSailing(chart.routes[0], encounterAt: nil)
        var safety = 0
        while voyage.isSailing, safety < 500 {
            voyage.advance(by: 0.05)
            safety += 1
        }
        XCTAssertEqual(voyage.islandID, "b")
        XCTAssertEqual(encounters, 0)
    }

    func testGeometryWalksTheLineEndToEnd() {
        let line = [CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 0), CGPoint(x: 1, y: 1)]
        XCTAssertEqual(PKVoyage.length(of: line), 2, accuracy: 0.0001)
        XCTAssertEqual(PKVoyage.point(along: line, fraction: 0), CGPoint(x: 0, y: 0))
        XCTAssertEqual(PKVoyage.point(along: line, fraction: 1), CGPoint(x: 1, y: 1))
        let mid = PKVoyage.point(along: line, fraction: 0.5)
        XCTAssertEqual(mid.x, 1, accuracy: 0.0001)
        XCTAssertEqual(mid.y, 0, accuracy: 0.0001)
    }

    /// Whether a crossing meets a creature comes from the run's seed: the same
    /// save, reloaded, rolls the same sea.
    func testCrossingLuckIsTheRunsLuck() throws {
        let species = PKSpecies(id: "s", name: "S", types: [.sea], blurb: "",
                                baseHP: 40, baseAttack: 40, baseDefence: 40, baseSpeed: 40,
                                catchRate: 100, moves: [PKLearnable(move: "hit", level: 1)],
                                evolvesTo: nil, evolvesAt: nil, art: nil)
        let content = PKContent(
            version: 2, typeChart: PKTypeChart(multipliers: [:]),
            species: [species],
            moves: [PKMove(id: "hit", name: "Hit", type: .sea, power: 40,
                           accuracy: 100, uses: 20, blurb: "", effect: nil)],
            items: [],
            encounters: [PKEncounterTable(id: "t",
                                          entries: [PKEncounterEntry(species: "s", weight: 1)],
                                          minLevel: 3, maxLevel: 5)],
            trainers: [], starters: [],
            chart: fixtureChart(risk: 50))

        func roll() throws -> [Bool] {
            let directory = URL(fileURLWithPath: NSTemporaryDirectory())
                .appendingPathComponent("PKVoyageTest-\(UUID().uuidString)", isDirectory: true)
            defer { try? FileManager.default.removeItem(at: directory) }

            let store = PKSaveStore(directory: directory)
            var state = PKSaveState(startIsland: "a", seed: 4242)
            state.add(PKCreature.fresh(species, level: 5, content: content))
            store.save(state)

            let game = PKGameLogic(content: content, store: store)
            game.continueGame()
            let voyage = try XCTUnwrap(game.voyage)

            var luck: [Bool] = []
            for _ in 0..<8 {
                game.sail(content.chart!.routes[0])
                luck.append(voyage.sailing?.encounterAt != nil)
                voyage.abandonCrossing(at: "a")
            }
            return luck
        }

        let first = try roll()
        let second = try roll()
        XCTAssertEqual(first, second, "the same seed must sail the same sea")
        XCTAssertTrue(first.contains(true), "at 50 percent risk, eight crossings should meet something")
        XCTAssertTrue(first.contains(false), "and should not meet something every time")
    }

    // MARK: The crossing's events

    private func seaContent(risk: Int, wildSpeed: Int, leadSpeed: Int = 40,
                            paleAfter: Int = 99, table: String = "t",
                            creatureWeight: Int = 100) -> PKContent {
        let hit = PKMove(id: "hit", name: "Hit", type: .sea, power: 40,
                         accuracy: 100, uses: 20, blurb: "", effect: nil)
        let lead = PKSpecies(id: "lead", name: "Lead", types: [.sea], blurb: "",
                             baseHP: 40, baseAttack: 40, baseDefence: 40, baseSpeed: leadSpeed,
                             catchRate: 100, moves: [PKLearnable(move: "hit", level: 1)],
                             evolvesTo: nil, evolvesAt: nil, art: nil)
        let wild = PKSpecies(id: "wild", name: "Wild", types: [.salt], blurb: "",
                             baseHP: 40, baseAttack: 40, baseDefence: 40, baseSpeed: wildSpeed,
                             catchRate: 100, moves: [PKLearnable(move: "hit", level: 1)],
                             evolvesTo: nil, evolvesAt: nil, art: nil)
        var chart = fixtureChart(risk: risk, table: table)
        var pale = PKSeaEvent(id: "e_pale", kind: .special, weight: 100000)
        pale.counter = 1
        pale.species = "wild"
        pale.level = 30
        pale.title = "The Pale One"
        pale.text = "It was already here."
        pale.requires = PKSeaCondition(deepCrossings: paleAfter,
                                       tables: ["deep_channel", "night_strait"])

        var sighting = PKSeaEvent(id: "e_sighting", kind: .sighting, weight: 40)
        sighting.text = "The water minds its own business."
        var tin = PKSeaEvent(id: "e_tin", kind: .flotsam, weight: 30)
        tin.item = "salve"
        tin.text = "A tin rides the swell."
        var purse = PKSeaEvent(id: "e_purse", kind: .flotsam, weight: 30)
        purse.coin = 25
        purse.text = "A purse that no longer minds."

        chart.sea = PKSea(
            events: [PKSeaEvent(id: "e_creature", kind: .creature, weight: creatureWeight),
                     sighting, tin, purse, pale],
            steerShow: "Something is coming.",
            steerSuccess: "It does not follow.",
            steerFail: "It is faster.",
            ambush: "It is alongside already.")
        return PKContent(
            version: 2, typeChart: PKTypeChart(multipliers: [:]),
            species: [lead, wild], moves: [hit],
            items: [PKItem(id: "salve", name: "Salve", kind: .potion, blurb: "",
                           price: 10, power: 20, icon: "circle")],
            encounters: [PKEncounterTable(id: table,
                                          entries: [PKEncounterEntry(species: "wild", weight: 1)],
                                          minLevel: 5, maxLevel: 5)],
            trainers: [], starters: [], chart: chart)
    }

    private func game(with content: PKContent, seed: UInt64 = 7,
                      directory: URL) -> PKGameLogic {
        let store = PKSaveStore(directory: directory)
        var state = PKSaveState(startIsland: "a", seed: seed)
        if let lead = content.species("lead") {
            state.add(PKCreature.fresh(lead, level: 10, content: content))
        }
        store.save(state)
        let game = PKGameLogic(content: content, store: store)
        game.continueGame()
        return game
    }

    private func tempDirectory() -> URL {
        URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("PKSeaTest-\(UUID().uuidString)", isDirectory: true)
    }

    /// Drives the voyage clock until a condition holds or patience runs out.
    private func drive(_ voyage: PKVoyage, until done: () -> Bool) {
        var safety = 0
        while !done(), safety < 800 {
            voyage.advance(by: 0.05)
            safety += 1
        }
    }

    /// The Outdoorsman check, sea-shaped: the answer is knowledge, not luck.
    func testSteerAwayIsKnowledgeNotAGamble() throws {
        // A slow wild creature: the lead outruns it, the crossing continues.
        let calm = tempDirectory()
        defer { try? FileManager.default.removeItem(at: calm) }
        let fast = game(with: seaContent(risk: 100, wildSpeed: 5), directory: calm)
        fast.sail(fast.content!.chart!.routes[0])
        drive(fast.voyage!) { fast.pendingEncounter != nil }
        XCTAssertNotNil(fast.pendingEncounter)
        XCTAssertTrue(fast.steerLooksGood, "the card must tell the truth")
        fast.steerAway()
        XCTAssertNil(fast.battle, "outrun means no battle")
        XCTAssertNil(fast.pendingEncounter)
        drive(fast.voyage!) { !fast.voyage!.isSailing }
        XCTAssertEqual(fast.voyage!.islandID, "b", "the crossing completes")

        // A fast one: steering fails into the fight it warned about.
        let rough = tempDirectory()
        defer { try? FileManager.default.removeItem(at: rough) }
        let slow = game(with: seaContent(risk: 100, wildSpeed: 200), directory: rough)
        slow.sail(slow.content!.chart!.routes[0])
        drive(slow.voyage!) { slow.pendingEncounter != nil }
        XCTAssertFalse(slow.steerLooksGood)
        slow.steerAway()
        XCTAssertNotNil(slow.battle, "it was faster; the fight happens")
    }

    /// With no creature risk, the sea still speaks: sightings pass through
    /// the log and flotsam ends up aboard — both from the run's stream.
    func testTheSeaSpeaksAndSurrendersFlotsam() throws {
        let directory = tempDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let g = game(with: seaContent(risk: 100, wildSpeed: 5, creatureWeight: 0),
                     directory: directory)
        let voyage = g.voyage!

        let sightings = Set(g.content!.chart!.sea!.events
            .filter { $0.kind == .sighting }.compactMap(\.text))
        var sawSighting = false
        var salveBefore = g.state?.itemCount("salve") ?? 0
        var coinBefore = g.state?.coin ?? 0
        var gotFlotsam = false

        for _ in 0..<30 {
            g.sail(g.content!.chart!.routes[0])
            drive(voyage) { !voyage.isSailing }
            let salve = g.state?.itemCount("salve") ?? 0
            let coin = g.state?.coin ?? 0
            if salve > salveBefore || coin > coinBefore { gotFlotsam = true }
            if g.log.contains(where: { sightings.contains($0) }) { sawSighting = true }
            salveBefore = salve
            coinBefore = coin
            voyage.abandonCrossing(at: "a")
        }
        XCTAssertTrue(gotFlotsam, "thirty calm crossings should haul something aboard")
        XCTAssertTrue(sawSighting, "and the sea should have said something")
    }

    /// The special encounter runs on the odometer, once, and never again.
    func testThePaleOneKeepsItsAppointment() throws {
        let directory = tempDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let g = game(with: seaContent(risk: 100, wildSpeed: 5, paleAfter: 2,
                                      table: "deep_channel", creatureWeight: 0),
                     directory: directory)
        let voyage = g.voyage!
        let route = g.content!.chart!.routes[0]

        // First deep crossing: too early.
        g.sail(route)
        drive(voyage) { !voyage.isSailing && g.pendingEncounter == nil }
        XCTAssertEqual(g.state?.deepCrossings, 1)
        XCTAssertNil(g.state?.seaEventsSpent["e_pale"])

        // Second: the appointment.
        g.sail(route)
        drive(voyage) { g.pendingEncounter != nil }
        let pending = try XCTUnwrap(g.pendingEncounter)
        XCTAssertTrue(pending.special)
        XCTAssertEqual(pending.creature.level, 30)
        g.meetEncounter()
        XCTAssertEqual(g.battleTitle, "The Pale One")
        XCTAssertEqual(g.state?.seaEventsSpent["e_pale"], 1)

        // And never again. Without this the legend would re-arm on every
        // later deep crossing and switch off the ordinary sea entirely.
        g.voyage?.abandonCrossing(at: "a")
        g.sail(route)
        drive(voyage) { !voyage.isSailing && g.pendingEncounter == nil }
        XCTAssertNil(g.pendingEncounter, "the Pale One kept its appointment twice")
    }

    /// Steering wide from the legend still spends it: escaping is an ending
    /// too. The first version set the flag only when the battle began, so a
    /// fast lead could meet the Pale One on every deep crossing forever.
    func testSteeringWideFromTheLegendStillSpendsIt() throws {
        let directory = tempDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        // A lead fast enough to outrun it, so the steer succeeds.
        let g = game(with: seaContent(risk: 100, wildSpeed: 1, leadSpeed: 200,
                                      paleAfter: 1, table: "deep_channel",
                                      creatureWeight: 0),
                     directory: directory)
        let voyage = g.voyage!
        let route = g.content!.chart!.routes[0]

        g.sail(route)
        drive(voyage) { g.pendingEncounter != nil }
        XCTAssertTrue(try XCTUnwrap(g.pendingEncounter).special)
        g.steerAway()
        XCTAssertNil(g.battle, "the lead was faster")
        XCTAssertEqual(g.state?.seaEventsSpent["e_pale"], 1,
                       "steering wide must still spend the encounter")

        drive(voyage) { !voyage.isSailing }
        g.voyage?.abandonCrossing(at: "a")
        g.sail(route)
        drive(voyage) { !voyage.isSailing && g.pendingEncounter == nil }
        XCTAssertNil(g.pendingEncounter, "it came back after being outrun")
    }

    /// A sailed line is remembered — the chart fills in, Fallout-fashion.
    func testSailedRoutesAreRemembered() throws {
        let directory = tempDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let g = game(with: seaContent(risk: 100, wildSpeed: 5, creatureWeight: 0),
                     directory: directory)
        g.sail(g.content!.chart!.routes[0])
        drive(g.voyage!) { !g.voyage!.isSailing }
        XCTAssertTrue(g.state?.flags.contains("sailed_ab") ?? false)
    }

    func testALockedRouteRefusesToSail() throws {
        let content = PKContent(
            version: 2, typeChart: PKTypeChart(multipliers: [:]),
            species: [], moves: [], items: [], encounters: [], trainers: [], starters: [],
            chart: fixtureChart(requires: "beat_nobody"))

        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("PKVoyageTest-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = PKSaveStore(directory: directory)
        store.save(PKSaveState(startIsland: "a", seed: 7))

        let game = PKGameLogic(content: content, store: store)
        game.continueGame()

        game.sail(content.chart!.routes[0])
        XCTAssertNil(game.voyage?.sailing, "a locked route must not begin")
        XCTAssertEqual(game.log.last, "Locked.", "the refusal explains itself")
    }
}

/// Where review renders go. The simulator wipes its temporary directory
/// between runs, so artifacts are written next to the source tree instead —
/// located from #filePath so this works on any machine.
enum PKRenderOut {
    static func url(_ name: String) -> URL {
        let here = URL(fileURLWithPath: #filePath)          // .../SwiftUI2048Tests/ThalassaTests.swift
        let root = here.deletingLastPathComponent().deletingLastPathComponent()
        let directory = root.appendingPathComponent("build/renders", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appendingPathComponent(name)
    }
}

// MARK: - Rendering

/// The chart renderer is where a correct model can still show nothing at all.
/// This renders the real view over the real shipped content and writes it out
/// so it can be looked at.
final class ThalassaRenderTests: XCTestCase {

    @MainActor
    func testTheChartRendersActualPixels() throws {
        let content = try PKContentLoader.loadBundled(Bundle(for: type(of: self)))
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("PKChartRender-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = PKSaveStore(directory: directory)
        var state = PKSaveState(startIsland: content.chart!.start, seed: 1)
        if let starter = content.starters.first.flatMap({ content.species($0) }) {
            state.add(PKCreature.fresh(starter, level: 5, content: content))
        }
        // A mid-run chart: some of it known, some of it still hearsay.
        state.discovered = [content.chart!.start, "terraces"]
        state.flags = ["beat_kid"]
        store.save(state)

        let game = PKGameLogic(content: content, store: store)
        game.continueGame()
        let voyage = try XCTUnwrap(game.voyage)

        let view = PKChartView(game: game, voyage: voyage)
            .frame(width: 390, height: 640)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2

        let url = PKRenderOut.url("thalassa_chart.png")

        #if canImport(UIKit)
        let image = try XCTUnwrap(renderer.uiImage, "the chart produced no image at all")
        try XCTUnwrap(image.pngData()).write(to: url)
        #else
        let image = try XCTUnwrap(renderer.nsImage)
        let rep = try XCTUnwrap(NSBitmapImageRep(data: image.tiffRepresentation ?? Data()))
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: url)
        #endif

        print("CHART RENDERED: \(url.path)")
        XCTAssertEqual(image.size.width, 390, accuracy: 1)
    }

    @MainActor
    func testTheSceneRendersActualPixels() throws {
        let content = try PKContentLoader.loadBundled(Bundle(for: type(of: self)))
        let directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("PKSceneRender-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }

        let store = PKSaveStore(directory: directory)
        var state = PKSaveState(startIsland: content.chart!.start, seed: 1)
        if let starter = content.starters.first.flatMap({ content.species($0) }) {
            state.add(PKCreature.fresh(starter, level: 5, content: content))
        }
        store.save(state)

        let game = PKGameLogic(content: content, store: store)
        game.continueGame()
        let island = try XCTUnwrap(game.currentIsland)
        let scene = try XCTUnwrap(game.currentScene, "docking must land in a scene")

        // Walk the figure a little upstage first, so the render shows the
        // perspective scale doing its job rather than a figure at spawn.
        if let grid = scene.walk, let walker = game.walker,
           let route = grid.path(from: walker.position, to: CGPoint(x: 0.62, y: 0.74)) {
            walker.walk(route)
            for _ in 0..<400 where walker.isWalking { walker.advance(by: 0.02) }
        }

        let view = PKSceneView(game: game, island: island, scene: scene)
            .frame(width: 390, height: 760)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2

        let url = PKRenderOut.url("thalassa_scene.png")

        #if canImport(UIKit)
        let image = try XCTUnwrap(renderer.uiImage, "the scene produced no image at all")
        try XCTUnwrap(image.pngData()).write(to: url)
        #else
        let image = try XCTUnwrap(renderer.nsImage)
        let rep = try XCTUnwrap(NSBitmapImageRep(data: image.tiffRepresentation ?? Data()))
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: url)
        #endif

        print("SCENE RENDERED: \(url.path)")
        XCTAssertEqual(image.size.width, 390, accuracy: 1)
    }
}
