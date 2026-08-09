//
//  SRGameLogic.swift
//  SwiftUI2048
//
//  Salt and Rust — runtime. Holds the content bundle and the save state, and
//  is the only thing that mutates the latter. All state lives in SRSaveState,
//  so autosave is just "write what we have".
//

import Foundation
import Observation

@Observable
final class SRGameLogic {

    /// An option as the UI should draw it: available ones are tappable, locked
    /// ones stay visible with their requirement showing, because seeing the
    /// door you cannot open is content too.
    struct PresentedOption: Identifiable {
        let option: SROption
        let isAvailable: Bool
        let requirementLabel: String?

        var id: String { option.id }
        var text: String { option.text }
    }

    struct JournalEntry: Identifiable {
        let quest: SRQuest
        let stage: SRQuestStage
        let isComplete: Bool

        var id: String { quest.id }
    }

    // MARK: - Persistence keys

    private static let endingsSeenKey = "SaltAndRustEndingsSeenIDs"
    private static let gamesPlayedKey = "SaltAndRustGamesPlayed"

    // MARK: - State

    private(set) var content: SRContent?
    private(set) var state: SRSaveState?
    private(set) var loadError: String?

    /// Non-nil while a conversation is open.
    private(set) var currentLine: SRLine?
    private(set) var currentSpeaker: SRNPC?

    /// Non-nil while a fight is happening.
    private(set) var combat: SRCombat?
    /// Non-nil once the run has resolved.
    private(set) var ending: SREnding?

    private var currentDialogue: SRDialogue?

    /// Identifies the recording for the line currently on screen, if there is
    /// one. Most lines have none — a single character is voiced — so this is an
    /// optional rather than a promise.
    var currentClip: (dialogue: String, line: String)? {
        guard let dialogue = currentDialogue, let line = currentLine else { return nil }
        return (dialogue.id, line.id)
    }
    private let store: SRSaveStore

    // MARK: - Init

    init(store: SRSaveStore = SRSaveStore(), bundle: Bundle = .main) {
        self.store = store
        do {
            self.content = try SRContentLoader.load(from: bundle)
        } catch {
            self.loadError = String(describing: error)
        }
    }

    /// Test seam: build a runtime around content that is already in memory.
    init(content: SRContent, store: SRSaveStore) {
        self.content = content
        self.store = store
    }

    // MARK: - Derived

    var hasSavedGame: Bool { store.hasSave }
    var isPlaying: Bool { state != nil }
    var isInConversation: Bool { currentLine != nil }
    var isInCombat: Bool { combat != nil }

    var currentNode: SRNode? {
        guard let content = content, let state = state else { return nil }
        return content.node(state.nodeID)
    }

    /// NPCs standing in the current node whose own conditions hold.
    var presentNPCs: [SRNPC] {
        guard let content = content, let state = state, let node = currentNode else { return [] }
        return node.npcIDs
            .compactMap { content.npc($0) }
            .filter { state.satisfies($0.requirements) }
    }

    /// Exits whose requirements are met. Unmet exits are hidden entirely —
    /// the map grows as the player learns, rather than taunting them.
    var availableExits: [SRExit] {
        guard let state = state, let node = currentNode else { return [] }
        return node.allExits.filter { state.satisfies($0.requirements) }
    }

    var availableActions: [SRAction] {
        guard let state = state, let node = currentNode else { return [] }
        return node.allActions.filter { action in
            if let hide = action.hiddenWhenFlag, state.flags.contains(hide) { return false }
            return state.satisfies(action.requirements)
        }
    }

    var visibleNotes: [SRNote] {
        guard let state = state, let node = currentNode else { return [] }
        return node.allNotes.filter { state.satisfies($0.requirements) }
    }

