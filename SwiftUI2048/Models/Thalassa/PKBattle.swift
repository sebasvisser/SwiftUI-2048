//
//  PKBattle.swift
//  SwiftUI2048
//
//  Thalassa — turn-based battle.
//
//  The rules are a pure function of (state, content, random source). Damage,
//  the type chart, capture odds and the opponent's choice of move are all
//  computed by static functions with no hidden state, so a test can assert an
//  exact number rather than a range.
//
//  Randomness enters in exactly three places — damage variance, accuracy, and
//  the capture roll — and always through the injected source.
//

import Foundation
import Observation

// MARK: - Battle maths, separated out so it can be tested without a battle

enum PKRules {

    /// Damage variance, as percentages. Narrow on purpose: a wide spread makes a
    /// small roster feel arbitrary rather than tactical.
    static let minimumVariance = 85
    static let maximumVariance = 100

    /// The classic shape: level and power scale the hit, defence divides it, and
    /// a floor of one means nothing is ever completely immune to a hit that
    /// landed. Integer arithmetic throughout so results are exactly reproducible.
    static func damage(level: Int,
                       power: Int,
                       attack: Int,
                       defence: Int,
                       typePercent: Int,
                       sameTypeBonus: Bool,
                       variance: Int) -> Int {
        guard power > 0, typePercent > 0 else { return 0 }

        let base = ((2 * level / 5 + 2) * power * max(attack, 1) / max(defence, 1)) / 50 + 2
        var total = base * typePercent / 100
        if sameTypeBonus { total = total * 3 / 2 }
        total = total * variance / 100
        return max(1, total)
    }

    /// Capture odds as a percentage. Weakening the target matters far more than
    /// the snare used, which is what makes fighting before catching the correct
    /// play rather than an optional one.
    static func capturePercent(catchRate: Int,
                               health: Int,
                               maxHealth: Int,
                               snarePower: Int,
                               level: Int) -> Int {
        guard maxHealth > 0 else { return 0 }
        let healthFactor = (3 * maxHealth - 2 * max(health, 0)) * 100 / (3 * maxHealth)
        let levelPenalty = max(40, 100 - level)
        let raw = catchRate * healthFactor / 100 * snarePower / 100 * levelPenalty / 100
        return min(95, max(5, raw))
    }

    /// Experience for a win. Scales with the loser's level so grinding on weak
    /// creatures stops paying.
    static func experience(defeatedLevel: Int, isTrainer: Bool) -> Int {
        let base = defeatedLevel * defeatedLevel / 2 + defeatedLevel * 3
        return isTrainer ? base * 3 / 2 : base
    }

    /// The opponent picks the move with the highest expected damage, using the
    /// average variance so its choice is deterministic given the board. It is not
    /// trying to be clever; it is trying to be consistent, which is what makes a
    /// fight solvable.
    static func bestMove(for attacker: PKCreature,
                         species: PKSpecies,
                         against defender: PKCreature,
                         defenderSpecies: PKSpecies,
                         content: PKContent) -> PKMove? {
        let usable = species.movesKnown(atLevel: attacker.level)
            .compactMap { content.move($0) }
            .filter { (attacker.moveUses[$0.id] ?? 0) > 0 }

        guard !usable.isEmpty else { return nil }

        let averageVariance = (minimumVariance + maximumVariance) / 2

        return usable.max { first, second in
            expected(first, attacker, species, defender, defenderSpecies, content, averageVariance)
                < expected(second, attacker, species, defender, defenderSpecies, content, averageVariance)
        }
    }

    private static func expected(_ move: PKMove,
                                 _ attacker: PKCreature,
                                 _ species: PKSpecies,
                                 _ defender: PKCreature,
                                 _ defenderSpecies: PKSpecies,
                                 _ content: PKContent,
                                 _ variance: Int) -> Int {
        let raw = damage(level: attacker.level,
                         power: move.power,
                         attack: attacker.attack(species),
                         defence: defender.defence(defenderSpecies),
                         typePercent: content.typeChart.percent(attacker: move.type,
                                                                defenders: defenderSpecies.types),
                         sameTypeBonus: species.types.contains(move.type),
                         variance: variance)
        return raw * move.accuracy / 100
    }
}

