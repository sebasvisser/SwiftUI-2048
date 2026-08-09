//
//  PKGameLogic.swift
//  SwiftUI2048
//
//  Thalassa — the runtime that ties the chart, the battles and the save file
//  together.
//
//  It owns no rules of its own. Sailing belongs to PKVoyage, fighting belongs
//  to PKBattle, and the numbers belong to PKRules; this decides when each of
//  those happens and writes the result down.
//
//  Whether a crossing meets a creature is rolled HERE, from the run's seeded
//  stream, before the boat leaves the quay. The voyage carries the answer and
//  reports back when the boat gets there — determinism stays with the seed.
//

import Foundation
import Observation

@Observable
final class PKGameLogic {

    enum Screen: Equatable {
        case title
        case chooseStarter
        case world
        case battle
        case party
        case wiped
    }

    // MARK: Dependencies

    let content: PKContent?
    let contentError: String?
    private let store: PKSaveStore
    private(set) var random: TMRandomSource

    // MARK: State

    private(set) var screen: Screen = .title
    private(set) var state: PKSaveState?
    private(set) var voyage: PKVoyage?
    private(set) var battle: PKBattle?

    /// True when the island panel is up over the chart; false when the whole
    /// chart has the table.
    private(set) var isDocked = true

    /// The most recent thing worth telling the player, shown as a banner.
    private(set) var notice: String?

    /// The world's murmur — arrivals, finds, the sea. Capped like a memory.
    private(set) var log: [String] = []

    /// Painted backdrop for the current battle, named for its encounter table.
    private(set) var battleBackdrop: String?
    /// The place-name banner for a wild battle ("The Black Water").
    private(set) var battleTitle: String?

    func append(toLog line: String?) {
        guard let line, !line.isEmpty else { return }
        log.append(line)
        if log.count > 5 { log.removeFirst(log.count - 5) }
        notice = nil
    }

    /// One conversation at a time. Flags set by choices land in the save, which
    /// is how a promise made in dialogue becomes something the world remembers.
    let dialogueRunner = TMDialogueRunner()
    private(set) var lastTrainer: PKTrainer?

    var hasSave: Bool { store.hasSave }

    /// The island the run is standing on. Nil only before a run exists.
    var currentIsland: PKIsland? {
        guard let content, let state else { return nil }
        return content.chart?.island(state.islandID)
    }

    // MARK: Init

    init(content: PKContent? = nil,
         store: PKSaveStore = PKSaveStore(),
         random: TMRandomSource = TMSystemRandom()) {

        if let content {
            self.content = content
            self.contentError = nil
        } else {
            do {
                self.content = try PKContentLoader.loadBundled()
                self.contentError = nil
            } catch {
                self.content = nil
                self.contentError = error.localizedDescription
            }
        }

        self.store = store
        self.random = random
    }

    // MARK: Lifecycle

    func newGame() {
        guard let chart = content?.chart else { return }
        let seed = UInt64.random(in: 1...UInt64.max)
        var fresh = PKSaveState(startIsland: chart.start, seed: seed)
        fresh.give("snare", 5)
        fresh.give("salve", 3)
        fresh.coin = 200
        state = fresh
        random = TMSeededRandom(seed: seed)
        screen = .chooseStarter
    }

    func continueGame() {
        guard let loaded = store.load() else { return }
        state = loaded
        random = TMSeededRandom(seed: loaded.seed)
        buildVoyage()
        screen = loaded.party.isEmpty ? .chooseStarter : .world
    }

    func chooseStarter(_ speciesID: String) {
        guard let content, var current = state,
              let species = content.species(speciesID) else { return }
        current.add(PKCreature.fresh(species, level: 5, content: content))
        state = current
        buildVoyage()
        screen = .world
        notice = "\(species.name) joins you."
        if let island = currentIsland { append(toLog: island.arrival) }
        save()
    }