    var presentedOptions: [PresentedOption] {
        guard let state = state, let line = currentLine else { return [] }
        return line.options.map { option in
            let met = state.satisfies(option.requirements)
            let label = option.requirements.compactMap { $0.label }.first
            return PresentedOption(option: option,
                                   isAvailable: met,
                                   requirementLabel: met ? nil : label)
        }
    }

    /// Quests the player has started, most recently advanced first.
    var journal: [JournalEntry] {
        guard let content = content, let state = state else { return [] }
        return content.allQuests.compactMap { quest in
            guard let stage = quest.stages.last(where: { state.flags.contains($0.flag) })
            else { return nil }
            return JournalEntry(quest: quest, stage: stage, isComplete: stage.isFinal)
        }
    }

    var carriedItems: [SRItem] {
        guard let content = content, let state = state else { return [] }
        return state.inventory.compactMap { content.item($0) }
    }

    func item(_ id: String?) -> SRItem? {
        guard let id = id else { return nil }
        return content?.item(id)
    }

    // MARK: - Lifecycle

    func newGame() {
        guard let content = content else { return }
        state = SRSaveState(startNode: content.startNode)
        closeConversation()
        combat = nil
        ending = nil
        bumpGamesPlayed()
        persist()
    }

    @discardableResult
    func continueGame() -> Bool {
        switch store.load() {
        case .loaded(let saved):
            state = saved
            closeConversation()
            combat = nil
            ending = saved.endingID.flatMap { content?.ending($0) }
            return true
        case .empty, .incompatible, .corrupt:
            return false
        }
    }

    func abandonRun() {
        state = nil
        ending = nil
        combat = nil
        closeConversation()
        store.delete()
    }

    // MARK: - World

    func travel(to nodeID: String) {
        guard var current = state, content?.node(nodeID) != nil, !current.isFinished else { return }
        current.nodeID = nodeID
        current.advanceDays(1)
        state = current
        closeConversation()
        persist()
    }

    func talk(to npc: SRNPC) {
        guard let content = content,
              let dialogue = content.dialogue(npc.dialogue),
              let line = dialogue.line(dialogue.entry) else { return }
        currentDialogue = dialogue
        currentSpeaker = npc
        currentLine = line
    }

    func perform(_ action: SRAction) {
        guard var current = state, current.satisfies(action.requirements) else { return }
        let deferred = current.apply(action.appliedEffects)
        state = current
        resolve(deferred)

        if combat == nil, ending == nil,
           let dialogueID = action.dialogue,
           let dialogue = content?.dialogue(dialogueID),
           let line = dialogue.line(dialogue.entry) {
            currentDialogue = dialogue
            currentSpeaker = nil
            currentLine = line
        }
        persist()
    }

    /// Applies an option's effects and advances (or ends) the conversation.
    func choose(_ presented: PresentedOption) {
        guard presented.isAvailable, var current = state else { return }

        let option = presented.option
        let deferred = current.apply(option.appliedEffects)
        state = current

        if !deferred.isEmpty {
            closeConversation()
            resolve(deferred)
            persist()
            return
        }

        // A travel effect leaves the conversation for the new place.
        if option.appliedEffects.contains(where: { $0.kind == .travel }) {
            closeConversation()
            persist()
            return
        }

        if let next = option.next, let line = currentDialogue?.line(next) {
            currentLine = line
        } else {
            closeConversation()
        }
        persist()
    }

    func closeConversation() {
        currentLine = nil
        currentSpeaker = nil
        currentDialogue = nil
    }

    private func resolve(_ deferred: [SRSaveState.Deferred]) {
        for item in deferred {
            switch item {
            case .combat(let id):
                startCombat(id)
            case .ending(let id):
                finish(endingID: id.isEmpty ? nil : id)
            }
        }
    }

    // MARK: - Trade

    func buy(_ item: SRItem) {
        guard var current = state, current.coin >= item.price, !current.has(item: item.id) else { return }
        current.coin -= item.price
        current.inventory.append(item.id)
        state = current
        persist()
    }

