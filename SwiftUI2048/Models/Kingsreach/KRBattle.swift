//
//  KRBattle.swift
//  SwiftUI2048
//
//  Kingsreach — the battle.
//
//  Two armies of up to seven stacks on a 10x8 field, acting in initiative
//  order. As in Thalassa and Sunstone the arithmetic lives in static pure
//  functions over plain values and every roll comes from an injected
//  `TMRandomSource`, so a seeded test can assert an exact damage number and a
//  balance change is visible as a failing assertion rather than a vibe.
//
//  All of it is integer maths in percent. A stack that has taken damage is
//  described by (count, hit points left on the top creature), which is the same
//  pair the classic games use and the reason partial casualties feel fair.
//

import Foundation
import Observation

// MARK: - Field

enum KRField {
    static let columns = 10
    static let rows = 8

    static func contains(_ c: KRCoord) -> Bool {
        c.x >= 0 && c.y >= 0 && c.x < columns && c.y < rows
    }

    /// Starting rows for `n` stacks, centred vertically so a small army does not
    /// line up in the corner.
    static func startingRows(count: Int) -> [Int] {
        guard count > 0 else { return [] }
        let span = min(count, rows)
        let top = (rows - span) / 2
        return (0..<span).map { top + $0 }
    }
}

enum KRSide: Int, Codable, Hashable, Sendable {
    case attacker = 0, defender

    var other: KRSide { self == .attacker ? .defender : .attacker }

    var displayName: String { self == .attacker ? "Attacker" : "Defender" }
}

// MARK: - A unit on the field

struct KRBattleUnit: Identifiable, Hashable, Sendable {
    let id: Int
    let side: KRSide
    /// Which army slot it came from, so survivors go home to the right place.
    let slot: Int
    let creatureID: String

    var count: Int
    /// Hit points left on the top creature of the stack.
    var topHP: Int
    var position: KRCoord

    var hasActed = false
    var hasRetaliated = false
    var isDefending = false
    /// Spell buffs, expressed as flat additions for the whole battle.
    var defenceBonus = 0
    var speedBonus = 0
    var shotsLeft: Int

    var creature: KRCreature { KRCatalog.shared.creature(creatureID) ?? .placeholder }

    var isAlive: Bool { count > 0 }

    var speed: Int { max(1, creature.speed + speedBonus) }

    /// Total hit points remaining across the stack.
    var totalHP: Int {
        guard count > 0 else { return 0 }
        return (count - 1) * creature.hitPoints + topHP
    }

    var canShoot: Bool { creature.isRanged && shotsLeft > 0 }

    var displayName: String { creature.name }
}

extension KRCreature {
    /// Used only when content and code disagree, which a test asserts they don't.
    static let placeholder = KRCreature(
        id: "placeholder", name: "—", faction: "", tier: 1, upgraded: false,
        attack: 1, defence: 1, damage: [1, 1], hitPoints: 1, speed: 1,
        growth: 0, cost: KRPurse(), traits: [])
}

// MARK: - Rules

enum KRBattleRules {

    /// Attack and defence move damage by 5% up and 2.5% down per point, which
    /// is what makes a hero's primaries worth raising without letting a big
    /// number erase an army outright. Bounded at ×3 and ×0.3.
    static func damageMultiplierPercent(attack: Int, defence: Int) -> Int {
        if attack >= defence {
            return min(300, 100 + 5 * (attack - defence))
        } else {
            return max(30, 100 - (defence - attack) * 5 / 2)
        }
    }

    /// One stack's damage against another. `roll` is the per-creature damage
    /// roll, already drawn, so this function is pure and directly testable.
    static func damage(attacker: KRBattleUnit,
                       defender: KRBattleUnit,
                       attackSkill: Int,
                       defenceSkill: Int,
                       roll: Int,
                       tilesCharged: Int = 0,
                       isRangedShot: Bool = false,
                       meleePenalty: Bool = false,
                       lucky: Bool = false) -> Int {

        guard attacker.count > 0 else { return 0 }

        let attack = attacker.creature.attack + attackSkill
        var defence = defender.creature.defence + defenceSkill + defender.defenceBonus
        if defender.isDefending { defence += defender.creature.defence / 5 + 1 }
        if defender.creature.has(.shieldwall) { defence += 2 }

        var total = attacker.count * roll
        total = total * damageMultiplierPercent(attack: attack, defence: defence) / 100

        // A charge rewards crossing the field to land the blow.
        if attacker.creature.has(.charge), tilesCharged > 0 {
            total = total * min(150, 100 + 5 * tilesCharged) / 100
        }
        // A shooter forced into melee swings at half strength.
        if meleePenalty { total /= 2 }
        if lucky { total *= 2 }

        return max(1, total)
    }