// MARK: - Battle

@Observable
final class PKBattle {

    enum Outcome: Equatable {
        case ongoing
        case won
        case lost
        case caught(PKCreature)
        case fled
    }

    enum Opponent: Equatable {
        case wild
        case trainer(String)

        var isTrainer: Bool {
            if case .trainer = self { return true }
            return false
        }
    }

    let content: PKContent
    let opponent: Opponent
    private let random: TMRandomSource

    private(set) var playerParty: [PKCreature]
    private(set) var playerIndex: Int
    private(set) var enemyTeam: [PKCreature]
    private(set) var enemyIndex: Int

    private(set) var outcome: Outcome = .ongoing
    private(set) var log: [String] = []
    private(set) var turn: Int = 1
    /// Awarded on a win, accumulated as enemies faint.
    private(set) var experienceEarned: Int = 0

    init?(party: [PKCreature],
          enemies: [PKCreature],
          opponent: Opponent,
          content: PKContent,
          random: TMRandomSource) {
        guard let lead = party.firstIndex(where: { !$0.isFainted }),
              let firstEnemy = enemies.firstIndex(where: { !$0.isFainted })
        else { return nil }

        self.content = content
        self.opponent = opponent
        self.random = random
        self.playerParty = party
        self.playerIndex = lead
        self.enemyTeam = enemies
        self.enemyIndex = firstEnemy
    }

    // MARK: Accessors

    var player: PKCreature { playerParty[playerIndex] }
    var enemy: PKCreature { enemyTeam[enemyIndex] }

    var playerSpecies: PKSpecies? { content.species(player.species) }
    var enemySpecies: PKSpecies? { content.species(enemy.species) }

    var canFlee: Bool { !opponent.isTrainer }

    var availableMoves: [PKMove] {
        guard let species = playerSpecies else { return [] }
        return species.movesKnown(atLevel: player.level).compactMap { content.move($0) }
    }

    func uses(of move: PKMove) -> Int { player.moveUses[move.id] ?? 0 }

    /// What the player's move would do to the current enemy, for the UI to show
    /// before committing. Effectiveness must be visible, not guessed.
    func effectiveness(of move: PKMove) -> Int {
        guard let enemySpecies else { return PKTypeChart.neutral }
        return content.typeChart.percent(attacker: move.type, defenders: enemySpecies.types)
    }

    // MARK: Player actions

    /// One exchange: both sides act, faster first, ties to the player.
    func useMove(_ move: PKMove) {
        guard outcome == .ongoing, uses(of: move) > 0 else { return }
        playerParty[playerIndex].moveUses[move.id] = uses(of: move) - 1

        guard let mySpecies = playerSpecies, let theirSpecies = enemySpecies else { return }

        let playerFirst = player.speed(mySpecies) >= enemy.speed(theirSpecies)

        if playerFirst {
            resolvePlayerMove(move)
            guard outcome == .ongoing else { return }
            resolveEnemyMove()
        } else {
            resolveEnemyMove()
            guard outcome == .ongoing else { return }
            resolvePlayerMove(move)
        }

        if outcome == .ongoing { turn += 1 }
    }

    /// `power` overrides the item's own, so the run's favours can weight a
    /// snare without the battle knowing what a favour is.
    func attemptCapture(with item: PKItem, power: Int? = nil) -> Bool {
        guard outcome == .ongoing, !opponent.isTrainer,
              let species = enemySpecies else { return false }

        let odds = PKRules.capturePercent(catchRate: species.catchRate,
                                          health: enemy.health,
                                          maxHealth: enemy.maxHealth(species),
                                          snarePower: power ?? item.power,
                                          level: enemy.level)

        if random.chance(odds) {
            log.append("\(species.name) is caught.")
            outcome = .caught(enemy)
            return true
        }

        log.append("\(species.name) breaks free.")
        resolveEnemyMove()
        if outcome == .ongoing { turn += 1 }
        return false
    }

