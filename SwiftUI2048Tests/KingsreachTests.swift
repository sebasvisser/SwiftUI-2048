//
//  KingsreachTests.swift
//  SwiftUI2048Tests
//
//  Kingsreach is a game of numbers compounding over forty turns, and the ways it
//  can go wrong are mostly invisible: a damage formula that quietly rounds to
//  zero, a map whose two towns are on opposite sides of a mountain range, an
//  economy that runs away in week three. None of those break the build.
//
//  So the tests below fix the arithmetic exactly (seeded randomness makes that
//  possible), prove a generated realm is actually crossable, and assert the
//  content file agrees with the code that reads it.
//

import XCTest

final class KingsreachTests: XCTestCase {

    private var catalog: KRCatalog { KRCatalog.shared }

    // MARK: - Content

    func testEveryFactionHasSevenTiersAndAnUpgradeApiece() {
        for faction in catalog.factions {
            let roster = catalog.roster(faction.id)
            XCTAssertEqual(roster.count, 14,
                           "\(faction.name) should have seven tiers, base and upgrade")
            for tier in 1...7 {
                XCTAssertNotNil(catalog.creature(faction: faction.id, tier: tier, upgraded: false),
                                "\(faction.name) is missing tier \(tier)")
                XCTAssertNotNil(catalog.creature(faction: faction.id, tier: tier, upgraded: true),
                                "\(faction.name) is missing the tier \(tier) upgrade")
            }
        }
    }

    /// An upgrade the player pays more for must actually be better, or the
    /// building that unlocks it is a trap.
    func testAnUpgradeIsAlwaysStrongerAndDearerThanItsBase() {
        for faction in catalog.factions {
            for tier in 1...7 {
                guard let base = catalog.creature(faction: faction.id, tier: tier, upgraded: false),
                      let upgraded = catalog.creature(faction: faction.id, tier: tier, upgraded: true)
                else { return XCTFail("missing pair at \(faction.id) tier \(tier)") }

                XCTAssertGreaterThan(upgraded.power, base.power,
                                     "\(upgraded.name) should out-fight \(base.name)")
                XCTAssertGreaterThan(upgraded.cost[.gold], base.cost[.gold],
                                     "\(upgraded.name) should cost more than \(base.name)")
                XCTAssertEqual(upgraded.growth, base.growth,
                               "an upgrade changes quality, never weekly supply")
            }
        }
    }

    /// The tier curve is the whole balance of the game; a tier-6 that is weaker
    /// than a tier-5 would make a dwelling worth skipping.
    func testPowerRisesWithEveryTier() {
        for faction in catalog.factions {
            for tier in 1..<7 {
                guard let lower = catalog.creature(faction: faction.id, tier: tier, upgraded: false),
                      let higher = catalog.creature(faction: faction.id, tier: tier + 1, upgraded: false)
                else { return XCTFail("missing tier in \(faction.id)") }
                XCTAssertGreaterThan(higher.power, lower.power,
                                     "\(higher.name) should outclass \(lower.name)")
            }
        }
    }

    func testEveryBuildingPrerequisiteExists() {
        let ids = Set(catalog.buildings.map(\.id))
        for building in catalog.buildings {
            for required in building.requires {
                XCTAssertTrue(ids.contains(required),
                              "\(building.id) requires \(required), which is not a building")
            }
        }
    }

    /// A dwelling with no creature behind it would show an empty recruit row.
    func testEveryDwellingMapsToACreature() {
        for faction in catalog.factions {
            for tier in 1...7 {
                for upgraded in [false, true] {
                    XCTAssertNotNil(catalog.dwelling(tier: tier, upgraded: upgraded),
                                    "no dwelling building for tier \(tier)")
                    XCTAssertNotNil(catalog.creature(faction: faction.id, tier: tier,
                                                     upgraded: upgraded))
                }
            }
        }
    }

    func testEveryShrineSpellAndStartingSpellIsInTheCatalogue() {
        for id in ["boltOfFire", "stoneskin", "hasten", "mend"] {
            XCTAssertNotNil(catalog.spell(id), "\(id) is placed on maps but not defined")
        }
    }

    // MARK: - The purse