    /// Applies damage and returns the surviving stack plus the casualties.
    static func applying(damage: Int, to unit: KRBattleUnit) -> (unit: KRBattleUnit, killed: Int) {
        var out = unit
        let hp = unit.creature.hitPoints
        let remaining = unit.totalHP - damage

        guard remaining > 0 else {
            out.count = 0
            out.topHP = 0
            return (out, unit.count)
        }

        // Ceiling division: one creature with a sliver of health is still alive.
        let newCount = (remaining + hp - 1) / hp
        out.count = newCount
        out.topHP = remaining - (newCount - 1) * hp
        return (out, unit.count - newCount)
    }

    /// Speed sets the order; ties break by side then slot so a round is
    /// reproducible rather than dictionary-ordered.
    static func initiativeOrder(_ units: [KRBattleUnit]) -> [Int] {
        units.filter(\.isAlive)
            .sorted {
                if $0.speed != $1.speed { return $0.speed > $1.speed }
                if $0.side != $1.side { return $0.side.rawValue < $1.side.rawValue }
                return $0.slot < $1.slot
            }
            .map(\.id)
    }

    /// Tiles a unit may reach. Fliers ignore other stacks; walkers path around
    /// them. The field has no terrain, so this is a plain breadth-first flood.
    static func reachable(unit: KRBattleUnit, units: [KRBattleUnit]) -> Set<KRCoord> {
        let occupied = Set(units.filter { $0.isAlive && $0.id != unit.id }.map(\.position))
        let range = unit.speed

        if unit.creature.isFlying {
            var out: Set<KRCoord> = []
            for y in 0..<KRField.rows {
                for x in 0..<KRField.columns {
                    let c = KRCoord(x: x, y: y)
                    guard !occupied.contains(c), unit.position.distance(to: c) <= range else { continue }
                    out.insert(c)
                }
            }
            return out
        }

        var frontier = [unit.position]
        var seen: Set<KRCoord> = [unit.position]
        var steps = 0
        while steps < range, !frontier.isEmpty {
            var next: [KRCoord] = []
            for tile in frontier {
                for n in tile.neighbours where KRField.contains(n) && !occupied.contains(n) && !seen.contains(n) {
                    seen.insert(n)
                    next.append(n)
                }
            }
            frontier = next
            steps += 1
        }
        seen.remove(unit.position)
        return seen
    }

    /// Where a unit must stand to hit `target` — any free tile beside it.
    static func attackPositions(target: KRBattleUnit, units: [KRBattleUnit]) -> Set<KRCoord> {
        let occupied = Set(units.filter { $0.isAlive && $0.id != target.id }.map(\.position))
        return Set(target.position.neighbours.filter { KRField.contains($0) && !occupied.contains($0) })
    }

    static func isAdjacent(_ a: KRBattleUnit, _ b: KRBattleUnit) -> Bool {
        a.position.distance(to: b.position) == 1
    }

    /// Morale and luck read off the hero's skills. Undead feel nothing.
    static func chancePercent(_ mastery: KRMastery) -> Int {
        switch mastery {
        case .none:     return 0
        case .basic:    return 8
        case .advanced: return 16
        case .expert:   return 24
        }
    }
}

// MARK: - Log

struct KRBattleEvent: Identifiable, Hashable, Sendable {
    let id: Int
    let text: String
    /// Shown alongside the text so the log is never colour-only.
    let icon: String
}

// MARK: - Outcome

struct KRBattleOutcome: Sendable {
    var winner: KRSide
    /// Surviving stacks by original slot, for each side.
    var attackerSurvivors: KRArmy
    var defenderSurvivors: KRArmy
    var experienceAwarded: Int
    /// Creatures the winner's Necromancy raised, if any.
    var raised: (creatureID: String, count: Int)?
}

// MARK: - The battle

@Observable
final class KRBattle {

    // MARK: Setup

