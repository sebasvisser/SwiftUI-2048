//
//  DataWarsTests.swift
//  SwiftUI2048Tests
//
//  Data Wars had no tests at all — it was not even in the test target — and it
//  shipped without saving. A run is thirty in-game days held entirely in the
//  view's `@State`, so walking back to the library threw the whole thing away
//  and only a high score survived, and only if you had reached the end.
//
//  These pin the save down: that a run in progress is written, that it comes
//  back as it was, that finishing clears it, and that starting over does not
//  quietly resurrect the old one.
//

import XCTest

final class DataWarsTests: XCTestCase {

    /// Each test gets its own directory, so nothing here can disturb a real
    /// save or another test.
    private var directory: URL!
    private var store: DataWarsSaveStore!

    override func setUp() {
        super.setUp()
        directory = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("DataWarsTests-\(UUID().uuidString)")
        store = DataWarsSaveStore(directory: directory)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
        super.tearDown()
    }

    // MARK: - The save

    func testANewGameIsWrittenStraightAway() {
        let game = DataWarsGameLogic(store: store)
        XCTAssertFalse(game.hasSavedRun, "nothing has been played yet")

        game.newGame()
        XCTAssertTrue(game.hasSavedRun, "a run in progress must survive leaving the screen")
    }

    /// The failure this game actually shipped with: play, walk away, come back
    /// to nothing.
    func testARunInProgressComesBackAsItWas() {
        let game = DataWarsGameLogic(store: store)
        game.newGame()

        // Do something that moves money and stock about.
        let asset = DataAsset.allCases[0]
        let affordable = game.maxBuyable(asset: asset)
        if affordable > 0 { XCTAssertTrue(game.buy(asset: asset, quantity: min(2, affordable))) }
        travel(game, to: .finance)
        XCTAssertGreaterThan(game.day, 1, "travelling should have cost a day")
        let deposit = min(100, game.cash)
        XCTAssertGreaterThan(deposit, 0, "an auditor left nothing to bank")
        XCTAssertTrue(game.depositToBank(amount: deposit))

        let day = game.day
        let cash = game.cash
        let bank = game.bank
        let debt = game.debt
        let inventory = game.inventory
        let prices = game.currentPrices
        let location = game.currentLocation

        // A new object, as though the view had been thrown away and rebuilt.
        let resumed = DataWarsGameLogic(store: store)
        XCTAssertTrue(resumed.hasSavedRun)
        XCTAssertTrue(resumed.resumeSavedRun())

        XCTAssertEqual(resumed.day, day)
        XCTAssertEqual(resumed.cash, cash)
        XCTAssertEqual(resumed.bank, bank)
        XCTAssertEqual(resumed.debt, debt)
        XCTAssertEqual(resumed.inventory, inventory, "stock must come back too")
        XCTAssertEqual(resumed.currentPrices, prices, "and the market you were trading in")
        XCTAssertEqual(resumed.currentLocation, location)
        XCTAssertEqual(resumed.gameState, .playing, "a resumed run is playable, not a menu")
    }

    /// Travel, clearing whatever the journey throws up, and arrive playing.
    ///
    /// Two things happen at random on a trip — an auditor stops you on the way,
    /// and a market headline greets you on arrival — because Data Wars predates
    /// the injected-randomness rule. Both leave `gameState` somewhere that
    /// refuses trades, so a test that ignored them would fail perhaps one run in
    /// three, and a test that skipped on them would cover travel and banking
    /// almost never. Complying always ends an encounter and completes the
    /// journey; dismissing is all a headline ever needs.
    private func travel(_ game: DataWarsGameLogic, to destination: Location) {
        game.travel(to: destination)
        if case .encounter = game.gameState {
            game.handleAuditorAction(.comply)
            game.dismissAuditorOutcome()
        }
        if case .event = game.gameState { game.dismissEvent() }
        XCTAssertEqual(game.gameState, .playing, "the journey should end back in play")
    }

