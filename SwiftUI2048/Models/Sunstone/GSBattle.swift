//
//  GSBattle.swift
//  SwiftUI2048
//
//  Sunstone — turn-based combat for a party.
//
//  The same four abilities that clear a path outside are the spells here, spent
//  from a shared-per-character Ether pool. An enemy weak to Scorch is weak to
//  the thing you used to burn a barrier ten minutes ago, which is the whole
//  reason the two halves of the game are worth building together.
//
//  As in Thalassa the arithmetic lives in static pure functions and the only
//  randomness is injected, so a seeded test sees exact numbers.
//

import Foundation
import Observation

// MARK: - Rules

enum GSRules {

    static let minimumVariance = 90
    static let maximumVariance = 110

    static func damage(power: Int,
                       attack: Int,
                       defence: Int,
                       weak: Bool,
                       resisted: Bool,
                       variance: Int) -> Int {
        guard power > 0 else { return 0 }
        var total = (power * max(attack, 1)) / max(defence, 1)
        if weak { total *= 2 }
        if resisted { total /= 2 }
        total = total * variance / 100
        return max(1, total)
    }

    /// Elemental damage counts the ability against the enemy's weakness. A plain
    /// attack has no ability, so it is never weak or resisted — which is what
    /// keeps a basic swing useful when Ether runs out.
    static func multiplier(of move: GSMove, against enemy: GSEnemy) -> (weak: Bool, resisted: Bool) {
        guard let ability = move.ability else { return (false, false) }
        return (enemy.weakTo == ability, enemy.resists == ability)
    }
}

// MARK: - Combatants

struct GSCombatant: Identifiable, Equatable, Sendable {
    let id: String
    let name: String
    var health: Int
    let maxHealth: Int
    var ether: Int
    let maxEther: Int
    let attack: Int
    let defence: Int
    let speed: Int
    let moves: [String]
    let isAlly: Bool
    var art: String?
    /// Enemy only.
    var weakTo: GSAbility?
    var resists: GSAbility?

    var isDown: Bool { health <= 0 }
}

// MARK: - Battle

@Observable
final class GSBattle {

    enum Outcome: Equatable {
        case ongoing
        case won
        case lost
    }

    let content: GSContent
    let encounter: GSEncounter
    private let random: TMRandomSource

    private(set) var allies: [GSCombatant]
    private(set) var enemies: [GSCombatant]
    private(set) var outcome: Outcome = .ongoing
    private(set) var log: [String] = []
    private(set) var round: Int = 1

    /// Whose turn it is among the allies still standing. Enemies act as a block
    /// once every ally has moved, which keeps a four-versus-four round readable.
    private(set) var activeAllyIndex: Int = 0

    init?(party: [GSFighter],
          encounter: GSEncounter,
          content: GSContent,
          random: TMRandomSource) {
        let living = party.filter { $0.maxHealth > 0 }
        let roster = encounter.enemies.compactMap { content.enemy($0) }
        guard !living.isEmpty, !roster.isEmpty else { return nil }

        self.content = content
        self.encounter = encounter
        self.random = random
        self.allies = living.map {
            GSCombatant(id: $0.id, name: $0.name, health: $0.maxHealth, maxHealth: $0.maxHealth,
                        ether: $0.maxEther, maxEther: $0.maxEther, attack: $0.attack,
                        defence: $0.defence, speed: $0.speed, moves: $0.moves,
                        isAlly: true, art: $0.art)
        }
        self.enemies = roster.enumerated().map { index, enemy in
            GSCombatant(id: "\(enemy.id)#\(index)", name: enemy.name, health: enemy.health,
                        maxHealth: enemy.health, ether: 0, maxEther: 0, attack: enemy.attack,
                        defence: enemy.defence, speed: enemy.speed, moves: enemy.moves,
                        isAlly: false, art: enemy.art,
                        weakTo: enemy.weakTo, resists: enemy.resists)
        }
        self.activeAllyIndex = self.allies.firstIndex { !$0.isDown } ?? 0
    }

    /// Carries a wound in from the world. Clamped, and never to zero — a fight
    /// that begins with a party member already down would be unwinnable through
    /// no decision the player made.
    func setHealth(of index: Int, to value: Int) {
        guard allies.indices.contains(index) else { return }
        allies[index].health = min(allies[index].maxHealth, max(1, value))
    }

    // MARK: Queries

    var activeAlly: GSCombatant? {
        allies.indices.contains(activeAllyIndex) ? allies[activeAllyIndex] : nil
    }

    var livingEnemies: [GSCombatant] { enemies.filter { !$0.isDown } }
    var livingAllies: [GSCombatant] { allies.filter { !$0.isDown } }

    var availableMoves: [GSMove] {
        guard let ally = activeAlly else { return [] }
        return ally.moves.compactMap { content.move($0) }
    }

    func canAfford(_ move: GSMove) -> Bool {
        (activeAlly?.ether ?? 0) >= move.cost
    }

    /// What this move would do to that enemy, so the player can see the matchup
    /// before committing rather than after.
    func note(for move: GSMove, against enemy: GSCombatant) -> String? {
        guard let ability = move.ability else { return nil }
        if enemy.weakTo == ability { return "Weak to \(ability.displayName)" }
        if enemy.resists == ability { return "Resists \(ability.displayName)" }
        return nil
    }