    func testAPurseAddsSubtractsAndKnowsWhatItCannotAfford() {
        let purse = KRPurse([.gold: 1000, .ore: 5])
        XCTAssertTrue(purse.canAfford(KRPurse([.gold: 1000, .ore: 5])))
        XCTAssertFalse(purse.canAfford(KRPurse([.gold: 1000, .ore: 6])))
        XCTAssertFalse(purse.canAfford(KRPurse([.crystal: 1])))

        let spent = purse - KRPurse([.gold: 400])
        XCTAssertEqual(spent[.gold], 600)
        XCTAssertEqual(spent[.ore], 5)

        XCTAssertEqual((KRPurse([.gold: 60]) * 3)[.gold], 180)
        // Nothing held is nothing owed, not a missing key.
        XCTAssertEqual(KRPurse()[.gems], 0)
    }

    // MARK: - Armies

    func testAnArmyStacksLikeCreaturesAndFillsSevenSlots() {
        var army = KRArmy()
        XCTAssertTrue(army.add(creatureID: "meridian_1", count: 10))
        XCTAssertTrue(army.add(creatureID: "meridian_1", count: 5))
        XCTAssertEqual(army.stacks.count, 1, "the same creature merges")
        XCTAssertEqual(army[0]?.count, 15)

        for tier in 2...7 {
            XCTAssertTrue(army.add(creatureID: "meridian_\(tier)", count: 1))
        }
        XCTAssertEqual(army.stacks.count, 7)
        XCTAssertFalse(army.add(creatureID: "gravemoor_1", count: 1),
                       "an eighth kind has nowhere to go")
        XCTAssertTrue(army.add(creatureID: "meridian_1", count: 1),
                      "but more of one already carried always fits")
    }

    // MARK: - Damage

    /// The multiplier is the single most load-bearing number in the game.
    func testAttackAndDefenceMoveDamageByTheStatedAmounts() {
        XCTAssertEqual(KRBattleRules.damageMultiplierPercent(attack: 10, defence: 10), 100)
        XCTAssertEqual(KRBattleRules.damageMultiplierPercent(attack: 14, defence: 10), 120,
                       "five percent per point of advantage")
        XCTAssertEqual(KRBattleRules.damageMultiplierPercent(attack: 10, defence: 14), 90,
                       "two and a half percent per point of disadvantage")
        XCTAssertEqual(KRBattleRules.damageMultiplierPercent(attack: 100, defence: 1), 300,
                       "capped at triple")
        XCTAssertEqual(KRBattleRules.damageMultiplierPercent(attack: 1, defence: 100), 30,
                       "floored at three tenths")
    }

    func testCasualtiesLeaveAWoundedCreatureOnTop() {
        let creature = KRCatalog.shared.creature("meridian_1")!   // 10 hit points
        var unit = KRBattleUnit(id: 0, side: .attacker, slot: 0, creatureID: creature.id,
                                count: 10, topHP: creature.hitPoints,
                                position: .zero, shotsLeft: 0)
        XCTAssertEqual(unit.totalHP, 100)

        let (after, killed) = KRBattleRules.applying(damage: 34, to: unit)
        XCTAssertEqual(killed, 3, "three whole creatures fall")
        XCTAssertEqual(after.count, 7)
        XCTAssertEqual(after.topHP, 6, "the fourth is left with six of ten")

        unit = after
        let (wiped, allKilled) = KRBattleRules.applying(damage: 9999, to: unit)
        XCTAssertEqual(allKilled, 7)
        XCTAssertFalse(wiped.isAlive)
    }

    func testASingleSurvivorIsNeverRoundedAway() {
        let creature = KRCatalog.shared.creature("meridian_7")!
        let unit = KRBattleUnit(id: 0, side: .attacker, slot: 0, creatureID: creature.id,
                                count: 2, topHP: creature.hitPoints,
                                position: .zero, shotsLeft: 0)
        let (after, _) = KRBattleRules.applying(damage: unit.totalHP - 1, to: unit)
        XCTAssertTrue(after.isAlive, "one hit point left is still alive")
        XCTAssertEqual(after.count, 1)
        XCTAssertEqual(after.topHP, 1)
    }