    private(set) var units: [KRBattleUnit] = []
    private(set) var order: [Int] = []
    private(set) var turnIndex = 0
    private(set) var round = 1
    private(set) var log: [KRBattleEvent] = []
    private(set) var outcome: KRBattleOutcome?

    /// Heroes are optional — a wandering band has none.
    private(set) var attackerHero: KRHero?
    private(set) var defenderHero: KRHero?
    private(set) var attackerMana: Int
    private(set) var defenderMana: Int
    /// One spell a round, per side.
    private(set) var attackerCastThisRound = false
    private(set) var defenderCastThisRound = false

    /// The side the human is playing. The other is driven by `takeAITurn`.
    let humanSide: KRSide?
    /// Defender fort level, for the tower that shoots on a walled town.
    let fortLevel: Int

    private let random: TMRandomSource
    private var nextUnitID = 0
    private var nextEventID = 0

    init(attacker: KRArmy,
         defender: KRArmy,
         attackerHero: KRHero? = nil,
         defenderHero: KRHero? = nil,
         humanSide: KRSide? = .attacker,
         fortLevel: Int = 0,
         random: TMRandomSource = TMSystemRandom()) {

        self.attackerHero = attackerHero
        self.defenderHero = defenderHero
        self.attackerMana = attackerHero?.mana ?? 0
        self.defenderMana = defenderHero?.mana ?? 0
        self.humanSide = humanSide
        self.fortLevel = fortLevel
        self.random = random

        place(attacker, side: .attacker)
        place(defender, side: .defender)
        order = KRBattleRules.initiativeOrder(units)
        append("The armies meet.", icon: "flag.2.crossed.fill")
        beginTurnIfAutomatic()
    }

    private func place(_ army: KRArmy, side: KRSide) {
        let stacks = army.slots.enumerated().compactMap { index, stack in
            stack.map { (slot: index, stack: $0) }
        }
        let rows = KRField.startingRows(count: stacks.count)
        let column = side == .attacker ? 0 : KRField.columns - 1

        for (i, entry) in stacks.enumerated() {
            guard let creature = entry.stack.creature else { continue }
            units.append(KRBattleUnit(
                id: nextUnitID,
                side: side,
                slot: entry.slot,
                creatureID: entry.stack.creatureID,
                count: entry.stack.count,
                topHP: creature.hitPoints,
                position: KRCoord(x: column, y: rows[i]),
                shotsLeft: creature.isRanged ? 12 : 0))
            nextUnitID += 1
        }
    }

    // MARK: Reading the field

    var activeUnit: KRBattleUnit? {
        guard order.indices.contains(turnIndex) else { return nil }
        return units.first { $0.id == order[turnIndex] && $0.isAlive }
    }

    var isHumanTurn: Bool {
        guard let unit = activeUnit, let humanSide else { return false }
        return unit.side == humanSide && outcome == nil
    }

    var currentHero: KRHero? {
        activeUnit?.side == .attacker ? attackerHero : defenderHero
    }

    var currentMana: Int {
        activeUnit?.side == .attacker ? attackerMana : defenderMana
    }

    var canCastThisRound: Bool {
        guard let side = activeUnit?.side else { return false }
        return side == .attacker ? !attackerCastThisRound : !defenderCastThisRound
    }

    func unit(_ id: Int) -> KRBattleUnit? { units.first { $0.id == id } }

    func unit(at c: KRCoord) -> KRBattleUnit? { units.first { $0.isAlive && $0.position == c } }

    func aliveUnits(_ side: KRSide) -> [KRBattleUnit] {
        units.filter { $0.isAlive && $0.side == side }
    }

    var reachableTiles: Set<KRCoord> {
        guard let unit = activeUnit else { return [] }
        return KRBattleRules.reachable(unit: unit, units: units)
    }

    /// Enemy stacks the active unit could hit this turn, shooting or walking.
    var attackableUnits: Set<Int> {
        guard let unit = activeUnit else { return [] }
        let enemies = aliveUnits(unit.side.other)

        if unit.canShoot, !isInMelee(unit) {
            return Set(enemies.map(\.id))
        }
        let reach = KRBattleRules.reachable(unit: unit, units: units).union([unit.position])
        return Set(enemies.filter { enemy in
            !KRBattleRules.attackPositions(target: enemy, units: units).isDisjoint(with: reach)
        }.map(\.id))
    }