    private func buildVoyage() {
        guard let chart = content?.chart, let current = state else { return }
        let built = PKVoyage(chart: chart, at: current.islandID)
        built.onArrive = { [weak self] islandID in
            self?.handleArrival(at: islandID)
        }
        built.onEncounter = { [weak self] route in
            self?.startWildBattle(table: route.table)
        }
        voyage = built
        isDocked = true
    }

    // MARK: Sailing

    /// Casts off along a route, or explains why not. The encounter — whether,
    /// and how far across — is rolled now, from the run's stream.
    func sail(_ route: PKRoute) {
        guard let voyage, let current = state, !voyage.isSailing,
              route.from == current.islandID || route.to == current.islandID
        else { return }

        guard route.isOpen(flags: current.flags) else {
            append(toLog: route.hint ?? "That water is not on your chart yet.")
            return
        }

        var encounterAt: Double?
        if random.chance(route.risk) {
            encounterAt = Double(random.int(in: 30...80)) / 100
        }

        isDocked = false
        voyage.beginSailing(route, encounterAt: encounterAt)
        append(toLog: content?.chart?.texts?.setSail ?? "You cast off.")
        // The save records the departure island; a crossing is never saved
        // half-made.
        save()
    }

    /// Collapses the island panel to the chart without sailing anywhere.
    func showChart() {
        isDocked = false
    }

    /// Raises the island panel again (tapping the island the boat is at).
    func dock() {
        guard voyage?.isSailing != true else { return }
        isDocked = true
    }

    private func handleArrival(at islandID: String) {
        guard var current = state else { return }
        current.islandID = islandID
        current.discovered.insert(islandID)
        current.steps += 1
        state = current
        isDocked = true
        if let island = content?.chart?.island(islandID) {
            append(toLog: island.arrival)
        }
        save()
    }

    // MARK: Island actions

    /// A deliberate hunt in the island's named ground. Always finds something —
    /// the ground is where you go to look.
    func explore() {
        guard let ground = currentIsland?.ground else { return }
        startWildBattle(table: ground.table)
    }

    func talk(to resident: PKResident) {
        guard let content,
              let dialogue = content.dialogue(resident.dialogue),
              let current = state else { return }
        dialogueRunner.onSetFlag = { [weak self] flag in self?.setFlag(flag) }
        dialogueRunner.onEnd = { [weak self] in self?.save() }
        dialogueRunner.begin(dialogue, speaker: resident.id, flags: current.flags)
    }

    func challengeCaptain() {
        guard let content,
              let trainerID = currentIsland?.captain,
              let trainer = content.trainer(trainerID) else { return }
        guard !(state?.flags.contains(trainer.flag) ?? false) else {
            notice = trainer.defeat
            return
        }
        startTrainerBattle(trainer)
    }

    /// Trade is honest arithmetic: coin for goods, no haggling, no stock.
    func buy(_ item: PKItem) {
        guard var current = state else { return }
        guard current.coin >= item.price else {
            notice = "Not enough coin."
            return
        }
        current.coin -= item.price
        current.give(item.id, 1)
        state = current
        notice = "Bought \(item.name)."
        save()
    }

    func rest() {
        healParty()
        notice = "Your creatures are rested."
    }

    // MARK: Battles

    private func startWildBattle(table tableID: String) {
        guard let content, let current = state,
              let table = content.encounterTable(tableID) else { return }

        let total = table.entries.reduce(0) { $0 + max(0, $1.weight) }
        guard total > 0 else { return }

        var roll = random.int(in: 1...total)
        var chosen = table.entries.first!.species
        for entry in table.entries {
            roll -= max(0, entry.weight)
            if roll <= 0 { chosen = entry.species; break }
        }

        guard let species = content.species(chosen) else { return }
        let level = random.int(in: table.minLevel...table.maxLevel)
        let wild = PKCreature.fresh(species, level: level, content: content)

        guard let live = PKBattle(party: current.party, enemies: [wild],
                                  opponent: .wild, content: content, random: random)
        else { return }

        var updated = current
        updated.seen.insert(species.id)
        state = updated

        battle = live
        lastTrainer = nil
        battleBackdrop = "backdrop_\(table.id)"
        battleTitle = table.title
        notice = table.intro
        screen = .battle
    }

