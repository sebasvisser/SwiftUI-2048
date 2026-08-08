//
//  SRCombat.swift
//  SwiftUI2048
//
//  Salt and Rust — tactical combat on a small grid.
//
//  There are no dice here either. Damage is arithmetic, enemy moves are a
//  fixed rule, and ties break by index. A fight is therefore a puzzle with a
//  correct answer rather than a slot machine, which is what lets combat be
//  rare and lethal without being unfair.
//

import Foundation
import Observation

struct SRCombatCell: Equatable, Hashable, Sendable {
    var col: Int
    var row: Int

    func manhattan(to other: SRCombatCell) -> Int {
        abs(col - other.col) + abs(row - other.row)
    }
}

struct SRCombatant: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    let icon: String
    /// Purely for drawing. Nothing in this file reads it.
    var art: String?
    var health: Int
    let maxHealth: Int
    let damage: Int
    let soak: Int
    var cell: SRCombatCell
    let isPlayer: Bool

    var isAlive: Bool { health > 0 }
}

/// One thing that happened, so the view can narrate the round.
enum SRCombatEvent: Equatable, Sendable {
    case moved(String, SRCombatCell)
    case struck(attacker: String, defender: String, amount: Int)
    case blocked(attacker: String, defender: String)
    case died(String)
    case playerFled
}

@Observable
final class SRCombat {

    static let columns = 6
    static let rows = 5
    static let actionPoints = 2

    enum Outcome: Equatable {
        case ongoing
        case victory
        case defeat
        case fled
    }

    let encounter: SREncounter
    private(set) var combatants: [SRCombatant]
    private(set) var outcome: Outcome = .ongoing
    private(set) var remainingAP: Int
    private(set) var log: [String] = []
    private(set) var round: Int = 1
    /// True until the player takes their first action, while fleeing is free.
    private(set) var canStillFlee: Bool

    init(encounter: SREncounter, content: SRContent, state: SRSaveState) {
        self.encounter = encounter
        self.remainingAP = SRCombat.actionPoints
        self.canStillFlee = encounter.fleeable

        let weapon = state.equippedWeapon.flatMap { content.item($0) }
        let armour = state.equippedArmour.flatMap { content.item($0) }

        // A bare fist is 2; nerve adds weight behind whatever you swing.
        let playerDamage = 2 + (weapon?.strength ?? 0) + max(0, state.skill(.nerve) - 1)

        var roster: [SRCombatant] = [
            SRCombatant(id: "player",
                        name: "You",
                        icon: "figure.stand",
                        health: state.health,
                        maxHealth: state.maxHealth,
                        damage: playerDamage,
                        soak: armour?.strength ?? 0,
                        cell: SRCombatCell(col: 0, row: SRCombat.rows / 2),
                        isPlayer: true)
        ]

        for (index, spawn) in encounter.spawns.enumerated() {
            guard let enemy = content.enemy(spawn.enemy) else { continue }
            roster.append(
                SRCombatant(id: "\(enemy.id)#\(index)",
                            name: enemy.name,
                            icon: enemy.icon,
                            art: enemy.art,
                            health: enemy.health,
                            maxHealth: enemy.health,
                            damage: enemy.damage,
                            soak: enemy.soak,
                            cell: SRCombatCell(col: min(max(spawn.col, 0), SRCombat.columns - 1),
                                               row: min(max(spawn.row, 0), SRCombat.rows - 1)),
                            isPlayer: false)
            )
        }
        self.combatants = roster
    }

    // MARK: - Queries

    var player: SRCombatant? { combatants.first { $0.isPlayer } }

    var livingEnemies: [SRCombatant] { combatants.filter { !$0.isPlayer && $0.isAlive } }

    func combatant(at cell: SRCombatCell) -> SRCombatant? {
        combatants.first { $0.isAlive && $0.cell == cell }
    }

    var isPlayerTurn: Bool { outcome == .ongoing }

    /// Cells the player can step to with the AP they have left. Movement is one
    /// cell per point and cannot pass through anybody.
    var reachableCells: [SRCombatCell] {
        guard let player = player, player.isAlive, remainingAP > 0 else { return [] }
        var frontier = [player.cell]
        var seen: Set<SRCombatCell> = [player.cell]
        var result: [SRCombatCell] = []

        for _ in 0..<remainingAP {
            var next: [SRCombatCell] = []
            for cell in frontier {
                for candidate in neighbours(of: cell) {
                    guard !seen.contains(candidate) else { continue }
                    guard combatant(at: candidate) == nil else { continue }
                    seen.insert(candidate)
                    result.append(candidate)
                    next.append(candidate)
                }
            }
            frontier = next
        }
        return result
    }

    var attackableTargets: [SRCombatant] {
        guard let player = player, player.isAlive, remainingAP > 0 else { return [] }
        return livingEnemies.filter { $0.cell.manhattan(to: player.cell) == 1 }
    }

    private func neighbours(of cell: SRCombatCell) -> [SRCombatCell] {
        [
            SRCombatCell(col: cell.col + 1, row: cell.row),
            SRCombatCell(col: cell.col - 1, row: cell.row),
            SRCombatCell(col: cell.col, row: cell.row + 1),
            SRCombatCell(col: cell.col, row: cell.row - 1),
        ].filter {
            $0.col >= 0 && $0.col < SRCombat.columns && $0.row >= 0 && $0.row < SRCombat.rows
        }
    }