    /// Swapping costs the turn, which is what makes a bad matchup a real problem
    /// rather than a free correction.
    @discardableResult
    func switchTo(_ index: Int) -> Bool {
        guard outcome == .ongoing,
              playerParty.indices.contains(index),
              index != playerIndex,
              !playerParty[index].isFainted else { return false }

        playerIndex = index
        if let species = playerSpecies {
            log.append("\(player.displayName(species)) steps up.")
        }
        resolveEnemyMove()
        if outcome == .ongoing { turn += 1 }
        return true
    }

    @discardableResult
    func flee() -> Bool {
        guard outcome == .ongoing, canFlee else { return false }
        outcome = .fled
        log.append("You back off.")
        return true
    }

    /// Called when the lead faints and the player picks a replacement.
    @discardableResult
    func sendOut(_ index: Int) -> Bool {
        guard outcome == .ongoing,
              playerParty.indices.contains(index),
              !playerParty[index].isFainted else { return false }
        playerIndex = index
        return true
    }

    var needsReplacement: Bool {
        outcome == .ongoing && player.isFainted
    }

    // MARK: Resolution

    private func resolvePlayerMove(_ move: PKMove) {
        guard let mySpecies = playerSpecies, let theirSpecies = enemySpecies else { return }

        guard random.chance(move.accuracy) else {
            log.append("\(player.displayName(mySpecies)) misses.")
            return
        }

        let dealt = PKRules.damage(
            level: player.level,
            power: move.power,
            attack: player.attack(mySpecies),
            defence: enemy.defence(theirSpecies),
            typePercent: content.typeChart.percent(attacker: move.type, defenders: theirSpecies.types),
            sameTypeBonus: mySpecies.types.contains(move.type),
            variance: random.int(in: PKRules.minimumVariance...PKRules.maximumVariance)
        )

        enemyTeam[enemyIndex].health = max(0, enemy.health - dealt)
        log.append("\(player.displayName(mySpecies)) uses \(move.name) for \(dealt).")
        if let note = PKTypeChart.label(for: content.typeChart.percent(attacker: move.type,
                                                                      defenders: theirSpecies.types)) {
            log.append(note + ".")
        }

        if enemy.isFainted {
            log.append("\(theirSpecies.name) is down.")
            experienceEarned += PKRules.experience(defeatedLevel: enemy.level,
                                                   isTrainer: opponent.isTrainer)
            advanceEnemy()
        }
    }

    private func advanceEnemy() {
        if let next = enemyTeam.firstIndex(where: { !$0.isFainted }) {
            enemyIndex = next
            if let species = content.species(enemyTeam[next].species) {
                log.append("\(species.name) comes forward.")
            }
        } else {
            outcome = .won
        }
    }

    private func resolveEnemyMove() {
        guard outcome == .ongoing,
              let theirSpecies = enemySpecies,
              let mySpecies = playerSpecies else { return }

        guard let move = PKRules.bestMove(for: enemy, species: theirSpecies,
                                          against: player, defenderSpecies: mySpecies,
                                          content: content) else {
            log.append("\(theirSpecies.name) hesitates.")
            return
        }

        enemyTeam[enemyIndex].moveUses[move.id] = (enemy.moveUses[move.id] ?? 0) - 1

        guard random.chance(move.accuracy) else {
            log.append("\(theirSpecies.name) misses.")
            return
        }

        let dealt = PKRules.damage(
            level: enemy.level,
            power: move.power,
            attack: enemy.attack(theirSpecies),
            defence: player.defence(mySpecies),
            typePercent: content.typeChart.percent(attacker: move.type, defenders: mySpecies.types),
            sameTypeBonus: theirSpecies.types.contains(move.type),
            variance: random.int(in: PKRules.minimumVariance...PKRules.maximumVariance)
        )

        playerParty[playerIndex].health = max(0, player.health - dealt)
        log.append("\(theirSpecies.name) uses \(move.name) for \(dealt).")

        if player.isFainted {
            log.append("\(player.displayName(mySpecies)) is down.")
            if !playerParty.contains(where: { !$0.isFainted }) {
                outcome = .lost
            }
        }
    }
}