    private func startTrainerBattle(_ trainer: PKTrainer) {
        guard let content, let current = state else { return }
        let team = trainer.team.compactMap { member -> PKCreature? in
            guard let species = content.species(member.species) else { return nil }
            return PKCreature.fresh(species, level: member.level, content: content)
        }
        guard !team.isEmpty,
              let live = PKBattle(party: current.party, enemies: team,
                                  opponent: .trainer(trainer.id),
                                  content: content, random: random)
        else { return }

        battle = live
        lastTrainer = trainer
        // A captain is fought where they live: their island's ground.
        battleBackdrop = currentIsland?.ground.map { "backdrop_\($0.table)" }
        battleTitle = nil
        notice = trainer.intro
        screen = .battle
    }

    /// Folds a finished battle back into the run: health, experience, levels,
    /// evolutions, rewards — and, for a beaten captain, their chart.
    func concludeBattle() {
        guard let battle, let content, var current = state else { return }

        current.party = battle.playerParty

        switch battle.outcome {
        case .won:
            current.battlesWon += 1
            awardExperience(battle.experienceEarned, to: &current, content: content)
            if let trainer = lastTrainer {
                current.flags.insert(trainer.flag)
                current.coin += trainer.reward
                notice = "\(trainer.defeat) You take \(trainer.reward) coin."
                if opensRoutes(trainer.flag) {
                    append(toLog: content.chart?.texts?.chartDrawn
                           ?? "A new line is drawn on your chart.")
                }
                if trainer.id == "t_keeper" {
                    append(toLog: content.chart?.texts?.firstLight
                           ?? "Across the water, the lamp is lit.")
                }
            }
        case .caught(let creature):
            var caught = creature
            caught.moveUses = caught.moveUses.mapValues { max($0, 1) }
            current.add(caught)
            awardExperience(battle.experienceEarned, to: &current, content: content)
            notice = "\(content.species(caught.species)?.name ?? "It") joins you."
        case .lost:
            notice = "You are carried home."
        case .fled, .ongoing:
            break
        }

        let wiped = current.isWipedOut
        state = current
        self.battle = nil
        lastTrainer = nil
        battleBackdrop = nil
        battleTitle = nil

        if wiped {
            screen = .wiped
        } else {
            screen = .world
            if voyage?.isSailing == true {
                isDocked = false
                voyage?.resume()
            }
        }
        save()
    }

    /// Does any route on the chart unlock on exactly this flag?
    private func opensRoutes(_ flag: String) -> Bool {
        content?.chart?.routes.contains { $0.requires == flag } ?? false
    }

    /// Split evenly among everyone still standing, then level up and evolve.
    private func awardExperience(_ amount: Int, to current: inout PKSaveState, content: PKContent) {
        let survivors = current.party.indices.filter { !current.party[$0].isFainted }
        guard !survivors.isEmpty, amount > 0 else { return }
        let share = max(1, amount / survivors.count)

        for index in survivors {
            current.party[index].experience += share
            levelUp(&current.party[index], content: content)
        }
    }