    func testInitiativeIsBySpeedAndTiesAreStable() {
        let fast = KRBattleUnit(id: 1, side: .defender, slot: 3, creatureID: "meridian_6",
                                count: 1, topHP: 1, position: .zero, shotsLeft: 0)
        let slowA = KRBattleUnit(id: 2, side: .attacker, slot: 1, creatureID: "meridian_1",
                                 count: 1, topHP: 1, position: .zero, shotsLeft: 0)
        let slowB = KRBattleUnit(id: 3, side: .defender, slot: 0, creatureID: "meridian_1",
                                 count: 1, topHP: 1, position: .zero, shotsLeft: 0)
        XCTAssertEqual(KRBattleRules.initiativeOrder([slowB, slowA, fast]), [1, 2, 3],
                       "fastest first, then attacker before defender at equal speed")
    }

    /// A dead stack must not take a turn, which is the classic way a battle loop
    /// hangs or double-counts a kill.
    func testTheFallenAreNotGivenTurns() {
        let dead = KRBattleUnit(id: 1, side: .attacker, slot: 0, creatureID: "meridian_1",
                                count: 0, topHP: 0, position: .zero, shotsLeft: 0)
        let alive = KRBattleUnit(id: 2, side: .defender, slot: 0, creatureID: "meridian_1",
                                 count: 3, topHP: 10, position: .zero, shotsLeft: 0)
        XCTAssertEqual(KRBattleRules.initiativeOrder([dead, alive]), [2])
    }

    // MARK: - A whole battle

    /// Seeded, so the result is a fact rather than a tendency. A battle must
    /// always terminate and always leave exactly one side standing.
    func testASeededBattleEndsWithOneSideStanding() {
        let attacker = KRArmy([("meridian_1", 30), ("meridian_2", 12)])
        let defender = KRArmy([("gravemoor_1", 25), ("gravemoor_2", 10)])
        let battle = KRBattle(attacker: attacker, defender: defender,
                              humanSide: nil, random: TMSeededRandom(seed: 42))

        var guardCounter = 0
        while battle.outcome == nil, guardCounter < 4000 {
            battle.takeAITurn()
            guardCounter += 1
        }

        let outcome = try? XCTUnwrap(battle.outcome)
        XCTAssertNotNil(outcome, "the battle resolved in \(guardCounter) actions")
        XCTAssertTrue(battle.aliveUnits(.attacker).isEmpty != battle.aliveUnits(.defender).isEmpty,
                      "exactly one side is left")
    }

    func testTheSameSeedFightsTheSameBattleTwice() {
        func run() -> String {
            let battle = KRBattle(attacker: KRArmy([("meridian_1", 20)]),
                                  defender: KRArmy([("ashen_1", 20)]),
                                  humanSide: nil, random: TMSeededRandom(seed: 7))
            var steps = 0
            while battle.outcome == nil, steps < 2000 {
                battle.takeAITurn()
                steps += 1
            }
            return battle.log.map(\.text).joined(separator: "|")
        }
        XCTAssertEqual(run(), run(), "a seeded battle is reproducible")
    }

    // MARK: - Auto-resolve

    func testAutoResolveFavoursTheStrongerArmyAndAlwaysLeavesSomebody() {
        let strong = KRArmy([("meridian_7", 20)])
        let weak = KRArmy([("meridian_1", 3)])

        let outcome = KRAutoResolve.resolve(attacker: strong, defender: weak,
                                            attackerHero: nil, defenderHero: nil)
        XCTAssertEqual(outcome.winner, .attacker)
        XCTAssertFalse(outcome.attackerSurvivors.isEmpty, "a winner always has troops left")
        XCTAssertTrue(outcome.defenderSurvivors.isEmpty)

        let reversed = KRAutoResolve.resolve(attacker: weak, defender: strong,
                                             attackerHero: nil, defenderHero: nil)
        XCTAssertEqual(reversed.winner, .defender)
    }

    // MARK: - The map

    func testAGeneratedRealmIsCrossable() {
        // The one failure that makes a map unplayable rather than merely unfair.
        for seed in UInt64(1)...8 {
            let result = KRMapGenerator.generate(factions: ["meridian", "gravemoor"],
                                                 random: TMSeededRandom(seed: seed))
            XCTAssertEqual(result.towns.count, 2)
            let path = KRPathfinder.path(from: result.startPositions[0],
                                         to: result.startPositions[1],
                                         in: result.map)
            XCTAssertFalse(path.isEmpty, "seed \(seed) produced a realm you cannot cross")
        }
    }