    func isInMelee(_ unit: KRBattleUnit) -> Bool {
        aliveUnits(unit.side.other).contains { KRBattleRules.isAdjacent(unit, $0) }
    }

    // MARK: Player actions

    func move(to destination: KRCoord) {
        guard let unit = activeUnit, outcome == nil,
              KRBattleRules.reachable(unit: unit, units: units).contains(destination) else { return }
        applyMove(unitID: unit.id, to: destination)
        append("\(unit.displayName) advances.", icon: "figure.walk")
        endTurn()
    }

    func attack(_ targetID: Int) {
        guard let attacker = activeUnit, outcome == nil,
              let target = unit(targetID), target.isAlive,
              target.side != attacker.side else { return }

        if attacker.canShoot, !isInMelee(attacker) {
            resolveShot(attackerID: attacker.id, targetID: targetID)
        } else {
            // Walk to a tile beside the target, then strike.
            let reach = KRBattleRules.reachable(unit: attacker, units: units)
            let spots = KRBattleRules.attackPositions(target: target, units: units)
            var tilesMoved = 0

            if !spots.contains(attacker.position) {
                guard let spot = spots.intersection(reach)
                    .min(by: { attacker.position.distance(to: $0) < attacker.position.distance(to: $1) })
                else { return }
                tilesMoved = attacker.position.distance(to: spot)
                applyMove(unitID: attacker.id, to: spot)
            }
            resolveMelee(attackerID: attacker.id, targetID: targetID, tilesMoved: tilesMoved)
        }
        endTurn()
    }

    func defend() {
        guard let unit = activeUnit, outcome == nil else { return }
        update(unit.id) { $0.isDefending = true }
        append("\(unit.displayName) holds.", icon: "shield.fill")
        endTurn()
    }

    func wait() {
        guard let unit = activeUnit, outcome == nil else { return }
        // Move to the back of this round's order rather than losing the turn.
        order.remove(at: turnIndex)
        order.append(unit.id)
        append("\(unit.displayName) waits.", icon: "hourglass")
        advanceIfNeeded()
    }

    func cast(_ spell: KRSpell, on targetID: Int) {
        guard let caster = activeUnit, outcome == nil, canCastThisRound,
              let hero = currentHero, hero.spells.contains(spell.id),
              currentMana >= spell.cost,
              let target = unit(targetID), target.isAlive else { return }

        let side = caster.side
        if side == .attacker { attackerMana -= spell.cost; attackerCastThisRound = true }
        else { defenderMana -= spell.cost; defenderCastThisRound = true }

        let power = hero[.power]
        let magnitude = spell.effect(power: power)

        switch spell.kind {
        case .damage:
            guard target.side != side else { return }
            let (survivor, killed) = KRBattleRules.applying(damage: magnitude, to: target)
            replace(survivor)
            append("\(hero.name) casts \(spell.name): \(magnitude) damage"
                   + (killed > 0 ? ", \(killed) slain." : "."), icon: spell.icon)
        case .heal:
            guard target.side == side else { return }
            update(target.id) {
                $0.topHP = min($0.creature.hitPoints, $0.topHP + magnitude)
            }
            append("\(hero.name) casts \(spell.name).", icon: spell.icon)
        case .buffDefence:
            guard target.side == side else { return }
            update(target.id) { $0.defenceBonus += magnitude }
            append("\(hero.name) casts \(spell.name) on \(target.displayName).", icon: spell.icon)
        case .buffSpeed:
            guard target.side == side else { return }
            update(target.id) { $0.speedBonus += magnitude }
            append("\(hero.name) casts \(spell.name) on \(target.displayName).", icon: spell.icon)
        case .unknown:
            return
        }
        checkForEnd()
        rebuildOrderPreservingPosition()
    }

    // MARK: Resolution

    private func applyMove(unitID: Int, to destination: KRCoord) {
        update(unitID) { $0.position = destination }
    }

    private func roll(for unit: KRBattleUnit) -> Int {
        random.int(in: unit.creature.damageLow...unit.creature.damageHigh)
    }

