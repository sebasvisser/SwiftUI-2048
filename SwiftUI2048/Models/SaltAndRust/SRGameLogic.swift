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

    // MARK: - Persistence keys

    private static let endingsSeenKey = "SaltAndRustEndingsSeen"
    private static let gamesPlayedKey = "SaltAndRustGamesPlayed"

    // MARK: - State

    private(set) var content: SRContent?
    private(set) var state: SRSaveState?
    private(set) var loadError: String?

    /// Non-nil while a conversation is open.
    private(set) var currentLine: SRLine?
    private(set) var currentSpeaker: SRNPC?

    private var currentDialogue: SRDialogue?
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

    var currentNode: SRNode? {
        guard let content = content, let state = state else { return nil }
        return content.node(state.nodeID)
    }

    /// NPCs standing in the current node.
    var presentNPCs: [SRNPC] {
        guard let content = content, let node = currentNode else { return [] }
        return node.npcIDs.compactMap { content.npc($0) }
    }

    /// Exits whose requirements are met. Unmet exits are hidden entirely —
    /// the map grows as the player learns, rather than taunting them.
    var availableExits: [SRExit] {
        guard let state = state, let node = currentNode else { return [] }
        return node.allExits.filter { state.satisfies($0.requirements) }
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

    // MARK: - Lifecycle

    func newGame() {
        guard let content = content else { return }
        state = SRSaveState(startNode: content.startNode)
        closeConversation()
        bumpGamesPlayed()
        persist()
    }

    @discardableResult
    func continueGame() -> Bool {
        switch store.load() {
        case .loaded(let saved):
            state = saved
            closeConversation()
            return true
        case .empty, .incompatible, .corrupt:
            return false
        }
    }

    func abandonRun() {
        state = nil
        closeConversation()
        store.delete()
    }

    // MARK: - World

    func travel(to nodeID: String) {
        guard var current = state, content?.node(nodeID) != nil else { return }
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

    /// Applies an option's effects and advances (or ends) the conversation.
    func choose(_ presented: PresentedOption) {
        guard presented.isAvailable, var current = state else { return }

        let option = presented.option
        current.apply(option.appliedEffects)
        state = current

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

    // MARK: - Character

    func spendPoint(on skill: SRSkill) {
        guard var current = state else { return }
        current.spendPoint(on: skill)
        state = current
        persist()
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

    static var gamesPlayed: Int {
        UserDefaults.standard.integer(forKey: gamesPlayedKey)
    }

    static var endingsSeen: Int {
        UserDefaults.standard.integer(forKey: endingsSeenKey)
    }
}