    // MARK: Player actions

    /// `target` is an enemy id for an attack, an ally id for a heal.
    func use(_ move: GSMove, on target: String?) {
        guard outcome == .ongoing,
              let index = allies.indices.contains(activeAllyIndex) ? activeAllyIndex : nil,
              !allies[index].isDown,
              canAfford(move) else { return }

        allies[index].ether -= move.cost

        if move.healing > 0 {
            heal(from: index, move: move, targetID: target)
        } else if move.isSweep {
            for enemyIndex in enemies.indices where !enemies[enemyIndex].isDown {
                strike(from: allies[index], to: enemyIndex, move: move)
            }
        } else if let targetID = target,
                  let enemyIndex = enemies.firstIndex(where: { $0.id == targetID && !$0.isDown }) {
            strike(from: allies[index], to: enemyIndex, move: move)
        } else if let enemyIndex = enemies.firstIndex(where: { !$0.isDown }) {
            strike(from: allies[index], to: enemyIndex, move: move)
        }

        if livingEnemies.isEmpty {
            outcome = .won
            log.append("The way is clear.")
            return
        }
        advanceTurn()
    }

    private func heal(from index: Int, move: GSMove, targetID: String?) {
        let targetIndex = allies.firstIndex { $0.id == targetID && !$0.isDown }
            ?? allies.indices.filter { !allies[$0].isDown }
                .min { allies[$0].health < allies[$1].health }
            ?? index
        let before = allies[targetIndex].health
        allies[targetIndex].health = min(allies[targetIndex].maxHealth, before + move.healing)
        log.append("\(allies[index].name) uses \(move.name). "
                   + "\(allies[targetIndex].name) recovers \(allies[targetIndex].health - before).")
    }

    private func strike(from attacker: GSCombatant, to enemyIndex: Int, move: GSMove) {
        let target = enemies[enemyIndex]
        let weak = move.ability != nil && target.weakTo == move.ability
        let resisted = move.ability != nil && target.resists == move.ability

        let dealt = GSRules.damage(power: move.power, attack: attacker.attack,
                                   defence: target.defence, weak: weak, resisted: resisted,
                                   variance: random.int(in: GSRules.minimumVariance...GSRules.maximumVariance))

        enemies[enemyIndex].health = max(0, target.health - dealt)
        log.append("\(attacker.name) uses \(move.name) on \(target.name) for \(dealt).")
        if weak { log.append("It is weak to \(move.ability!.displayName).") }
        if resisted { log.append("It shrugs most of it off.") }
        if enemies[enemyIndex].isDown { log.append("\(target.name) falls.") }
    }

    func defend() {
        guard outcome == .ongoing, allies.indices.contains(activeAllyIndex) else { return }
        // Standing down restores Ether, which is what makes a long fight a
        // question of pacing rather than a race to spend everything at once.
        allies[activeAllyIndex].ether = min(allies[activeAllyIndex].maxEther,
                                            allies[activeAllyIndex].ether + 3)
        log.append("\(allies[activeAllyIndex].name) holds and gathers.")
        advanceTurn()
    }

    // MARK: Turn order

    private func advanceTurn() {
        var next = activeAllyIndex + 1
        while next < allies.count, allies[next].isDown { next += 1 }

        if next < allies.count {
            activeAllyIndex = next
            return
        }
        runEnemyRound()
    }

    /// Every enemy acts, fastest first, ties broken by roster order so a board
    /// always plays out the same way.
    private func runEnemyRound() {
        let order = enemies.indices
            .filter { !enemies[$0].isDown }
            .sorted { lhs, rhs in
                enemies[lhs].speed == enemies[rhs].speed
                    ? lhs < rhs
                    : enemies[lhs].speed > enemies[rhs].speed
            }

        for index in order {
            guard outcome == .ongoing, !enemies[index].isDown else { continue }
            guard let targetIndex = weakestLivingAlly() else { break }

            let move = enemies[index].moves.compactMap { content.move($0) }
                .max { $0.power < $1.power }
                ?? GSMove(id: "swing", name: "Swing", ability: nil, power: 12, cost: 0,
                          sweeps: nil, heal: nil, blurb: "")

            let dealt = GSRules.damage(power: move.power, attack: enemies[index].attack,
                                       defence: allies[targetIndex].defence,
                                       weak: false, resisted: false,
                                       variance: random.int(in: GSRules.minimumVariance...GSRules.maximumVariance))

            allies[targetIndex].health = max(0, allies[targetIndex].health - dealt)
            log.append("\(enemies[index].name) uses \(move.name) on \(allies[targetIndex].name) for \(dealt).")
            if allies[targetIndex].isDown {
                log.append("\(allies[targetIndex].name) goes down.")
            }
        }

        if livingAllies.isEmpty {
            outcome = .lost
            return
        }

        round += 1
        activeAllyIndex = allies.firstIndex { !$0.isDown } ?? 0
    }

    /// Enemies go for whoever is closest to falling, which makes healing a real
    /// decision rather than an afterthought.
    private func weakestLivingAlly() -> Int? {
        allies.indices.filter { !allies[$0].isDown }
            .min { allies[$0].health < allies[$1].health }
    }
}