    private func skills(for side: KRSide) -> (attack: Int, defence: Int) {
        let hero = side == .attacker ? attackerHero : defenderHero
        guard let hero else { return (0, 0) }
        var attack = hero[.attack]
        var defence = hero[.defence]
        switch hero.mastery("offense") {
        case .none: break
        case .basic: attack += 1
        case .advanced: attack += 2
        case .expert: attack += 3
        }
        switch hero.mastery("armorer") {
        case .none: break
        case .basic: defence += 1
        case .advanced: defence += 2
        case .expert: defence += 3
        }
        return (attack, defence)
    }

    private func isLucky(_ side: KRSide) -> Bool {
        let hero = side == .attacker ? attackerHero : defenderHero
        guard let hero else { return false }
        return random.chance(KRBattleRules.chancePercent(hero.mastery("luck")))
    }

    private func resolveMelee(attackerID: Int, targetID: Int, tilesMoved: Int) {
        guard let attacker = unit(attackerID), let target = unit(targetID) else { return }
        let strikes = attacker.creature.has(.doubleStrike) ? 2 : 1

        for strike in 0..<strikes {
            guard let live = unit(attackerID), live.isAlive,
                  let victim = unit(targetID), victim.isAlive else { break }

            let lucky = strike == 0 && isLucky(live.side)
            let dealt = KRBattleRules.damage(
                attacker: live, defender: victim,
                attackSkill: skills(for: live.side).attack,
                defenceSkill: skills(for: victim.side).defence,
                roll: roll(for: live),
                tilesCharged: strike == 0 ? tilesMoved : 0,
                lucky: lucky)

            let (survivor, killed) = KRBattleRules.applying(damage: dealt, to: victim)
            replace(survivor)
            append("\(live.displayName) strikes \(victim.displayName) for \(dealt)"
                   + (killed > 0 ? ", \(killed) slain." : ".")
                   + (lucky ? " Lucky strike!" : ""),
                   icon: lucky ? "clover.fill" : "burst.fill")

            if live.creature.has(.drain), killed > 0 {
                update(attackerID) {
                    $0.topHP = min($0.creature.hitPoints, $0.topHP + dealt / 4)
                }
            }

            // Retaliation, once a round, and only from a stack still standing.
            if strike == 0,
               let after = unit(targetID), after.isAlive,
               !after.hasRetaliated,
               !live.creature.has(.noRetaliation) {
                update(targetID) { $0.hasRetaliated = true }
                if let retaliator = unit(targetID), let victimOfRetaliation = unit(attackerID) {
                    let back = KRBattleRules.damage(
                        attacker: retaliator, defender: victimOfRetaliation,
                        attackSkill: skills(for: retaliator.side).attack,
                        defenceSkill: skills(for: victimOfRetaliation.side).defence,
                        roll: roll(for: retaliator))
                    let (r, rk) = KRBattleRules.applying(damage: back, to: victimOfRetaliation)
                    replace(r)
                    append("\(retaliator.displayName) retaliates for \(back)"
                           + (rk > 0 ? ", \(rk) slain." : "."), icon: "arrow.uturn.backward")
                }
            }
        }
    }

    private func resolveShot(attackerID: Int, targetID: Int) {
        guard let shooter = unit(attackerID), let target = unit(targetID) else { return }
        update(attackerID) { $0.shotsLeft -= 1 }

        var attackSkill = skills(for: shooter.side).attack
        let hero = shooter.side == .attacker ? attackerHero : defenderHero
        if let hero {
            switch hero.mastery("archery") {
            case .none: break
            case .basic: attackSkill += 2
            case .advanced: attackSkill += 4
            case .expert: attackSkill += 6
            }
        }

        let lucky = isLucky(shooter.side)
        let dealt = KRBattleRules.damage(
            attacker: shooter, defender: target,
            attackSkill: attackSkill,
            defenceSkill: skills(for: target.side).defence,
            roll: roll(for: shooter),
            isRangedShot: true,
            lucky: lucky)

        let (survivor, killed) = KRBattleRules.applying(damage: dealt, to: target)
        replace(survivor)
        append("\(shooter.displayName) shoots \(target.displayName) for \(dealt)"
               + (killed > 0 ? ", \(killed) slain." : "."), icon: "scope")
    }

    // MARK: Turn flow