    /// Every kind of move must be written, not just the ones somebody
    /// remembered to add a save call to.
    ///
    /// Each action is asserted to have actually happened. The first draft of
    /// this test discarded the return values, and one of the actions was being
    /// refused — banking only works at the finance district — so the test was
    /// checking that nothing had changed, and passing.
    func testEveryKindOfMoveIsPersisted() throws {
        let game = DataWarsGameLogic(store: store)
        game.newGame()

        // Buying: allowed anywhere there is a market.
        let asset = DataAsset.allCases[0]
        try XCTSkipIf(game.maxBuyable(asset: asset) < 1, "opening prices left nothing affordable")
        XCTAssertTrue(game.buy(asset: asset, quantity: 1))
        XCTAssertEqual(store.load()?.inventory, game.inventory, "buying was not written")
        XCTAssertEqual(store.load()?.cash, game.cash, "the spend was not written")

        // Travelling: costs a day and moves us.
        let elsewhere = Location.allCases.first { $0 != game.currentLocation }!
        travel(game, to: elsewhere)
        XCTAssertEqual(game.currentLocation, elsewhere)
        XCTAssertEqual(store.load()?.day, game.day, "the new day was not written")
        XCTAssertEqual(store.load()?.currentLocation, elsewhere, "the move was not written")

        // Banking: only at the finance district, so go there first.
        if game.currentLocation != .finance {
            travel(game, to: .finance)
        }
        XCTAssertEqual(game.currentLocation, .finance)
        let deposit = min(100, game.cash)
        XCTAssertGreaterThan(deposit, 0, "nothing left to bank")
        XCTAssertTrue(game.depositToBank(amount: deposit), "banking at the bank should work")
        XCTAssertEqual(game.bank, deposit)
        XCTAssertEqual(store.load()?.bank, deposit, "banking was not written")
    }

    func testStartingOverDoesNotResurrectTheOldRun() throws {
        let game = DataWarsGameLogic(store: store)
        game.newGame()

        let asset = DataAsset.allCases[0]
        try XCTSkipIf(game.maxBuyable(asset: asset) < 1, "opening prices left nothing affordable")
        XCTAssertTrue(game.buy(asset: asset, quantity: 1))
        XCTAssertEqual(store.load()?.inventory[asset], 1)

        game.discardSavedRun()
        XCTAssertFalse(game.hasSavedRun)
        game.newGame()
        XCTAssertEqual(store.load()?.inventory, [:],
                       "the fresh run must not inherit the old stock")
    }

    /// Getting past an auditor must put the player back in the game.
    ///
    /// Complying, outrunning and winning a fight all funnel through
    /// `completeTravel`, which used to set `gameState` only when a market
    /// headline happened to fire alongside. The other four arrivals in five
    /// left it on `.encounter`, and the overlay — which tracks nothing but its
    /// own `showingOutcome` flag — served the same auditor up again to be paid
    /// off, and again, with no way back to the board.
    ///
    /// Auditors turn up on about one trip in seven and cannot be asked for, so
    /// the test takes trip after trip until it has met a few.
    func testGettingPastAnAuditorReturnsToTheGame() {
        var auditorsMet = 0
        for _ in 0..<300 where auditorsMet < 5 {
            let game = DataWarsGameLogic(store: store)
            game.newGame()
            let elsewhere = Location.allCases.first { $0 != game.currentLocation }!
            game.travel(to: elsewhere)
            guard case .encounter = game.gameState else { continue }
            auditorsMet += 1

            game.handleAuditorAction(.comply)
            XCTAssertNotNil(game.lastAuditorOutcome,
                            "the player should be told what complying cost")
            if case .encounter = game.gameState {} else {
                XCTFail("the outcome should be read before the game moves on")
            }

            game.dismissAuditorOutcome()

            if case .encounter = game.gameState {
                XCTFail("dismissing left the same auditor on screen; the run is stuck")
            }
            XCTAssertEqual(game.currentLocation, elsewhere,
                           "the journey should still finish")
            XCTAssertEqual(game.day, 2, "and still cost its day")
        }
        XCTAssertGreaterThan(auditorsMet, 0,
                             "300 trips without one auditor — something stopped generating them")
    }

