//
//  TMDialogue.swift
//  SwiftUI2048
//
//  Conversation for the tilemap games, shaped after Salt and Rust's system —
//  the one part of that game everybody agrees works.
//
//  A dialogue is a graph of lines; an option can require flags and apply
//  effects; a locked option stays visible with its requirement showing, because
//  seeing the door you cannot open yet is content. Conditions here are flags
//  only: Thalassa and Sunstone have no skills, and inventing a stat system for
//  them would be the tail wagging the dog.
//
//  All of it is JSON. A line of dialogue must never require a recompile.
//

import Foundation
import Observation

// MARK: - Content

struct TMDialogueOption: Codable, Equatable, Sendable, Identifiable {
    let id: String
    let text: String
    /// Flags that must all be set for the option to be selectable. It stays
    /// visible either way, greyed, with `hint` explaining itself.
    let requires: [String]?
    /// Shown on a locked option — "She would need to trust you more."
    let hint: String?
    /// Flags set by choosing this.
    let sets: [String]?
    /// Next line id; nil ends the conversation.
    let next: String?

    var requirements: [String] { requires ?? [] }
    var setsFlags: [String] { sets ?? [] }
}

struct TMDialogueLine: Codable, Equatable, Sendable, Identifiable {
    let id: String
    /// Speaker display name; nil is narration.
    let speaker: String?
    let text: String
    let options: [TMDialogueOption]?

    var allOptions: [TMDialogueOption] { options ?? [] }
}

struct TMDialogue: Codable, Equatable, Sendable, Identifiable {
    let id: String
    /// Entry line, chosen by the first matching gate — how a character says
    /// something different once you have done the thing.
    let entries: [TMDialogueEntry]
    let lines: [TMDialogueLine]

    func line(_ id: String) -> TMDialogueLine? {
        lines.first { $0.id == id }
    }

    /// The first entry whose flags all hold wins, so order the specific ones
    /// before the general ones — the same rule endings already use.
    func entryLine(flags: Set<String>) -> TMDialogueLine? {
        for entry in entries where entry.requirements.allSatisfy(flags.contains) {
            return line(entry.line)
        }
        return nil
    }
}

struct TMDialogueEntry: Codable, Equatable, Sendable {
    let line: String
    let requires: [String]?
    var requirements: [String] { requires ?? [] }
}

// MARK: - Runner

/// Holds one conversation while it happens. The host game supplies the flags
/// and hears about the ones a choice sets; nothing here knows what a flag means.
@Observable
final class TMDialogueRunner {

    struct PresentedOption: Identifiable, Equatable {
        let option: TMDialogueOption
        let isAvailable: Bool
        var id: String { option.id }
        var text: String { option.text }
        var hint: String? { isAvailable ? nil : option.hint }
    }

    private(set) var dialogue: TMDialogue?
    private(set) var line: TMDialogueLine?
    private(set) var speakerName: String?

    /// Called with each flag a chosen option sets.
    var onSetFlag: ((String) -> Void)?
    /// Called when the conversation ends, however it ends.
    var onEnd: (() -> Void)?

    var isActive: Bool { line != nil }

    func begin(_ dialogue: TMDialogue, speaker: String?, flags: Set<String>) {
        guard let entry = dialogue.entryLine(flags: flags) else { return }
        self.dialogue = dialogue
        self.speakerName = speaker
        self.line = entry
    }

    func options(flags: Set<String>) -> [PresentedOption] {
        (line?.allOptions ?? []).map { option in
            PresentedOption(option: option,
                            isAvailable: option.requirements.allSatisfy(flags.contains))
        }
    }

    func choose(_ presented: PresentedOption) {
        guard presented.isAvailable, let option = line?.allOptions.first(where: { $0.id == presented.id })
        else { return }

        for flag in option.setsFlags {
            onSetFlag?(flag)
        }
        if let next = option.next, let nextLine = dialogue?.line(next) {
            line = nextLine
        } else {
            end()
        }
    }

    func end() {
        dialogue = nil
        line = nil
        speakerName = nil
        onEnd?()
    }

    // MARK: Integrity

    /// Everything wrong with a dialogue, in words — the map-validator trick
    /// applied to conversation. A `next` to nowhere fails at the worst moment
    /// otherwise, mid-sentence, in front of the player.
    static func integrityProblems(in dialogue: TMDialogue) -> [String] {
        var problems: [String] = []
        let ids = Set(dialogue.lines.map(\.id))

        if dialogue.entries.isEmpty {
            problems.append("\(dialogue.id): no entry lines")
        }
        for entry in dialogue.entries where !ids.contains(entry.line) {
            problems.append("\(dialogue.id): entry points at missing line '\(entry.line)'")
        }
        // The last entry must be unconditional or a new player can meet silence.
        if let last = dialogue.entries.last, !last.requirements.isEmpty {
            problems.append("\(dialogue.id): no unconditional entry — a fresh save has nothing to say")
        }
        for line in dialogue.lines {
            for option in line.allOptions {
                if let next = option.next, !ids.contains(next) {
                    problems.append("\(dialogue.id)/\(line.id): option '\(option.id)' goes to missing '\(next)'")
                }
                if !option.requirements.isEmpty && (option.hint ?? "").isEmpty {
                    problems.append("\(dialogue.id)/\(line.id): locked option '\(option.id)' has no hint")
                }
            }
        }
        return problems
    }
}