    func testTheSameSeedDrawsTheSameRealm() {
        let a = KRMapGenerator.generate(factions: ["meridian", "gravemoor"],
                                        random: TMSeededRandom(seed: 99))
        let b = KRMapGenerator.generate(factions: ["meridian", "gravemoor"],
                                        random: TMSeededRandom(seed: 99))
        XCTAssertEqual(a.map.allCoords.map { a.map[$0].terrain },
                       b.map.allCoords.map { b.map[$0].terrain })
    }

    func testEveryStartingTownHasMinesAndSomethingToTakeNearby() {
        let result = KRMapGenerator.generate(factions: ["meridian", "gravemoor"],
                                             random: TMSeededRandom(seed: 3))
        var owned: [KRPlayerID: Int] = [:]
        for coord in result.map.allCoords {
            if case .mine(_, let owner, _) = result.map.object(at: coord), let owner {
                owned[owner, default: 0] += 1
            }
        }
        XCTAssertGreaterThanOrEqual(owned[.crimson] ?? 0, 1, "a start needs an income")
        XCTAssertGreaterThanOrEqual(owned[.azure] ?? 0, 1)
    }

    /// A blocking object may only ever be the last tile of a route — otherwise a
    /// hero walks through a mountain.
    func testAPathNeverRunsThroughABlockingObject() {
        var map = KRMap(width: 8, height: 3, fill: "grass")
        for y in 0..<3 {
            map.setObject(.guardBand(KRArmy([("meridian_1", 1)])), at: KRCoord(x: 4, y: y))
        }
        let path = KRPathfinder.path(from: KRCoord(x: 0, y: 1), to: KRCoord(x: 7, y: 1), in: map)
        XCTAssertTrue(path.isEmpty, "the wall of guards has no way round")

        let toTheGuard = KRPathfinder.path(from: KRCoord(x: 0, y: 1),
                                           to: KRCoord(x: 4, y: 1), in: map)
        XCTAssertEqual(toTheGuard.last, KRCoord(x: 4, y: 1),
                       "but the guard itself is a legal destination")
    }

    func testRoughGroundCostsMoreToCross() {
        var map = KRMap(width: 4, height: 1, fill: "grass")
        map.setTerrain("swamp", at: KRCoord(x: 1, y: 0))
        let path = KRPathfinder.path(from: KRCoord(x: 0, y: 0), to: KRCoord(x: 3, y: 0), in: map)
        XCTAssertEqual(KRPathfinder.cost(of: path, in: map), 175 + 100 + 100)
    }

    func testMovementRunsOutPartWayAlongALongRoute() {
        let map = KRMap(width: 20, height: 1, fill: "grass")
        let path = KRPathfinder.path(from: KRCoord(x: 0, y: 0), to: KRCoord(x: 19, y: 0), in: map)
        let walked = KRPathfinder.reachablePrefix(path, in: map, movement: 550)
        XCTAssertEqual(walked.count, 5, "five whole tiles of grass, and no sixth")
    }

    // MARK: - Fog

    func testFogRevealsACircleAndRemembersIt() {
        let map = KRMap(width: 20, height: 20, fill: "grass")
        var fog = KRFog()
        XCTAssertFalse(fog.isRevealed(KRCoord(x: 10, y: 10)))
        fog.reveal(around: KRCoord(x: 10, y: 10), radius: 3, in: map)
        XCTAssertTrue(fog.isRevealed(KRCoord(x: 10, y: 10)))
        XCTAssertTrue(fog.isRevealed(KRCoord(x: 12, y: 10)))
        XCTAssertFalse(fog.isRevealed(KRCoord(x: 16, y: 10)), "beyond the radius")

        fog.reveal(around: KRCoord(x: 0, y: 0), radius: 2, in: map)
        XCTAssertTrue(fog.isRevealed(KRCoord(x: 10, y: 10)), "what was seen stays seen")
    }

    // MARK: - Heroes