    /// After every action, what is on disk is the run.
    ///
    /// This earns its own test because the observers that do the writing are
    /// easy to lose quietly: four of them were once pasted into the trailing
    /// comments of the properties they were meant to watch, where they read as
    /// code and compiled as nothing. Every action that moved stock or the
    /// calendar still saved — those observers were intact, and they write the
    /// whole run — so the gap only showed on an action that moves nothing else.
    /// Paying debt is one: cash and debt, and not another field.
    func testWhatIsOnDiskIsTheRunAfterEveryAction() {
        let game = DataWarsGameLogic(store: store)
        game.newGame()

        func assertSaved(_ what: String, file: StaticString = #filePath, line: UInt = #line) {
            guard let save = store.load() else {
                return XCTFail("nothing was written after \(what)", file: file, line: line)
            }
            XCTAssertEqual(save.day, game.day, "day after \(what)", file: file, line: line)
            XCTAssertEqual(save.cash, game.cash, "cash after \(what)", file: file, line: line)
            XCTAssertEqual(save.debt, game.debt, "debt after \(what)", file: file, line: line)
            XCTAssertEqual(save.bank, game.bank, "bank after \(what)", file: file, line: line)
            XCTAssertEqual(save.health, game.health, "health after \(what)", file: file, line: line)
            XCTAssertEqual(save.storageCapacity, game.storageCapacity,
                           "storage after \(what)", file: file, line: line)
            XCTAssertEqual(save.encryptionLevel, game.encryptionLevel,
                           "encryption after \(what)", file: file, line: line)
            XCTAssertEqual(save.currentLocation, game.currentLocation,
                           "location after \(what)", file: file, line: line)
            XCTAssertEqual(save.inventory, game.inventory,
                           "stock after \(what)", file: file, line: line)
            XCTAssertEqual(save.currentPrices, game.currentPrices,
                           "prices after \(what)", file: file, line: line)
        }

        assertSaved("starting a game")

        let asset = DataAsset.allCases[0]
        if game.maxBuyable(asset: asset) > 0 {
            XCTAssertTrue(game.buy(asset: asset, quantity: 1))
            assertSaved("buying")
            XCTAssertTrue(game.sell(asset: asset, quantity: 1))
            assertSaved("selling")
        }

        // Cash and debt, and nothing else — the case the lost observers hid.
        travel(game, to: .government)
        assertSaved("travelling")
        let repayment = min(500, game.cash, game.debt)
        XCTAssertGreaterThan(repayment, 0)
        XCTAssertTrue(game.payDebt(amount: repayment))
        assertSaved("paying debt")

        // Cash and bank, likewise.
        travel(game, to: .finance)
        let deposit = min(100, game.cash)
        XCTAssertGreaterThan(deposit, 0)
        XCTAssertTrue(game.depositToBank(amount: deposit))
        assertSaved("banking")
        XCTAssertTrue(game.withdrawFromBank(amount: deposit))
        assertSaved("withdrawing")
    }

    /// The route to the crash, pinned.
    ///
    /// `PayDebtServiceView` drew its slider over `0...min(cash, debt)`, and
    /// SwiftUI asserts rather than tolerating an empty range — the trap sits in
    /// `Normalizing.init(min:max:stride:)`, so nothing in this project appeared
    /// in the crash beyond the line that built the slider.
    ///
    /// It takes two moves from the opening position. The debt is far larger
    /// than the cash, so paying what you can afford spends the lot, and the
    /// sheet is still open when the bounds collapse to `0...0`.
    ///
    /// The view no longer asks for a range it cannot have, but the state is
    /// ordinary and stays reachable, so it is worth a test of its own.
    func testPayingEverythingYouHaveLeavesNothingToPayWith() {
        let game = DataWarsGameLogic(store: store)
        game.newGame()
        XCTAssertLessThan(game.cash, game.debt,
                          "the opening position is meant to be underwater")

        travel(game, to: .government)
        let everything = min(game.cash, game.debt)
        if everything > 0 {
            XCTAssertTrue(game.payDebt(amount: everything))
        }

        XCTAssertEqual(game.cash, 0, "every dollar went on the debt")
        XCTAssertGreaterThan(game.debt, 0, "and there is still debt outstanding")
        XCTAssertEqual(min(game.cash, game.debt), 0,
                       "which is the slider's lower and upper bound both")
    }

    // MARK: - The store

    func testAnAbsentOrUnreadableSaveIsSimplyNoSave() {
        XCTAssertNil(store.load(), "nothing written yet")

        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? Data("not json".utf8).write(to: directory.appendingPathComponent("data_wars_save.json"))
        XCTAssertNil(store.load(), "rubbish on disk is no save, never a crash")
    }

    /// A save from an older shape is discarded rather than half-decoded.
    func testASaveFromAnOlderShapeIsDiscarded() throws {
        var save = DataWarsSave(day: 4, cash: 1, debt: 2, bank: 3, health: 4,
                                storageCapacity: 5, encryptionLevel: 0,
                                currentLocation: .startup, inventory: [:], currentPrices: [:])
        save.version = DataWarsSave.currentVersion + 1
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try JSONEncoder().encode(save)
            .write(to: directory.appendingPathComponent("data_wars_save.json"))

        XCTAssertNil(store.load(), "a newer shape must not be guessed at")
    }

    func testTheSaveSurvivesARoundTripThroughDisk() throws {
        let save = DataWarsSave(day: 12, cash: 3400, debt: 900, bank: 250, health: 80,
                                storageCapacity: 150, encryptionLevel: 2,
                                currentLocation: Location.allCases[1],
                                inventory: [DataAsset.allCases[0]: 7],
                                currentPrices: [DataAsset.allCases[0]: 1234])
        store.write(save)
        XCTAssertEqual(store.load(), save)
    }

    func testClearingRemovesTheSave() {
        let game = DataWarsGameLogic(store: store)
        game.newGame()
        XCTAssertTrue(game.hasSavedRun)
        game.discardSavedRun()
        XCTAssertFalse(game.hasSavedRun)
        XCTAssertNil(store.load())
    }
}