    func sell(_ item: SRItem) {
        guard var current = state, current.has(item: item.id), item.kind != .keyItem else { return }
        current.inventory.removeAll { $0 == item.id }
        if current.equippedWeapon == item.id { current.equippedWeapon = nil }
        if current.equippedArmour == item.id { current.equippedArmour = nil }
        current.coin += max(item.price / 2, 1)
        state = current
        persist()
    }

    // MARK: - Inventory

    func equip(_ item: SRItem) {
        guard var current = state else { return }
        current.equip(item)
        state = current
        persist()
    }

    func unequip(_ item: SRItem) {
        guard var current = state else { return }
        current.unequip(item)
        state = current
        persist()
    }

    func use(_ item: SRItem) {
        guard var current = state, item.kind == .consumable, current.has(item: item.id) else { return }
        current.health = min(current.health + item.healing, current.maxHealth)
        current.inventory.removeAll { $0 == item.id }
        state = current
        persist()
    }

    func spendPoint(on skill: SRSkill) {
        guard var current = state else { return }
        current.spendPoint(on: skill)
        state = current
        persist()
    }

    // MARK: - Combat

    func startCombat(_ encounterID: String) {
        guard let content = content,
              let encounter = content.encounter(encounterID),
              let current = state else { return }
        closeConversation()
        combat = SRCombat(encounter: encounter, content: content, state: current)
    }

    /// Folds the fight's result back into the world and clears the board.
    func concludeCombat() {
        guard let fight = combat, var current = state else { return }

        if let player = fight.player {
            current.health = max(player.health, 0)
        }

        var deferred: [SRSaveState.Deferred] = []
        switch fight.outcome {
        case .victory:
            deferred = current.apply(fight.encounter.victoryEffects)
        case .defeat:
            deferred = current.apply(fight.encounter.defeatEffects)
        case .fled, .ongoing:
            break
        }

        state = current
        combat = nil
        resolve(deferred)

        // Dying with nothing else to say ends the run.
        if var now = state, now.isDead, ending == nil {
            now.flags.insert("died")
            state = now
            finish(endingID: "ending_dead")
        }
        persist()
    }

    // MARK: - Endings

    /// Picks the first ending whose requirements hold, so authoring order is
    /// the priority order.
    func resolveEnding() -> SREnding? {
        guard let content = content, let state = state else { return nil }
        return content.allEndings.first { state.satisfies($0.requirements) }
    }

    func finish(endingID: String?) {
        guard var current = state, let content = content else { return }
        let resolved: SREnding?
        if let endingID = endingID {
            resolved = content.ending(endingID) ?? resolveEnding()
        } else {
            resolved = resolveEnding()
        }
        guard let outcome = resolved else { return }

        current.endingID = outcome.id
        state = current
        ending = outcome
        recordEndingSeen(outcome.id)
        persist()
    }

    func epilogues(for ending: SREnding) -> [SREpilogue] {
        guard let state = state else { return [] }
        return ending.allEpilogues.filter { state.satisfies($0.requirements) }
    }

    // MARK: - Persistence

    private func persist() {
        guard let state = state else { return }
        store.save(state)
    }

    private func bumpGamesPlayed() {
        let played = UserDefaults.standard.integer(forKey: SRGameLogic.gamesPlayedKey)
        UserDefaults.standard.set(played + 1, forKey: SRGameLogic.gamesPlayedKey)
    }

    private func recordEndingSeen(_ id: String) {
        var seen = Set(UserDefaults.standard.stringArray(forKey: SRGameLogic.endingsSeenKey) ?? [])
        seen.insert(id)
        UserDefaults.standard.set(Array(seen).sorted(), forKey: SRGameLogic.endingsSeenKey)
    }

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: gamesPlayedKey)
    }

    static var endingsSeen: Int {
        (UserDefaults.standard.stringArray(forKey: endingsSeenKey) ?? []).count
    }
}