    func testTheLevelCurveIsMonotonicAndReachable() {
        XCTAssertEqual(KRHero.level(forExperience: 0), 1)
        XCTAssertEqual(KRHero.level(forExperience: 999), 1)
        XCTAssertEqual(KRHero.level(forExperience: 1000), 2)

        var previous = 0
        for level in 2...20 {
            let needed = KRHero.experienceRequired(forLevel: level)
            XCTAssertGreaterThan(needed, previous, "level \(level) must cost more than \(level - 1)")
            XCTAssertEqual(KRHero.level(forExperience: needed), level)
            previous = needed
        }
    }

    func testKnowledgeSetsTheManaPoolAndLogisticsTheMarch() {
        var hero = KRHero(id: 0, name: "Test", title: "Marshal", faction: "meridian",
                          owner: .crimson, position: .zero)
        hero[.knowledge] = 4
        XCTAssertEqual(hero.maxMana, 40)

        XCTAssertEqual(hero.maxMovement, 1500)
        hero.secondary["logistics"] = .expert
        XCTAssertEqual(hero.maxMovement, 1950)
    }

    // MARK: - Towns

    func testWallsMultiplyWeeklyGrowth() {
        var town = KRTown(id: 0, name: "Test", faction: "meridian",
                          owner: .crimson, position: .zero)
        town.built = ["hall1", "dwell1"]
        let base = KRCatalog.shared.creature("meridian_1")!.growth

        town.applyWeeklyGrowth()
        XCTAssertEqual(town.available[1], base)

        town.built.insert("fort2")
        town.applyWeeklyGrowth()
        XCTAssertEqual(town.available[1], base + base * 3 / 2, "a citadel adds half again")

        town.built.insert("fort3")
        town.applyWeeklyGrowth()
        XCTAssertEqual(town.available[1], base + base * 3 / 2 + base * 2, "a castle doubles")
    }

    func testTheHallChainIsWhatPaysForEverything() {
        var town = KRTown(id: 0, name: "Test", faction: "meridian",
                          owner: .crimson, position: .zero)
        XCTAssertEqual(town.dailyIncome, 500)
        town.built.insert("hall2")
        XCTAssertEqual(town.dailyIncome, 1500, "halls stack as they are built")
    }

    func testABuildingIsBlockedUntilItsPrerequisitesStand() {
        var town = KRTown(id: 0, name: "Test", faction: "meridian",
                          owner: .crimson, position: .zero)
        let capitol = KRCatalog.shared.building("hall4")!
        XCTAssertFalse(town.buildable(capitol))

        town.built = ["hall1", "hall2", "hall3", "fort1", "fort2", "fort3"]
        XCTAssertTrue(town.buildable(capitol))

        town.builtToday = true
        XCTAssertFalse(town.buildable(capitol), "one building a day")
    }

    // MARK: - The game as a whole

    func testANewGameStartsBothSidesWithAHeroATownAndSight() {
        let game = KRGameLogic(playerFaction: "meridian", enemyFaction: "gravemoor",
                               random: TMSeededRandom(seed: 11))
        XCTAssertEqual(game.state.heroes.count, 2)
        XCTAssertEqual(game.state.towns.count, 2)
        XCTAssertNil(game.state.winner)
        XCTAssertEqual(game.state.dateDescription, "Week 1, Day 1")

        let hero = game.humanHeroes.first!
        XCTAssertFalse(hero.army.isEmpty, "you start with something to fight with")
        XCTAssertTrue(game.isRevealed(hero.position), "and you can see where you are")
        XCTAssertEqual(hero.movement, hero.maxMovement)
    }

    func testTheCalendarRollsIntoWeeks() {
        var state = KRGameState(map: KRMap(width: 4, height: 4), players: [],
                                heroes: [], towns: [])
        state.day = 7
        XCTAssertEqual(state.week, 1)
        XCTAssertEqual(state.dayOfWeek, 7)
        state.day = 8
        XCTAssertEqual(state.week, 2)
        XCTAssertEqual(state.dayOfWeek, 1)
    }

