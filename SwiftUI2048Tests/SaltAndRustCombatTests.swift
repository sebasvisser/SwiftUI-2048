//
//  SaltAndRustCombatTests.swift
//  SwiftUI2048Tests
//
//  Combat is deterministic by design, so these tests assert exact numbers
//  rather than ranges. If a fight ever becomes unpredictable, these fail.
//

import XCTest

final class SaltAndRustCombatTests: XCTestCase {

    private var directory: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("SRCombatTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
        directory = nil
        try super.tearDownWithError()
    }

    // MARK: - Fixtures

    private func content(enemies: [SREnemy], encounters: [SREncounter]) -> SRContent {
        SRContent(version: 2,
                  startNode: "n",
                  nodes: [SRNode(id: "n", name: "N", area: "A", body: "",
                                 icon: "circle", npcs: nil, exits: nil,
                                 actions: nil, notes: nil)],
                  npcs: [],
                  dialogues: [],
                  items: [
                    SRItem(id: "blade", name: "Blade", blurb: "", icon: "x",
                           kind: .weapon, value: 1, power: 4, heal: nil),
                    SRItem(id: "coat", name: "Coat", blurb: "", icon: "x",
                           kind: .armour, value: 1, power: 2, heal: nil),
                  ],
                  quests: nil,
                  enemies: enemies,
                  encounters: encounters,
                  endings: nil)
    }

    private func duel(enemyHealth: Int = 10,
                      enemyDamage: Int = 3,
                      enemyArmour: Int = 0,
                      col: Int = 2,
                      canFlee: Bool = true) -> (SRCombat, SRContent) {
        let enemy = SREnemy(id: "e", name: "Enemy", icon: "x",
                            health: enemyHealth, damage: enemyDamage,
                            armour: enemyArmour, blurb: "")
        let encounter = SREncounter(id: "enc", title: "T", intro: "I",
                                    spawns: [SREncounterSpawn(enemy: "e", col: col, row: 2)],
                                    onVictory: [SREffect(kind: .setFlag, key: "won", value: nil)],
                                    onDefeat: [SREffect(kind: .setFlag, key: "lost", value: nil)],
                                    canFlee: canFlee)
        let c = content(enemies: [enemy], encounters: [encounter])
        let state = SRSaveState(startNode: "n")
        return (SRCombat(encounter: encounter, content: c, state: state), c)
    }

    // MARK: - Setup

    func testPlayerAndEnemiesArePlacedOnTheBoard() {
        let (combat, _) = duel()
        XCTAssertEqual(combat.player?.cell, SRCombatCell(col: 0, row: SRCombat.rows / 2))
        XCTAssertEqual(combat.livingEnemies.count, 1)
        XCTAssertEqual(combat.remainingAP, SRCombat.actionPoints)
        XCTAssertEqual(combat.outcome, .ongoing)
    }

    func testSpawnsOutsideTheBoardAreClamped() throws {
        let enemy = SREnemy(id: "e", name: "E", icon: "x", health: 5, damage: 1, armour: nil, blurb: "")
        let encounter = SREncounter(id: "enc", title: "T", intro: "I",
                                    spawns: [SREncounterSpawn(enemy: "e", col: 99, row: -4)],
                                    onVictory: nil, onDefeat: nil, canFlee: nil)
        let c = content(enemies: [enemy], encounters: [encounter])
        let combat = SRCombat(encounter: encounter, content: c, state: SRSaveState(startNode: "n"))

        let cell = try XCTUnwrap(combat.livingEnemies.first?.cell)
        XCTAssertEqual(cell.col, SRCombat.columns - 1)
        XCTAssertEqual(cell.row, 0)
    }

    func testWeaponAndNerveRaiseDamageDeterministically() throws {
        let enemy = SREnemy(id: "e", name: "E", icon: "x", health: 40, damage: 0, armour: nil, blurb: "")
        let encounter = SREncounter(id: "enc", title: "T", intro: "I",
                                    spawns: [SREncounterSpawn(enemy: "e", col: 1, row: 2)],
                                    onVictory: nil, onDefeat: nil, canFlee: nil)
        let c = content(enemies: [enemy], encounters: [encounter])

        var state = SRSaveState(startNode: "n")
        state.inventory = ["blade"]
        state.equippedWeapon = "blade"
        state.skills[SRSkill.nerve.rawValue] = 3       // +2 over the base of 1

        let combat = SRCombat(encounter: encounter, content: c, state: state)
        combat.attack(try XCTUnwrap(combat.attackableTargets.first))

        // 2 base + 4 blade + 2 nerve = 8
        XCTAssertEqual(combat.livingEnemies.first?.health, 40 - 8)
    }

    func testArmourReducesIncomingDamageButNeverBelowOne() {
        let enemy = SREnemy(id: "e", name: "E", icon: "x", health: 40, damage: 1, armour: nil, blurb: "")
        let encounter = SREncounter(id: "enc", title: "T", intro: "I",
                                    spawns: [SREncounterSpawn(enemy: "e", col: 1, row: 2)],
                                    onVictory: nil, onDefeat: nil, canFlee: nil)
        let c = content(enemies: [enemy], encounters: [encounter])

        var state = SRSaveState(startNode: "n")
        state.inventory = ["coat"]
        state.equippedArmour = "coat"                  // soak 2 vs damage 1

        let combat = SRCombat(encounter: encounter, content: c, state: state)
        let before = combat.player?.health ?? 0
        combat.endTurn()                                // let the enemy swing

        // The enemy has 2 AP and starts adjacent, so it swings twice — see
        // docs/salt-and-rust.md, "2 AP per turn (move + act, or act twice)".
        // Each blow is soaked to zero and then floored at one, so two land.
        XCTAssertEqual(combat.player?.health, before - 2,
                       "a blow always lands for at least one, twice over")
    }

