//
//  SaltAndRustTests.swift
//  SwiftUI2048Tests
//
//  Salt and Rust — the spine: save round-trip and schema versioning, condition
//  evaluation, effect application, and the shipped content's integrity.
//

import XCTest

final class SaltAndRustTests: XCTestCase {

    private var directory: URL!

    override func setUpWithError() throws {
        try super.setUpWithError()
        directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("SaltAndRustTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: directory)
        directory = nil
        try super.tearDownWithError()
    }

    private func makeStore() -> SRSaveStore {
        SRSaveStore(directory: directory)
    }

    // MARK: - Save / load

    func testNoSaveInitially() {
        let store = makeStore()
        XCTAssertFalse(store.hasSave)
        XCTAssertEqual(store.load(), .empty)
    }

    func testSaveRoundTripIsLossless() {
        let store = makeStore()
        var state = SRSaveState(startNode: "harbour")
        state.apply([
            SREffect(kind: .setFlag, key: "knows_cistern", value: nil),
            SREffect(kind: .giveItem, key: "brass_key", value: nil),
            SREffect(kind: .skillUp, key: SRSkill.craft.rawValue, value: 2),
            SREffect(kind: .damage, key: "", value: 3),
            SREffect(kind: .advanceDay, key: "", value: 4),
        ])

        store.save(state)
        XCTAssertTrue(store.hasSave)

        guard case .loaded(let restored) = store.load() else {
            return XCTFail("expected a loaded save")
        }
        XCTAssertEqual(restored, state, "a reloaded run must be identical")
        XCTAssertTrue(restored.flags.contains("knows_cistern"))
        XCTAssertEqual(restored.skill(.craft), 3)
        XCTAssertEqual(restored.day, 5)
        XCTAssertEqual(restored.cistern, SRSaveState.startingCistern - 4)
    }

    func testSaveFromAnOlderSchemaIsRefusedRatherThanTrusted() throws {
        let store = makeStore()
        var state = SRSaveState(startNode: "harbour")
        state.version = SRSaveState.currentVersion - 1
        store.save(state)

        XCTAssertEqual(store.load(), .incompatible,
                       "a save we no longer understand must not be half-read")
    }

    func testCorruptSaveIsReportedNotCrashed() throws {
        let store = makeStore()
        try Data("this is not json".utf8)
            .write(to: directory.appendingPathComponent("save.json"))

        XCTAssertEqual(store.load(), .corrupt)
    }

    func testDeleteRemovesTheRun() {
        let store = makeStore()
        store.save(SRSaveState(startNode: "harbour"))
        store.delete()
        XCTAssertFalse(store.hasSave)
        XCTAssertEqual(store.load(), .empty)
    }

    // MARK: - Conditions

    func testFlagConditions() {
        var state = SRSaveState(startNode: "harbour")
        let needsFlag = SRCondition(kind: .flag, key: "knows_cistern", value: nil)
        let needsAbsence = SRCondition(kind: .notFlag, key: "knows_cistern", value: nil)

        XCTAssertFalse(state.satisfies(needsFlag))
        XCTAssertTrue(state.satisfies(needsAbsence))

        state.apply(SREffect(kind: .setFlag, key: "knows_cistern", value: nil))

        XCTAssertTrue(state.satisfies(needsFlag))
        XCTAssertFalse(state.satisfies(needsAbsence))
    }

    func testSkillCheckIsDeterministicAndInclusive() {
        var state = SRSaveState(startNode: "harbour")
        let needsLore2 = SRCondition(kind: .skill, key: SRSkill.lore.rawValue, value: 2)

        XCTAssertFalse(state.satisfies(needsLore2), "starts at 1")

        state.spendPoint(on: .lore)

        XCTAssertTrue(state.satisfies(needsLore2), "a check passes at exactly the threshold")
        // Same inputs, same answer, every time — no dice anywhere.
        XCTAssertTrue(state.satisfies(needsLore2))
    }

    func testUnknownSkillKeyFailsClosed() {
        let state = SRSaveState(startNode: "harbour")
        let nonsense = SRCondition(kind: .skill, key: "charisma", value: 1)
        XCTAssertFalse(state.satisfies(nonsense))
    }

    func testItemConditions() {
        var state = SRSaveState(startNode: "harbour")
        let needsKey = SRCondition(kind: .item, key: "brass_key", value: nil)
        let needsNoKey = SRCondition(kind: .notItem, key: "brass_key", value: nil)

        XCTAssertFalse(state.satisfies(needsKey))
        XCTAssertTrue(state.satisfies(needsNoKey))

        state.apply(SREffect(kind: .giveItem, key: "brass_key", value: nil))
        XCTAssertTrue(state.satisfies(needsKey))

        state.apply(SREffect(kind: .takeItem, key: "brass_key", value: nil))
        XCTAssertFalse(state.satisfies(needsKey))
    }

    func testAllConditionsMustHold() {
        var state = SRSaveState(startNode: "harbour")
        state.apply(SREffect(kind: .setFlag, key: "a", value: nil))

        let both = [
            SRCondition(kind: .flag, key: "a", value: nil),
            SRCondition(kind: .flag, key: "b", value: nil),
        ]
        XCTAssertFalse(state.satisfies(both))

        state.apply(SREffect(kind: .setFlag, key: "b", value: nil))
        XCTAssertTrue(state.satisfies(both))
    }

    // MARK: - Effects

    func testSkillsAreCappedAndItemsNotDuplicated() {
        var state = SRSaveState(startNode: "harbour")
        state.apply(SREffect(kind: .skillUp, key: SRSkill.nerve.rawValue, value: 99))
        XCTAssertEqual(state.skill(.nerve), SRSaveState.maxSkill)

        state.apply(SREffect(kind: .giveItem, key: "rope", value: nil))
        state.apply(SREffect(kind: .giveItem, key: "rope", value: nil))
        XCTAssertEqual(state.inventory.filter { $0 == "rope" }.count, 1)
    }

    func testHealthClampsAtBothEnds() {
        var state = SRSaveState(startNode: "harbour")
        state.apply(SREffect(kind: .heal, key: "", value: 50))
        XCTAssertEqual(state.health, state.maxHealth, "healing cannot exceed the maximum")

        state.apply(SREffect(kind: .damage, key: "", value: 999))
        XCTAssertEqual(state.health, 0)
        XCTAssertTrue(state.isDead)
    }

    func testCisternNeverGoesNegative() {
        var state = SRSaveState(startNode: "harbour")
        state.advanceDays(SRSaveState.startingCistern + 25)
        XCTAssertEqual(state.cistern, 0)
        XCTAssertGreaterThan(state.day, SRSaveState.startingCistern)
    }

    func testSpendingPointsIsBounded() {
        var state = SRSaveState(startNode: "harbour")
        let budget = state.unspentPoints

        for _ in 0..<(budget + 5) {
            state.spendPoint(on: .tongue)
        }

        XCTAssertEqual(state.unspentPoints, 0)
        XCTAssertEqual(state.skill(.tongue), 1 + budget, "cannot spend points you do not have")
    }

    // MARK: - Shipped content integrity

    private func loadShippedContent() throws -> SRContent {
        let bundle = Bundle(for: type(of: self))
        let url = try XCTUnwrap(
            bundle.url(forResource: "salt_and_rust_content", withExtension: "json"),
            "content.json must be a member of the test target's resources"
        )
        return try SRContentLoader.load(contentsOf: url)
    }

    func testShippedContentDecodes() throws {
        let content = try loadShippedContent()
        XCTAssertEqual(content.version, 1)
        XCTAssertFalse(content.nodes.isEmpty)
        XCTAssertNotNil(content.node(content.startNode), "the start node must exist")
    }

    func testEveryExitPointsAtARealNode() throws {
        let content = try loadShippedContent()
        for node in content.nodes {
            for exit in node.allExits {
                XCTAssertNotNil(content.node(exit.to),
                                "\(node.id) exits to missing node \(exit.to)")
            }
        }
    }

    func testEveryNPCAndDialogueResolves() throws {
        let content = try loadShippedContent()
        for node in content.nodes {
            for npcID in node.npcIDs {
                XCTAssertNotNil(content.npc(npcID), "\(node.id) hosts missing NPC \(npcID)")
            }
        }
        for npc in content.npcs {
            XCTAssertNotNil(content.dialogue(npc.dialogue),
                            "\(npc.id) points at missing dialogue \(npc.dialogue)")
        }
    }

    func testEveryDialogueBranchLandsSomewhere() throws {
        let content = try loadShippedContent()
        for dialogue in content.dialogues {
            XCTAssertNotNil(dialogue.line(dialogue.entry),
                            "\(dialogue.id) has no entry line")
            for line in dialogue.lines {
                for option in line.options {
                    guard let next = option.next else { continue }  // nil ends the talk
                    XCTAssertNotNil(dialogue.line(next),
                                    "\(dialogue.id).\(line.id) → missing line \(next)")
                }
            }
        }
    }

    func testSkillRequirementsNameRealSkills() throws {
        let content = try loadShippedContent()
        for dialogue in content.dialogues {
            for line in dialogue.lines {
                for option in line.options {
                    for requirement in option.requirements where requirement.kind == .skill {
                        XCTAssertNotNil(SRSkill(rawValue: requirement.key),
                                        "\(dialogue.id).\(line.id) checks unknown skill '\(requirement.key)'")
                        XCTAssertNotNil(requirement.label)
                    }
                }
            }
        }
    }

    /// The map opens through knowledge: the cistern must be unreachable until
    /// somebody tells you about it.
    func testCisternIsGatedUntilLearnedThenReachable() throws {
        let content = try loadShippedContent()
        let harbour = try XCTUnwrap(content.node("harbour"))
        let gated = try XCTUnwrap(harbour.allExits.first { $0.to == "cistern" })

        var state = SRSaveState(startNode: "harbour")
        XCTAssertFalse(state.satisfies(gated.requirements), "hidden before you know")

        state.apply(SREffect(kind: .setFlag, key: "knows_cistern", value: nil))
        XCTAssertTrue(state.satisfies(gated.requirements), "revealed once you know")
    }

    // MARK: - Runtime

    func testTravelCostsADayAndPersists() throws {
        let content = try loadShippedContent()
        let store = makeStore()
        let game = SRGameLogic(content: content, store: store)

        game.newGame()
        XCTAssertEqual(game.currentNode?.id, content.startNode)
        let startingDay = try XCTUnwrap(game.state?.day)

        game.travel(to: "square")

        XCTAssertEqual(game.currentNode?.id, "square")
        XCTAssertEqual(game.state?.day, startingDay + 1)

        // A fresh runtime over the same store resumes exactly where we left off.
        let resumed = SRGameLogic(content: content, store: store)
        XCTAssertTrue(resumed.continueGame())
        XCTAssertEqual(resumed.currentNode?.id, "square")
    }

    func testTravelToAnUnknownNodeIsIgnored() throws {
        let content = try loadShippedContent()
        let game = SRGameLogic(content: content, store: makeStore())
        game.newGame()

        game.travel(to: "atlantis")

        XCTAssertEqual(game.currentNode?.id, content.startNode)
    }

    func testLockedOptionsArePresentedButNotSelectable() throws {
        let content = try loadShippedContent()
        let game = SRGameLogic(content: content, store: makeStore())
        game.newGame()

        let zoe = try XCTUnwrap(content.npc("zoe"))
        game.talk(to: zoe)

        let locked = game.presentedOptions.filter { !$0.isAvailable }
        XCTAssertFalse(locked.isEmpty, "the LORE line should be visible but locked at LORE 1")
        XCTAssertNotNil(locked.first?.requirementLabel, "a locked option must say what it wants")

        let before = game.currentLine?.id
        game.choose(try XCTUnwrap(locked.first))
        XCTAssertEqual(game.currentLine?.id, before, "choosing a locked option does nothing")
    }

    func testRaisingASkillUnlocksThePreviouslyLockedLine() throws {
        let content = try loadShippedContent()
        let game = SRGameLogic(content: content, store: makeStore())
        game.newGame()
        game.spendPoint(on: .lore)   // LORE 1 -> 2

        game.talk(to: try XCTUnwrap(content.npc("zoe")))

        let loreOption = try XCTUnwrap(game.presentedOptions.first { $0.id == "lore_taste" })
        XCTAssertTrue(loreOption.isAvailable, "LORE 2 opens the line that LORE 1 could not")

        game.choose(loreOption)
        XCTAssertTrue(game.state?.flags.contains("suspects_seawater") ?? false)
    }

    func testConversationAppliesEffectsAndEnds() throws {
        let content = try loadShippedContent()
        let game = SRGameLogic(content: content, store: makeStore())
        game.newGame()

        game.talk(to: try XCTUnwrap(content.npc("zoe")))
        XCTAssertTrue(game.isInConversation)

        // "Tell me about the water." -> "Show me where." sets the map flag.
        game.choose(try XCTUnwrap(game.presentedOptions.first { $0.id == "water" }))
        game.choose(try XCTUnwrap(game.presentedOptions.first { $0.id == "learn_cistern" }))
        XCTAssertTrue(game.state?.flags.contains("knows_cistern") ?? false)

        // The last line's options end the talk.
        game.choose(try XCTUnwrap(game.presentedOptions.first { $0.id == "promise" }))
        XCTAssertFalse(game.isInConversation)
        XCTAssertTrue(game.state?.flags.contains("promised_zoe") ?? false)

        // And the new node is now on the map.
        XCTAssertTrue(game.availableExits.contains { $0.to == "cistern" })
    }
}