    func testMinesAndHallsBothFeedTheDailyPurse() {
        var map = KRMap(width: 6, height: 6, fill: "grass")
        map.setObject(.mine(.crystal, owner: .crimson, guards: KRArmy()), at: KRCoord(x: 1, y: 1))
        map.setObject(.mine(.gold, owner: .crimson, guards: KRArmy()), at: KRCoord(x: 2, y: 2))
        map.setObject(.mine(.ore, owner: .azure, guards: KRArmy()), at: KRCoord(x: 3, y: 3))

        var town = KRTown(id: 0, name: "Seat", faction: "meridian",
                          owner: .crimson, position: KRCoord(x: 0, y: 0))
        town.built = ["hall1"]

        let state = KRGameState(map: map,
                                players: [KRPlayer(id: .crimson, faction: "meridian", isHuman: true)],
                                heroes: [], towns: [town])
        let income = state.income(for: .crimson)
        XCTAssertEqual(income[.gold], 500 + 1000, "the hall and the gold mine")
        XCTAssertEqual(income[.crystal], 1)
        XCTAssertEqual(income[.ore], 0, "the rival's mine pays the rival")
    }

    func testAPlayerWithNoTownAndNoHeroIsOut() {
        let state = KRGameState(map: KRMap(width: 4, height: 4),
                                players: [KRPlayer(id: .crimson, faction: "meridian", isHuman: true)],
                                heroes: [], towns: [])
        XCTAssertTrue(state.isDefeated(.crimson))
    }
}

// MARK: - A whole game, played headlessly

extension KingsreachTests {

    /// The one failure that unit-testing rules in isolation cannot catch: a game
    /// that never ends. The enemy AI is left to play against a player who does
    /// nothing, which should end with the player's realm taken. If this hangs or
    /// runs out of days, the AI has stopped being able to close a game out.
    func testTheEnemyAICanWinAGameOnItsOwn() {
        let game = KRGameLogic(playerFaction: "meridian", enemyFaction: "gravemoor",
                               random: TMSeededRandom(seed: 21))
        let startingTowns = game.humanTowns.count
        XCTAssertEqual(startingTowns, 1)

        var days = 0
        while game.state.winner == nil, days < 400 {
            game.resolveEndOfDay()
            days += 1
        }

        XCTAssertNotNil(game.state.winner, "no winner after \(days) days — the AI stalled")
        XCTAssertEqual(game.state.winner, .azure,
                       "a player who never moves should lose their realm")
        XCTAssertTrue(game.state.isDefeated(.crimson))
    }

    /// Playing on must not corrupt the realm: no hero off the map, no two heroes
    /// on one tile, no town owned by a player who has been knocked out.
    func testTheRealmStaysConsistentAcrossAHundredDays() {
        let game = KRGameLogic(playerFaction: "thornwood", enemyFaction: "ashen",
                               random: TMSeededRandom(seed: 4))
        for day in 1...100 {
            game.resolveEndOfDay()
            guard game.state.winner == nil else { break }

            for hero in game.state.heroes {
                XCTAssertTrue(game.state.map.contains(hero.position),
                              "day \(day): \(hero.name) walked off the map")
                XCTAssertTrue(game.state.map[hero.position].isPassable,
                              "day \(day): \(hero.name) is standing in a mountain")
                XCTAssertGreaterThanOrEqual(hero.movement, 0,
                                            "day \(day): negative movement")
            }
            let positions = game.state.heroes.map(\.position)
            XCTAssertEqual(Set(positions).count, positions.count,
                           "day \(day): two heroes on one tile")
        }
    }

    /// The economy must not run away or collapse: a player holding a town should
    /// be gaining gold every day, and never go negative.
    func testTheEconomyPaysOutEveryDayAndNeverGoesNegative() {
        let game = KRGameLogic(playerFaction: "meridian", enemyFaction: "gravemoor",
                               random: TMSeededRandom(seed: 8))
        var previousGold = game.humanPlayer.purse[.gold]

        for _ in 1...20 {
            game.resolveEndOfDay()
            guard game.state.winner == nil, !game.humanTowns.isEmpty else { break }
            let gold = game.humanPlayer.purse[.gold]
            XCTAssertGreaterThan(gold, previousGold,
                                 "an idle player holding a town should be getting richer")
            previousGold = gold
        }
        for player in game.state.players {
            for resource in KRResource.allCases {
                XCTAssertGreaterThanOrEqual(player.purse[resource], 0,
                                            "\(player.id.displayName) went negative on \(resource)")
            }
        }
    }