    private func endTurn() {
        guard let unit = activeUnit else { advanceIfNeeded(); return }
        update(unit.id) { $0.hasActed = true }

        // Good morale gives the stack its turn straight back — never to the
        // undead, who are beyond encouragement.
        let hero = unit.side == .attacker ? attackerHero : defenderHero
        if let hero, !unit.creature.has(.undead),
           random.chance(KRBattleRules.chancePercent(hero.mastery("leadership"))) {
            append("\(unit.displayName) presses the advantage!", icon: "flag.fill")
            checkForEnd()
            beginTurnIfAutomatic()
            return
        }
        advanceIfNeeded()
    }

    private func advanceIfNeeded() {
        checkForEnd()
        guard outcome == nil else { return }

        turnIndex += 1
        // Skip anything that died before its turn came round.
        while turnIndex < order.count, unit(order[turnIndex])?.isAlive != true {
            turnIndex += 1
        }
        if turnIndex >= order.count { beginNewRound() }
        beginTurnIfAutomatic()
    }

    private func beginNewRound() {
        round += 1
        turnIndex = 0
        attackerCastThisRound = false
        defenderCastThisRound = false
        for index in units.indices {
            units[index].hasActed = false
            units[index].hasRetaliated = false
            units[index].isDefending = false
        }
        order = KRBattleRules.initiativeOrder(units)
        append("Round \(round).", icon: "arrow.clockwise")
    }

    private func rebuildOrderPreservingPosition() {
        let currentID = order.indices.contains(turnIndex) ? order[turnIndex] : nil
        order = KRBattleRules.initiativeOrder(units)
        if let currentID, let index = order.firstIndex(of: currentID) {
            turnIndex = index
        }
    }

    /// Drives the AI side without blocking the view: the view calls this from a
    /// task after a short beat, so the player can watch it happen.
    func takeAITurn() {
        guard outcome == nil, let unit = activeUnit, !isHumanTurn else { return }
        let enemies = aliveUnits(unit.side.other)
        guard !enemies.isEmpty else { checkForEnd(); return }

        // Cast first if it is clearly worth it.
        if canCastThisRound, let hero = currentHero,
           let spell = hero.spells.compactMap({ KRCatalog.shared.spell($0) })
               .filter({ $0.kind == .damage && $0.cost <= currentMana })
               .max(by: { $0.effect(power: hero[.power]) < $1.effect(power: hero[.power]) }),
           let target = enemies.max(by: { $0.totalHP < $1.totalHP }),
           target.totalHP > spell.effect(power: hero[.power]) / 2 {
            cast(spell, on: target.id)
            return
        }

        let reachableTargets = attackableUnits
        // Prefer a target it can actually reach; break ties by what it can hurt
        // most — a shooter it can silence outranks a tougher stack it cannot.
        let candidates = enemies.filter { reachableTargets.contains($0.id) }
        if let target = candidates.max(by: { score($0, from: unit) < score($1, from: unit) }) {
            attack(target.id)
            return
        }

        // Nothing in range: walk toward the most valuable enemy.
        if let goal = enemies.max(by: { score($0, from: unit) < score($1, from: unit) }) {
            let reach = KRBattleRules.reachable(unit: unit, units: units)
            if let step = reach.min(by: {
                $0.distance(to: goal.position) < $1.distance(to: goal.position)
            }) {
                move(to: step)
                return
            }
        }
        defend()
    }

    /// How much the AI wants to hit a stack: its threat, discounted by distance.
    private func score(_ target: KRBattleUnit, from unit: KRBattleUnit) -> Int {
        var value = target.creature.power * target.count
        if target.canShoot { value = value * 3 / 2 }
        let distance = max(1, unit.position.distance(to: target.position))
        return value / distance
    }

    private func beginTurnIfAutomatic() {
        // Left for the view to drive; kept so the initial state is consistent.
        checkForEnd()
    }

    // MARK: Ending

    private func checkForEnd() {
        guard outcome == nil else { return }
        let attackersLeft = !aliveUnits(.attacker).isEmpty
        let defendersLeft = !aliveUnits(.defender).isEmpty
        guard !(attackersLeft && defendersLeft) else { return }

        let winner: KRSide = attackersLeft ? .attacker : .defender
        outcome = KRBattleOutcome(
            winner: winner,
            attackerSurvivors: survivors(.attacker),
            defenderSurvivors: survivors(.defender),
            experienceAwarded: experienceValue(of: winner.other),
            raised: raisedByNecromancy(winner: winner))
        append(winner == .attacker ? "The attackers hold the field."
                                   : "The defenders hold the field.",
               icon: "flag.checkered")
    }