    private func levelUp(_ creature: inout PKCreature, content: PKContent) {
        guard var species = content.species(creature.species) else { return }

        while creature.level < 60,
              creature.experience >= PKCreature.experienceForLevel(creature.level + 1) {
            creature.level += 1
            // Levelling heals the difference, so growing stronger never leaves a
            // creature proportionally more hurt than it was.
            creature.health = min(creature.maxHealth(species), creature.health + 4)

            for moveID in species.movesKnown(atLevel: creature.level)
            where creature.moveUses[moveID] == nil {
                creature.moveUses[moveID] = content.move(moveID)?.uses ?? 0
            }

            if let target = species.evolvesTo,
               let at = species.evolvesAt,
               creature.level >= at,
               let evolved = content.species(target) {
                creature.species = evolved.id
                species = evolved
                notice = "It becomes \(evolved.name)."
                for moveID in evolved.movesKnown(atLevel: creature.level)
                where creature.moveUses[moveID] == nil {
                    creature.moveUses[moveID] = content.move(moveID)?.uses ?? 0
                }
            }
        }
    }

    // MARK: Party

    /// A dialogue choice set a flag. Some flags carry a payload by convention:
    /// `give_<item>` hands the player one of that item, so a character can give
    /// you something without the dialogue system knowing what items are.
    private func setFlag(_ flag: String) {
        guard var current = state else { return }
        if flag.hasPrefix("give_") {
            current.give(String(flag.dropFirst("give_".count)), 1)
        }
        current.flags.insert(flag)
        state = current
    }

    /// Spends one of an item and reports whether there was one to spend.
    /// The battle asks for this rather than reaching into the save itself.
    @discardableResult
    func consume(_ itemID: String) -> Bool {
        guard var current = state, current.take(itemID) else { return false }
        state = current
        return true
    }

    func healParty() {
        guard let content, var current = state else { return }
        for index in current.party.indices {
            guard let species = content.species(current.party[index].species) else { continue }
            current.party[index].restore(species, content: content)
        }
        state = current
        save()
    }

    func usePotion(_ item: PKItem, on index: Int) {
        guard let content, var current = state,
              current.party.indices.contains(index),
              current.itemCount(item.id) > 0,
              let species = content.species(current.party[index].species) else { return }

        let maximum = current.party[index].maxHealth(species)
        guard current.party[index].health < maximum else {
            notice = "Already at full health."
            return
        }

        current.take(item.id)
        current.party[index].health = min(maximum, current.party[index].health + item.power)
        state = current
        notice = "\(current.party[index].displayName(species)) recovers."
        save()
    }

    /// After a wipe: everyone is restored and the boat is back at the start
    /// island. Losing costs the crossing, not the save.
    func recoverFromWipe() {
        guard let content, let chart = content.chart, var current = state else { return }
        for index in current.party.indices {
            guard let species = content.species(current.party[index].species) else { continue }
            current.party[index].restore(species, content: content)
        }
        current.islandID = chart.start
        state = current
        voyage?.abandonCrossing(at: chart.start)
        isDocked = true
        screen = .world
        notice = chart.texts?.wipeReturn ?? "You wake up at the harbour. Somebody hauled the boat in."
        save()
    }

    func show(_ screen: Screen) {
        self.screen = screen
    }

    func clearNotice() {
        notice = nil
    }

    // MARK: Persistence

    func save() {
        guard let state else { return }
        store.save(state)
    }

    // MARK: Scoreboard

    static var creaturesCaught: Int {
        UserDefaults.standard.integer(forKey: "ThalassaCaught")
    }

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: "ThalassaGamesPlayed")
    }

    static var battlesWon: Int {
        UserDefaults.standard.integer(forKey: "ThalassaBattlesWon")
    }

    /// Mirrors the parts of the run the Scores tab reports. Kept in
    /// UserDefaults so the scoreboard never has to decode a save file.
    func publishStatistics() {
        guard let state else { return }
        let defaults = UserDefaults.standard
        defaults.set(max(state.caught.count, PKGameLogic.creaturesCaught), forKey: "ThalassaCaught")
        defaults.set(max(state.battlesWon, PKGameLogic.battlesWon), forKey: "ThalassaBattlesWon")
    }

    func recordGameStarted() {
        let defaults = UserDefaults.standard
        defaults.set(PKGameLogic.gamesPlayed + 1, forKey: "ThalassaGamesPlayed")
    }
}