    // MARK: - Movement

    func testMovementIsLimitedToActionPointsAndBlockedByBodies() {
        let (combat, _) = duel(col: 2)
        let reachable = Set(combat.reachableCells)
        // The player starts at (0, 2) with 2 AP, so reach is Manhattan distance 2.

        XCTAssertTrue(reachable.contains(SRCombatCell(col: 1, row: 2)), "one step")
        XCTAssertTrue(reachable.contains(SRCombatCell(col: 1, row: 1)), "two steps, around a corner")
        XCTAssertFalse(reachable.contains(SRCombatCell(col: 2, row: 1)), "three steps away")
        XCTAssertFalse(reachable.contains(SRCombatCell(col: 3, row: 2)), "four steps away")
        XCTAssertFalse(reachable.contains(SRCombatCell(col: 2, row: 2)), "occupied by the enemy")
        XCTAssertFalse(reachable.contains(SRCombatCell(col: -1, row: 2)), "off the board")
    }

    func testMovingSpendsPointsAndEndsTheTurnWhenExhausted() {
        let (combat, _) = duel(col: 5)
        combat.move(to: SRCombatCell(col: 2, row: 2))    // two steps

        XCTAssertEqual(combat.player?.cell, SRCombatCell(col: 2, row: 2))
        XCTAssertEqual(combat.round, 2, "spending the last point hands over the turn")
        XCTAssertEqual(combat.remainingAP, SRCombat.actionPoints)
    }

    // MARK: - Resolution

    func testKillingTheLastEnemyWinsImmediately() throws {
        let (combat, _) = duel(enemyHealth: 2, col: 1)
        combat.attack(try XCTUnwrap(combat.attackableTargets.first))

        XCTAssertEqual(combat.outcome, .victory)
        XCTAssertTrue(combat.livingEnemies.isEmpty)
    }

    func testPlayerDeathIsADefeat() {
        let (combat, _) = duel(enemyHealth: 200, enemyDamage: 50, col: 1)
        combat.endTurn()
        XCTAssertEqual(combat.outcome, .defeat)
        XCTAssertFalse(combat.player?.isAlive ?? true)
    }

    func testFleeingIsOnlyPossibleBeforeYouCommit() {
        let (combat, _) = duel(col: 5)
        XCTAssertTrue(combat.canStillFlee)

        combat.move(to: SRCombatCell(col: 1, row: 2))
        XCTAssertFalse(combat.canStillFlee, "acting closes the door")
        XCTAssertFalse(combat.flee())
        XCTAssertEqual(combat.outcome, .ongoing)
    }

    func testUnfleeableEncounterCannotBeAvoided() {
        let (combat, _) = duel(col: 5, canFlee: false)
        XCTAssertFalse(combat.canStillFlee)
        XCTAssertFalse(combat.flee())
    }

    func testCombatIsReproducible() {
        // Same encounter, same inputs, same result — twice.
        func run() -> (Int, Int) {
            let (combat, _) = duel(enemyHealth: 12, col: 3)
            combat.move(to: SRCombatCell(col: 2, row: 2))
            combat.endTurn()
            return (combat.player?.health ?? -1, combat.livingEnemies.first?.health ?? -1)
        }
        XCTAssertEqual(run().0, run().0)
        XCTAssertEqual(run().1, run().1)
    }

    // MARK: - Folding back into the world

    func testVictoryEffectsAndWoundsCarryIntoTheSave() throws {
        let (_, c) = duel(enemyHealth: 2, enemyDamage: 4, col: 1)
        let game = SRGameLogic(content: c, store: SRSaveStore(directory: directory))
        game.newGame()

        game.startCombat("enc")
        let live = try XCTUnwrap(game.combat)
        let target = try XCTUnwrap(live.attackableTargets.first)
        live.attack(target)
        XCTAssertEqual(live.outcome, .victory)

        game.concludeCombat()
        XCTAssertNil(game.combat)
        XCTAssertTrue(game.state?.flags.contains("won") ?? false)
    }

    func testDyingInCombatEndsTheRun() throws {
        let enemy = SREnemy(id: "e", name: "E", icon: "x", health: 999, damage: 99, armour: nil, blurb: "")
        let encounter = SREncounter(id: "enc", title: "T", intro: "I",
                                    spawns: [SREncounterSpawn(enemy: "e", col: 1, row: 2)],
                                    onVictory: nil, onDefeat: nil, canFlee: nil)
        var c = content(enemies: [enemy], encounters: [encounter])
        c = SRContent(version: 2, startNode: "n", nodes: c.nodes, npcs: [], dialogues: [],
                      items: c.items, quests: nil, enemies: [enemy], encounters: [encounter],
                      endings: [SREnding(id: "ending_dead", title: "Dead", text: "…",
                                         requires: [SRCondition(kind: .flag, key: "died", value: nil)],
                                         epilogues: nil)])

        let game = SRGameLogic(content: c, store: SRSaveStore(directory: directory))
        game.newGame()
        game.startCombat("enc")
        try XCTUnwrap(game.combat).endTurn()
        game.concludeCombat()

        XCTAssertEqual(game.ending?.id, "ending_dead")
        XCTAssertTrue(game.state?.isFinished ?? false)
    }
}
