//
//  PKGameLogic.swift
//  SwiftUI2048
//
//  Thalassa — the runtime that ties the world, the battles and the save file
//  together.
//
//  It owns no rules of its own. Walking belongs to TMWorld, fighting belongs to
//  PKBattle, and the numbers belong to PKRules; this decides when each of those
//  happens and writes the result down.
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
    private let maps: [String: TMMap]
    private(set) var random: TMRandomSource

    // MARK: State

    private(set) var screen: Screen = .title
    private(set) var state: PKSaveState?
    private(set) var world: TMWorld?
    private(set) var battle: PKBattle?

    /// The most recent thing worth telling the player, shown as a banner.
    private(set) var notice: String?

    /// The world's murmur — see GSGameLogic. Shared behaviour, separate runs.
    private(set) var log: [String] = []

    func append(toLog line: String?) {
        guard let line, !line.isEmpty else { return }
        log.append(line)
        if log.count > 5 { log.removeFirst(log.count - 5) }
        notice = nil
    }

    /// The Look verb: object first, then a one-time find, then a look line,
    /// then an honest nothing. Silence is never the answer.
    func look() {
        guard let world, !world.isStepping else { return }
        if world.interact() != nil { return }

        let spot = world.facedPoint
        if let find = world.map.find(at: spot), var current = state {
            let key = "found_\(world.map.id)_\(spot.x)_\(spot.y)"
            if !current.flags.contains(key) {
                append(toLog: find.text)
                current.flags.insert(key)
                if let extra = find.sets { current.flags.insert(extra) }
                state = current
                world.flags = current.flags
                save()
                return
            }
        }
        if let look = world.map.look(at: spot) {
            append(toLog: look.text)
            return
        }
        append(toLog: "Nothing that wants looking at.")
    }

    /// One conversation at a time. Flags set by choices land in the save, which
    /// is how a promise made in dialogue becomes something the world remembers.
    let dialogueRunner = TMDialogueRunner()
    private(set) var lastTrainer: PKTrainer?

    /// Steps taken since the last wild encounter. A short grace period after one
    /// fight stops a grass tile becoming a wall of battles.
    private var stepsSinceEncounter = 0
    private static let encounterGrace = 4

    var hasSave: Bool { store.hasSave }

    // MARK: Init

    init(content: PKContent? = nil,
         maps: [String: TMMap]? = nil,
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

        if let maps {
            self.maps = maps
        } else {
            self.maps = (try? TMMapLoader.loadAll(in: "Maps/Thalassa")) ?? [:]
        }

        self.store = store
        self.random = random
    }

    // MARK: Lifecycle

    func newGame() {
        guard let content else { return }
        let seed = UInt64.random(in: 1...UInt64.max)
        var fresh = PKSaveState(startMap: content.startMap,
                                at: maps[content.startMap]?.spawn ?? TMPoint(x: 1, y: 1),
                                seed: seed)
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
        buildWorld()
        screen = loaded.party.isEmpty ? .chooseStarter : .world
    }

    func chooseStarter(_ speciesID: String) {
        guard let content, var current = state,
              let species = content.species(speciesID) else { return }
        current.add(PKCreature.fresh(species, level: 5, content: content))
        state = current
        buildWorld()
        screen = .world
        notice = "\(species.name) joins you."
        save()
    }

    private func buildWorld() {
        guard let current = state, !maps.isEmpty else { return }
        let built = TMWorld(maps: maps, startMap: current.mapID, start: current.position)
        built.flags = current.flags
        built.teleport(to: current.position, facing: current.facingDirection)

        built.wanderRandom = random
        built.onZone = { [weak self] zone, _ in
            self?.handleZone(zone)
        }
        built.onWarp = { [weak self] _ in
            self?.syncWorldIntoState()
            self?.append(toLog: self?.world?.map.enterText)
            self?.save()
        }
        built.onInteract = { [weak self] object in
            self?.handleInteract(object)
        }
        world = built
    }

    // MARK: Walking

    /// Called by the view after a step lands, so the runtime can count steps and
    /// roll encounters without the world knowing anything about creatures.
    func didFinishStep() {
        guard var current = state, let world else { return }
        current.steps += 1
        current.position = world.position
        current.mapID = world.map.id
        current.facingDirection = world.facing
        state = current
        if stepsSinceEncounter < PKGameLogic.encounterGrace {
            stepsSinceEncounter += 1
        }
    }

    private func syncWorldIntoState() {
        guard var current = state, let world else { return }
        current.position = world.position
        current.mapID = world.map.id
        current.facingDirection = world.facing
        state = current
    }

    private func handleZone(_ zone: TMZone) {
        guard zone.kind == .encounter else { return }
        guard stepsSinceEncounter >= PKGameLogic.encounterGrace else { return }
        // Roughly one fight every five tiles of long grass.
        guard random.chance(22) else { return }
        startWildBattle(table: zone.key)
    }

    private func handleInteract(_ object: TMObject) {
        guard let content else { return }

        switch object.kind {
        case "trainer":
            guard let id = object.script, let trainer = content.trainer(id) else { return }
            guard !(state?.flags.contains(trainer.flag) ?? false) else {
                notice = trainer.defeat
                return
            }
            startTrainerBattle(trainer)
        case "npc":
            guard let id = object.script,
                  let dialogue = content.dialogue(id),
                  let current = state else { return }
            dialogueRunner.onSetFlag = { [weak self] flag in self?.setFlag(flag) }
            dialogueRunner.onEnd = { [weak self] in
                self?.world?.isInputLocked = false
                self?.save()
            }
            world?.isInputLocked = true
            dialogueRunner.begin(dialogue, speaker: object.id, flags: current.flags)
        case "sign":
            notice = object.script
        case "heal":
            healParty()
            notice = "Your creatures are rested."
        case "item":
            guard let id = object.script, var current = state else { return }
            guard !current.flags.contains("took_\(object.id)") else {
                notice = "Nothing left here."
                return
            }
            current.give(id, 1)
            current.flags.insert("took_\(object.id)")
            state = current
            world?.flags = current.flags
            notice = "Found \(content.item(id)?.name ?? id)."
            save()
        default:
            break
        }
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
        notice = table.intro
        world?.isInputLocked = true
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
        notice = trainer.intro
        world?.isInputLocked = true
        screen = .battle
    }

    /// Folds a finished battle back into the run: health, experience, levels,
    /// evolutions, rewards.
    func concludeBattle() {
        guard let battle, let content, var current = state else { return }

        current.party = battle.playerParty
        stepsSinceEncounter = 0

        switch battle.outcome {
        case .won:
            current.battlesWon += 1
            awardExperience(battle.experienceEarned, to: &current, content: content)
            if let trainer = lastTrainer {
                current.flags.insert(trainer.flag)
                current.coin += trainer.reward
                notice = "\(trainer.defeat) You take \(trainer.reward) coin."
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
        world?.flags = current.flags
        world?.isInputLocked = false

        if wiped {
            screen = .wiped
        } else {
            screen = .world
        }
        save()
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
        world?.flags = current.flags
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

    /// After a wipe: everyone is restored and the run continues from the start
    /// map. Losing costs time, not the save.
    func recoverFromWipe() {
        guard let content, var current = state else { return }
        for index in current.party.indices {
            guard let species = content.species(current.party[index].species) else { continue }
            current.party[index].restore(species, content: content)
        }
        current.mapID = content.startMap
        current.position = maps[content.startMap]?.spawn ?? TMPoint(x: 1, y: 1)
        state = current
        buildWorld()
        screen = .world
        notice = "You wake up somewhere safe."
        save()
    }

    func show(_ screen: Screen) {
        self.screen = screen
    }

    func clearNotice() {
        notice = nil
    }

    /// The palette of wherever the player is standing.
    ///
    /// A battle is not a separate place: it happens here, and it should be lit
    /// by here. Falls back to the map's own declaration when there is no world
    /// yet — the title screen, or a run that has not started.
    var scenePalette: ISOPalette {
        ISOPalette.named(world?.map.palette)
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
