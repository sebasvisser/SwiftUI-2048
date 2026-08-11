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

    /// The scene the player stands in while docked. Always the island's
    /// first scene on arrival — you come in from the water. Setting it puts
    /// the figure down at that scene's spawn, so every route into a scene
    /// (arriving, docking, a passage, waking after a wipe) lands the same way.
    private(set) var currentSceneID: String? {
        didSet {
            guard oldValue != currentSceneID else { return }
            placeWalker(in: currentScene)
        }
    }

    /// A sheet a hotspot opened: the trade counter, or a person's card.
    enum SceneSheet: Equatable {
        case shop
        case person(PKResident)
    }
    var sceneSheet: SceneSheet?

    /// The figure walking about the current scene, when the scene has ground
    /// authored under it. Nil means the scene is tap-only.
    private(set) var walker: PKWalker?

    /// Sets the figure down where a scene says it should start.
    private func placeWalker(in scene: PKScene?) {
        guard let scene, let grid = scene.walk else {
            walker = nil
            return
        }
        let wanted = scene.spawnPoint ?? CGPoint(x: 0.5, y: 0.9)
        let start = grid.nearestWalkable(to: wanted) ?? wanted
        walker = PKWalker(at: start)
    }

    /// Touching a place walks the figure there. Touching a thing walks the
    /// figure to it and then does the obvious thing — the LucasArts rule, so
    /// there is still no verb to choose.
    func touch(_ point: CGPoint, hotspot: PKHotspot? = nil) {
        guard let walker, let grid = currentScene?.walk else {
            if let hotspot { activate(hotspot) }
            return
        }

        // Stand next to a thing rather than on top of it.
        let target = hotspot.map { spot -> CGPoint in
            let below = CGPoint(x: spot.x, y: min(1, spot.y + 0.06))
            return grid.nearestWalkable(to: below) ?? below
        } ?? point

        guard let route = grid.path(from: walker.position, to: target) else {
            // No ground connects them: act anyway rather than refuse in
            // silence, which would read as the game ignoring the tap.
            if let hotspot { activate(hotspot) }
            return
        }
        if route.isEmpty {
            if let hotspot { activate(hotspot) }
            return
        }
        walker.walk(route, errand: hotspot?.id)
    }

    /// Called from the scene's clock. Runs the errand on arrival.
    func advanceWalk(by delta: TimeInterval) {
        guard let walker, sceneSheet == nil, !dialogueRunner.isActive else { return }
        guard let errand = walker.advance(by: delta) else { return }
        guard let spot = currentScene?.hotspots.first(where: { $0.id == errand }) else { return }
        activate(spot)
    }

    /// What this crossing will meet, decided from the run's stream when the
    /// lines come off. The voyage only knows the WHERE; this is the WHAT.
    private enum SeaPlan {
        case calm
        case event(PKSeaEvent, creature: PKCreature?, ambush: Bool)
    }
    private var seaPlan: SeaPlan = .calm
    private var activeRoute: PKRoute?

    /// A creature the crossing has met, waiting on Meet it / Steer wide.
    struct PendingEncounter: Equatable {
        let creature: PKCreature
        let tableID: String
        let special: Bool
        var title: String?
        var intro: String?
    }
    private(set) var pendingEncounter: PendingEncounter?

    /// The waters the deep-water conditions count. Content names these in an
    /// event's `tables`; this is the same set for the odometer.
    private static let deepWaters: Set<String> = ["deep_channel", "night_strait"]

    // MARK: Favours

    /// The rule changes this run has won. RuneScape's diaries: never a number
    /// on a creature, always something the player can say out loud.
    func hasFavour(_ id: String) -> Bool {
        guard let favour = content?.chart?.allFavours.first(where: { $0.id == id }),
              let flags = state?.flags else { return false }
        return flags.contains(favour.flag)
    }

    var earnedFavours: [PKFavour] {
        guard let favours = content?.chart?.allFavours,
              let flags = state?.flags else { return [] }
        return favours.filter { flags.contains($0.flag) }
    }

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
            self?.handleSeaEvent(on: route)
        }
        voyage = built
        isDocked = true
        currentSceneID = currentIsland?.allScenes.first?.id
    }

    // MARK: Sailing

    /// Casts off along a route, or explains why not. Everything the crossing
    /// will meet — a creature, a sighting, flotsam, or the Pale One — is
    /// rolled now, from the run's stream, and carried as the plan.
    func sail(_ route: PKRoute) {
        guard let content, let voyage, let current = state, !voyage.isSailing,
              route.from == current.islandID || route.to == current.islandID
        else { return }

        guard route.isOpen(flags: current.flags) else {
            append(toLog: route.hint ?? "That water is not on your chart yet.")
            return
        }

        seaPlan = .calm
        activeRoute = route
        var encounterAt: Double?

        // Two gates, after Fallout 2. First: does anything happen at all?
        // The raw roll is kept, because how *strongly* it triggered decides
        // the second gate.
        let trigger = random.int(in: 1...100)
        let risk = route.riskPercent(in: content.chart?.sea)

        if trigger <= risk, let event = pickSeaEvent(route: route, state: current) {
            // Second gate: a marginal trigger is seen coming and can be
            // steered around; a strong one is simply on you. Andreas's
            // outside line (Nikos's favour) removes the ambush entirely.
            // A legend is a set piece and always announces itself; only the
            // ordinary sea gets the drop on you.
            let strong = trigger <= max(1, risk / 2) && event.kind != .special
            let ambush = strong && !hasFavour("f_wide")
            let creature = creatureFor(event, route: route)
            if event.kind != .creature && event.kind != .special || creature != nil {
                seaPlan = .event(event, creature: creature, ambush: ambush)
                encounterAt = Double(random.int(in: 30...80)) / 100
            }
        } else if hasFavour("f_flotsam"), current.flags.contains("sailed_\(route.id)"),
                  let piece = content.chart?.sea?.events.first(where: { $0.kind == .flotsam }) {
            // Andreas's eye for water: a crossing you already know gives up
            // what it is holding.
            seaPlan = .event(piece, creature: nil, ambush: false)
            encounterAt = Double(random.int(in: 30...80)) / 100
        }

        isDocked = false
        sceneSheet = nil
        voyage.beginSailing(route, encounterAt: encounterAt)
        append(toLog: content.chart?.texts?.setSail ?? "You cast off.")
        // The save records the departure island; a crossing is never saved
        // half-made.
        save()
    }

    /// Picks one event: conditions filter the pool, then weights decide.
    /// Filtering before normalising is the whole trick — gating an event
    /// changes what you meet, never how often.
    private func pickSeaEvent(route: PKRoute, state current: PKSaveState) -> PKSeaEvent? {
        // Content without an event table still has a sea with creatures in it.
        guard let sea = content?.chart?.sea else {
            return PKSeaEvent(id: "creature", kind: .creature, weight: 1)
        }

        let candidates = sea.events.filter { event in
            guard event.weight > 0 else { return false }
            if let counter = event.counter,
               (current.seaEventsSpent[event.id] ?? 0) >= counter { return false }
            guard let requires = event.requires else { return true }
            return requires.isMet(flags: current.flags,
                                  crossings: current.steps,
                                  deepCrossings: current.deepCrossings
                                      + (PKGameLogic.deepWaters.contains(route.table) ? 1 : 0),
                                  caught: current.caught.count,
                                  table: route.table)
        }

        let total = candidates.reduce(0) { $0 + max(0, $1.weight) }
        guard total > 0 else { return nil }
        var roll = random.int(in: 1...total)
        for event in candidates {
            roll -= max(0, event.weight)
            if roll <= 0 { return event }
        }
        return candidates.last
    }

    /// The creature an event brings, if it brings one.
    private func creatureFor(_ event: PKSeaEvent, route: PKRoute) -> PKCreature? {
        switch event.kind {
        case .creature:
            return rollWildCreature(table: route.table)
        case .special:
            guard let content, let id = event.species, let species = content.species(id) else {
                return nil
            }
            return PKCreature.fresh(species, level: event.level ?? 30, content: content)
        case .sighting, .flotsam:
            return nil
        }
    }

    /// One creature off a table, from the run's stream.
    private func rollWildCreature(table tableID: String) -> PKCreature? {
        guard let content, let table = content.encounterTable(tableID) else { return nil }
        let total = table.entries.reduce(0) { $0 + max(0, $1.weight) }
        guard total > 0 else { return nil }

        var roll = random.int(in: 1...total)
        var chosen = table.entries.first!.species
        for entry in table.entries {
            roll -= max(0, entry.weight)
            if roll <= 0 { chosen = entry.species; break }
        }
        guard let species = content.species(chosen) else { return nil }
        let level = random.int(in: table.minLevel...table.maxLevel)
        return PKCreature.fresh(species, level: level, content: content)
    }

    /// The crossing reached its event point. Sightings and flotsam pass
    /// through the log; a creature either waits on the player's choice or,
    /// if it came out of the water strongly, is simply on them.
    private func handleSeaEvent(on route: PKRoute) {
        guard case .event(let event, let creature, let ambush) = seaPlan else {
            voyage?.resume()
            return
        }
        seaPlan = .calm

        // The counter is spent the moment the event surfaces, whatever the
        // player then does about it: met, outrun or fled, a one-shot is
        // one-shot. Spending it at battle start would let a fast lead
        // re-arm the legend forever.
        if event.counter != nil, var current = state {
            current.seaEventsSpent[event.id, default: 0] += 1
            state = current
        }

        switch event.kind {
        case .sighting:
            append(toLog: event.text)
            voyage?.resume()

        case .flotsam:
            guard var current = state else { voyage?.resume(); return }
            if let item = event.item { current.give(item, 1) }
            if let coin = event.coin { current.coin += coin }
            state = current
            append(toLog: event.text)
            save()
            voyage?.resume()

        case .creature, .special:
            guard let creature else { voyage?.resume(); return }
            let special = event.kind == .special
            let pending = PendingEncounter(creature: creature, tableID: route.table,
                                           special: special,
                                           title: event.title, intro: event.text)
            if special { append(toLog: event.text) }

            if ambush {
                // No choice offered: the sea got the drop on you. This is
                // what makes a low-risk route safe in a second, independent
                // way, and what stops Steer wide being a formality.
                if !special {
                    append(toLog: content?.chart?.sea?.ambush
                           ?? "It is alongside before the boat can answer.")
                }
                startWildBattle(with: pending)
            } else {
                pendingEncounter = pending
                if !special {
                    append(toLog: content?.chart?.sea?.steerShow
                           ?? "Something is coming toward the boat.")
                }
            }
        }
        save()
    }

    /// Face what the sea sent.
    func meetEncounter() {
        guard let pending = pendingEncounter else { return }
        pendingEncounter = nil
        startWildBattle(with: pending)
    }

    /// The Outdoorsman check, sea-shaped: the lead creature's speed against
    /// what is coming. Deterministic — the wild creature was already rolled.
    func steerAway() {
        guard let content, let pending = pendingEncounter, let current = state else { return }
        pendingEncounter = nil

        let escaped: Bool
        if let leadIndex = current.leadIndex,
           let leadSpecies = content.species(current.party[leadIndex].species),
           let wildSpecies = content.species(pending.creature.species) {
            escaped = current.party[leadIndex].speed(leadSpecies)
                      >= pending.creature.speed(wildSpecies)
        } else {
            escaped = false
        }

        if escaped {
            append(toLog: content.chart?.sea?.steerSuccess
                   ?? "You put the swell between you and it.")
            voyage?.resume()
        } else {
            append(toLog: content.chart?.sea?.steerFail ?? "It is faster than the boat.")
            startWildBattle(with: pending)
        }
    }

    /// Can the lead outrun what is pending? The choice card shows the answer
    /// before it is taken — the check is knowledge, not a gamble.
    var steerLooksGood: Bool {
        guard let content, let pending = pendingEncounter, let current = state,
              let leadIndex = current.leadIndex,
              let leadSpecies = content.species(current.party[leadIndex].species),
              let wildSpecies = content.species(pending.creature.species) else { return false }
        return current.party[leadIndex].speed(leadSpecies)
               >= pending.creature.speed(wildSpecies)
    }

    private func startWildBattle(with pending: PendingEncounter) {
        guard let content, let current = state else { voyage?.resume(); return }
        guard let live = PKBattle(party: current.party, enemies: [pending.creature],
                                  opponent: .wild, content: content, random: random)
        else { voyage?.resume(); return }

        var updated = current
        updated.seen.insert(pending.creature.species)
        state = updated

        let table = content.encounterTable(pending.tableID)
        battle = live
        lastTrainer = nil
        battleBackdrop = "backdrop_\(pending.tableID)"
        battleTitle = pending.title ?? table?.title
        notice = pending.intro ?? table?.intro
        screen = .battle
        save()
    }

    /// Collapses the island to the chart without sailing anywhere.
    func showChart() {
        isDocked = false
        sceneSheet = nil
    }

    /// Steps back ashore (tapping the island the boat is at).
    func dock() {
        guard voyage?.isSailing != true else { return }
        isDocked = true
        if currentSceneID == nil {
            currentSceneID = currentIsland?.allScenes.first?.id
        }
    }

    private func handleArrival(at islandID: String) {
        guard var current = state else { return }
        current.islandID = islandID
        current.discovered.insert(islandID)
        current.steps += 1
        if let route = activeRoute {
            // The chart remembers: a sailed line draws brighter, and the
            // deep waters count toward the Pale One's appointment.
            current.flags.insert("sailed_\(route.id)")
            if PKGameLogic.deepWaters.contains(route.table) {
                current.deepCrossings += 1
            }
        }
        activeRoute = nil

        // A crossing rests the party a little. Fallout heals on every travel
        // tick for the same reason: it removes the sail-home-to-use-the-bed
        // tax without taking the bed's purpose away — the bed is a full heal,
        // the crossing is a trickle.
        if let content {
            for index in current.party.indices where !current.party[index].isFainted {
                guard let species = content.species(current.party[index].species) else { continue }
                let maximum = current.party[index].maxHealth(species)
                current.party[index].health = min(maximum,
                                                  current.party[index].health + max(2, maximum / 12))
            }
        }

        state = current
        isDocked = true
        currentSceneID = content?.chart?.island(islandID)?.allScenes.first?.id
        if let island = content?.chart?.island(islandID) {
            append(toLog: island.arrival)
        }
        save()
    }

    // MARK: - Scenes

    /// A hotspot was tapped. One tap does the obvious thing — the Return to
    /// Monkey Island rule; there are no verbs to choose.
    func activate(_ hotspot: PKHotspot) {
        guard let island = currentIsland else { return }
        switch hotspot.kind {
        case .look:
            append(toLog: hotspot.text ?? "Nothing that wants looking at.")
        case .find:
            guard var current = state else { return }
            let key = "found_\(island.id)_\(currentSceneID ?? "")_\(hotspot.id)"
            guard !current.flags.contains(key) else {
                append(toLog: "You already have what was there.")
                return
            }
            current.flags.insert(key)
            if let sets = hotspot.sets {
                if sets.hasPrefix("give_") {
                    current.give(String(sets.dropFirst("give_".count)), 1)
                } else {
                    current.flags.insert(sets)
                }
            }
            state = current
            append(toLog: hotspot.text ?? "Something left behind.")
            save()
        case .passage:
            guard let to = hotspot.to, island.scene(to) != nil else { return }
            currentSceneID = to
        case .sail:
            showChart()
        case .ground:
            explore()
        case .shop:
            sceneSheet = .shop
        case .heal:
            rest()
        case .person:
            guard let resident = island.residents.first(where: { $0.id == hotspot.person })
            else { return }
            sceneSheet = .person(resident)
        }
    }

    var currentScene: PKScene? {
        guard let island = currentIsland else { return nil }
        if let id = currentSceneID, let scene = island.scene(id) { return scene }
        return island.allScenes.first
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
        guard let wild = rollWildCreature(table: tableID) else { return }
        startWildBattle(with: PendingEncounter(creature: wild, tableID: tableID,
                                               special: false))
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
                // The favour is the part the player will remember: a rule
                // about the world, said plainly, never a number on a creature.
                if let favour = content.chart?.allFavours.first(where: { $0.flag == trainer.flag }) {
                    append(toLog: favour.detail)
                    // The Keeper's round puts every island's find back where
                    // it was left, so the archipelago is worth searching twice.
                    if favour.id == "f_recharge" {
                        current.flags = current.flags.filter { !$0.hasPrefix("found_") }
                    }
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
        // Zoe's rounds: she does the harbour circuit for you, so the bench
        // rests everything you own rather than only what you carry.
        if hasFavour("f_bench") {
            for index in current.box.indices {
                guard let species = content.species(current.box[index].species) else { continue }
                current.box[index].restore(species, content: content)
            }
        }
        state = current
        save()
    }

    /// What a potion is worth in this run. Dimitra names the leaf and olive
    /// salve does half again what it did — a rule change, not a stat stick.
    func healing(of item: PKItem) -> Int {
        guard item.kind == .potion, hasFavour("f_salve") else { return item.power }
        return item.power * 3 / 2
    }

    /// What a snare is worth. Mira weights them for depth, so they hold far
    /// better where the water is deep.
    func capturePower(of item: PKItem, deepWater: Bool) -> Int {
        guard item.kind == .snare, deepWater, hasFavour("f_snare") else { return item.power }
        return item.power + 40
    }

    /// True when the battle on screen is happening in deep water.
    var inDeepWater: Bool {
        guard let backdrop = battleBackdrop else { return false }
        return PKGameLogic.deepWaters.contains(where: { backdrop.hasSuffix($0) })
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
        current.party[index].health = min(maximum,
                                          current.party[index].health + healing(of: item))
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
        pendingEncounter = nil
        seaPlan = .calm
        activeRoute = nil
        isDocked = true
        currentSceneID = chart.island(chart.start)?.allScenes.first?.id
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