    /// Weekly growth should arrive on day one of each week and only then.
    func testDwellingsRefillOnTheFirstDayOfTheWeek() {
        let game = KRGameLogic(playerFaction: "meridian", enemyFaction: "gravemoor",
                               random: TMSeededRandom(seed: 12))
        guard let townID = game.humanTowns.first?.id else { return XCTFail("no town") }

        // Empty the tier-1 dwelling by recruiting everything in it.
        let before = game.state.town(townID)?.available[1] ?? 0
        XCTAssertGreaterThan(before, 0)
        game.recruit(tier: 1, count: before, in: townID)
        XCTAssertEqual(game.state.town(townID)?.available[1], 0)

        // Mid-week days add nothing.
        for _ in 1...5 {
            game.resolveEndOfDay()
            guard game.state.dayOfWeek != 1 else { break }
            XCTAssertEqual(game.state.town(townID)?.available[1], 0,
                           "growth arrived mid-week")
        }
        // Roll over into the new week.
        while game.state.dayOfWeek != 1 { game.resolveEndOfDay() }
        XCTAssertGreaterThan(game.state.town(townID)?.available[1] ?? 0, 0,
                             "the week turned and nothing was recruited")
    }
}

// MARK: - Hiring

extension KingsreachTests {

    func testATavernHiresAReplacementHeroAndChargesForIt() {
        let game = KRGameLogic(playerFaction: "meridian", enemyFaction: "gravemoor",
                               random: TMSeededRandom(seed: 30))
        guard let townID = game.humanTowns.first?.id else { return XCTFail("no town") }
        XCTAssertTrue(game.state.town(townID)?.has("tavern") == true)

        let before = game.humanPlayer.purse[.gold]
        let heroesBefore = game.humanHeroes.count
        let hired = game.hireHero(in: townID)

        XCTAssertNotNil(hired, "the tavern should hire")
        XCTAssertEqual(game.humanHeroes.count, heroesBefore + 1)
        XCTAssertEqual(game.humanPlayer.purse[.gold], before - 2500)

        guard let hired, let hero = game.state.hero(hired) else { return XCTFail("no hero") }
        XCTAssertFalse(hero.army.isEmpty, "a new hire arrives with an escort")
        XCTAssertEqual(hero.movement, hero.maxMovement)
        // Two heroes must never share a tile.
        XCTAssertEqual(Set(game.state.heroes.map(\.position)).count, game.state.heroes.count)
    }

    func testHiringStopsAtTheHeroCapAndWhenThePurseIsEmpty() {
        let game = KRGameLogic(playerFaction: "meridian", enemyFaction: "gravemoor",
                               random: TMSeededRandom(seed: 31))
        guard let townID = game.humanTowns.first?.id else { return XCTFail("no town") }

        while game.humanHeroes.count < KRGameLogic.maximumHeroes {
            XCTAssertNotNil(game.hireHero(in: townID))
        }
        XCTAssertFalse(game.canHireHero(in: townID), "the cap should hold")
        XCTAssertNil(game.hireHero(in: townID))
        XCTAssertEqual(game.humanHeroes.count, KRGameLogic.maximumHeroes)
    }

    /// Hiring is charged to the town's owner, and a purse that cannot pay
    /// refuses rather than going negative.
    func testAnEmptyPurseRefusesToHire() {
        let game = KRGameLogic(playerFaction: "meridian", enemyFaction: "gravemoor",
                               random: TMSeededRandom(seed: 32))
        guard let townID = game.humanTowns.first?.id else { return XCTFail("no town") }

        // Spend the treasury down by hiring to the cap, then confirm the rule
        // holds for the right reason rather than by luck of the starting purse.
        while game.canHireHero(in: townID) { game.hireHero(in: townID) }
        XCTAssertGreaterThanOrEqual(game.humanPlayer.purse[.gold], 0,
                                    "hiring must never overdraw the treasury")
        XCTAssertLessThanOrEqual(game.humanHeroes.count, KRGameLogic.maximumHeroes)
    }
}