    // MARK: - Player actions

    @discardableResult
    func move(to cell: SRCombatCell) -> [SRCombatEvent] {
        guard outcome == .ongoing,
              let index = combatants.firstIndex(where: { $0.isPlayer }),
              let player = player,
              remainingAP > 0,
              combatant(at: cell) == nil else { return [] }

        let distance = player.cell.manhattan(to: cell)
        guard distance > 0, distance <= remainingAP else { return [] }

        combatants[index].cell = cell
        remainingAP -= distance
        canStillFlee = false
        let events: [SRCombatEvent] = [.moved("You", cell)]
        record(events)
        endTurnIfSpent()
        return events
    }

    @discardableResult
    func attack(_ target: SRCombatant) -> [SRCombatEvent] {
        guard outcome == .ongoing,
              let player = player,
              remainingAP > 0,
              let targetIndex = combatants.firstIndex(where: { $0.id == target.id }),
              combatants[targetIndex].isAlive,
              combatants[targetIndex].cell.manhattan(to: player.cell) == 1 else { return [] }

        remainingAP -= 1
        canStillFlee = false

        var events: [SRCombatEvent] = []
        let dealt = max(player.damage - combatants[targetIndex].soak, 1)
        combatants[targetIndex].health -= dealt
        events.append(.struck(attacker: "You", defender: target.name, amount: dealt))

        if !combatants[targetIndex].isAlive {
            events.append(.died(target.name))
        }
        record(events)

        if livingEnemies.isEmpty {
            outcome = .victory
            return events
        }
        endTurnIfSpent()
        return events
    }

    @discardableResult
    func flee() -> Bool {
        guard outcome == .ongoing, canStillFlee else { return false }
        outcome = .fled
        record([.playerFled])
        return true
    }

    func endTurn() {
        guard outcome == .ongoing else { return }
        remainingAP = 0
        endTurnIfSpent()
    }

    // MARK: - Enemy turn

    private func endTurnIfSpent() {
        guard remainingAP <= 0, outcome == .ongoing else { return }
        runEnemyTurn()
        guard outcome == .ongoing else { return }
        remainingAP = SRCombat.actionPoints
        round += 1
    }

    /// Every enemy closes and swings. Deterministic, and in roster order, so a
    /// given board always plays out the same way.
    private func runEnemyTurn() {
        var events: [SRCombatEvent] = []

        for index in combatants.indices where !combatants[index].isPlayer {
            guard combatants[index].isAlive,
                  let playerIndex = combatants.firstIndex(where: { $0.isPlayer }),
                  combatants[playerIndex].isAlive else { continue }

            var points = SRCombat.actionPoints
            while points > 0 {
                let target = combatants[playerIndex].cell
                if combatants[index].cell.manhattan(to: target) == 1 {
                    let dealt = max(combatants[index].damage - combatants[playerIndex].soak, 1)
                    combatants[playerIndex].health -= dealt
                    events.append(.struck(attacker: combatants[index].name,
                                          defender: "You",
                                          amount: dealt))
                    points -= 1
                    if !combatants[playerIndex].isAlive { break }
                } else if let step = stepToward(target, from: combatants[index].cell) {
                    combatants[index].cell = step
                    events.append(.moved(combatants[index].name, step))
                    points -= 1
                } else {
                    break
                }
            }
        }

        record(events)

        if let player = player, !player.isAlive {
            outcome = .defeat
        }
    }

    /// One step along the axis with the greater gap, falling back to the other
    /// when the first is blocked. Ties prefer horizontal, always.
    private func stepToward(_ target: SRCombatCell, from origin: SRCombatCell) -> SRCombatCell? {
        let dCol = target.col - origin.col
        let dRow = target.row - origin.row

        var candidates: [SRCombatCell] = []
        let horizontal = SRCombatCell(col: origin.col + (dCol > 0 ? 1 : -1), row: origin.row)
        let vertical = SRCombatCell(col: origin.col, row: origin.row + (dRow > 0 ? 1 : -1))

        if abs(dCol) >= abs(dRow) {
            if dCol != 0 { candidates.append(horizontal) }
            if dRow != 0 { candidates.append(vertical) }
        } else {
            if dRow != 0 { candidates.append(vertical) }
            if dCol != 0 { candidates.append(horizontal) }
        }

        return candidates.first { candidate in
            candidate.col >= 0 && candidate.col < SRCombat.columns &&
            candidate.row >= 0 && candidate.row < SRCombat.rows &&
            combatant(at: candidate) == nil
        }
    }

    // MARK: - Narration

    private func record(_ events: [SRCombatEvent]) {
        for event in events {
            switch event {
            case .moved(let who, _):
                if who != "You" { log.append("\(who) closes in.") }
            case .struck(let attacker, let defender, let amount):
                log.append(attacker == "You"
                           ? "You hit \(defender) for \(amount)."
                           : "\(attacker) hits you for \(amount).")
            case .blocked(let attacker, let defender):
                log.append("\(attacker) glances off \(defender).")
            case .died(let who):
                log.append("\(who) goes down.")
            case .playerFled:
                log.append("You back away while you still can.")
            }
        }
        if log.count > 40 {
            log.removeFirst(log.count - 40)
        }
    }
}