    private func survivors(_ side: KRSide) -> KRArmy {
        var army = KRArmy()
        for unit in units where unit.side == side && unit.isAlive {
            army[unit.slot] = KRStack(creatureID: unit.creatureID, count: unit.count)
        }
        return army
    }

    /// Experience is the worth of everything killed, so a hard fight pays.
    private func experienceValue(of side: KRSide) -> Int {
        units.filter { $0.side == side }.reduce(0) { total, unit in
            total + (unit.creature.power * unit.creature.tier) / 8
        }
    }

    private func raisedByNecromancy(winner: KRSide) -> (creatureID: String, count: Int)? {
        let hero = winner == .attacker ? attackerHero : defenderHero
        guard let hero else { return nil }
        let percent: Int
        switch hero.mastery("necromancy") {
        case .none:     return nil
        case .basic:    percent = 10
        case .advanced: percent = 20
        case .expert:   percent = 30
        }
        let slainHP = units
            .filter { $0.side == winner.other && !$0.creature.has(.undead) }
            .reduce(0) { $0 + $1.creature.hitPoints * $1.count }
        guard let husk = KRCatalog.shared.creature("gravemoor_1") else { return nil }
        let raised = slainHP * percent / 100 / max(1, husk.hitPoints)
        return raised > 0 ? ("gravemoor_1", raised) : nil
    }

    // MARK: Mutation helpers

    private func update(_ id: Int, _ change: (inout KRBattleUnit) -> Void) {
        guard let index = units.firstIndex(where: { $0.id == id }) else { return }
        change(&units[index])
    }

    private func replace(_ unit: KRBattleUnit) {
        guard let index = units.firstIndex(where: { $0.id == unit.id }) else { return }
        units[index] = unit
    }

    private func append(_ text: String, icon: String) {
        log.append(KRBattleEvent(id: nextEventID, text: text, icon: icon))
        nextEventID += 1
        if log.count > 60 { log.removeFirst(log.count - 60) }
    }
}

// MARK: - Auto-resolve

/// A battle the player chose not to watch. Deliberately crude and slightly
/// pessimistic: it costs you more than fighting it yourself would, which keeps
/// skipping an honest convenience rather than the optimal play.
enum KRAutoResolve {

    static func resolve(attacker: KRArmy,
                        defender: KRArmy,
                        attackerHero: KRHero?,
                        defenderHero: KRHero?) -> KRBattleOutcome {

        let heroBonus: (KRHero?) -> Int = { hero in
            guard let hero else { return 100 }
            return 100 + 4 * (hero[.attack] + hero[.defence])
        }
        let attackPower = attacker.totalPower * heroBonus(attackerHero) / 100
        let defencePower = defender.totalPower * heroBonus(defenderHero) / 100
        let winnerIsAttacker = attackPower >= defencePower

        let strong = winnerIsAttacker ? attacker : defender
        let strongPower = max(1, winnerIsAttacker ? attackPower : defencePower)
        let weakPower = winnerIsAttacker ? defencePower : attackPower

        // The winner keeps the share of their army the loser could not threaten,
        // rounded down, and always loses a little.
        let survivingPercent = max(10, min(92, 100 - (weakPower * 100 / strongPower)))
        var survivors = KRArmy()
        for (index, stack) in strong.slots.enumerated() {
            guard let stack else { continue }
            let left = stack.count * survivingPercent / 100
            if left > 0 { survivors[index] = KRStack(creatureID: stack.creatureID, count: left) }
        }
        // Never wipe the winner out entirely on rounding.
        if survivors.isEmpty, let first = strong.stacks.first {
            survivors[0] = KRStack(creatureID: first.creatureID, count: 1)
        }

        let loserArmy = winnerIsAttacker ? defender : attacker
        let experience = loserArmy.stacks.reduce(0) { total, stack in
            total + ((stack.creature?.power ?? 0) * (stack.creature?.tier ?? 1) * stack.count) / 8
        }

        return KRBattleOutcome(
            winner: winnerIsAttacker ? .attacker : .defender,
            attackerSurvivors: winnerIsAttacker ? survivors : KRArmy(),
            defenderSurvivors: winnerIsAttacker ? KRArmy() : survivors,
            experienceAwarded: experience,
            raised: nil)
    }
}
