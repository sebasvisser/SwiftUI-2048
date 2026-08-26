//
//  KRGameLogic.swift
//  SwiftUI2048
//
//  Kingsreach — the turn.
//
//  Owns the one `KRGameState` and every rule that changes it: walking a hero,
//  what happens when they step on a thing, building and recruiting, the enemy's
//  turn, and the day rolling over into the next week.
//
//  Two habits from the other games hold here. Randomness is injected, so a
//  seeded game replays exactly. And there is no Timer anywhere — the walk
//  animation is a `Task` the view cancels in `onDisappear`, so nothing on the
//  run loop keeps this object alive after the player leaves.
//

import Foundation
import Observation

// MARK: - What a battle was for

/// Why a battle started, so the winner can be paid when it ends.
enum KRBattleContext: Sendable {
    case wanderingBand(at: KRCoord)
    case guardedTreasure(at: KRCoord, purse: KRPurse)
    case guardedMine(at: KRCoord, resource: KRResource)
    case enemyHero(heroID: KRHeroID, at: KRCoord)
    case enemyTown(townID: KRTownID, at: KRCoord)
}

// MARK: - Banner messages

struct KRNotice: Identifiable, Hashable, Sendable {
    let id: Int
    let text: String
    let icon: String
}

// MARK: - Game

@Observable
final class KRGameLogic {

    // MARK: State

    private(set) var state: KRGameState
    private(set) var notices: [KRNotice] = []

    /// Which hero the player is giving orders to.
    var selectedHeroID: KRHeroID?
    /// Tiles the player has been shown as a route but not yet committed to.
    private(set) var previewPath: [KRCoord] = []
    private(set) var previewTarget: KRCoord?

    /// Set while a battle is on screen.
    private(set) var pendingBattle: KRBattle?
    private(set) var pendingContext: KRBattleContext?
    private(set) var battleHeroID: KRHeroID?

    /// The town sheet, when one is open.
    var openTownID: KRTownID?
    /// True while a hero is walking, so the view can lock input.
    private(set) var isWalking = false
    /// True while the enemy takes their turn.
    private(set) var isEnemyThinking = false

    var gameOver: Bool { state.winner != nil }

    private let random: TMRandomSource
    private var nextNoticeID = 0
    private var nextHeroID = 0
    private var walkTask: Task<Void, Never>?

    // MARK: Persistence keys

    static let highScoreKey = "KingsreachHighScore"
    static let gamesPlayedKey = "KingsreachGamesPlayed"

    static var highScore: Int { UserDefaults.standard.integer(forKey: highScoreKey) }
    static var gamesPlayed: Int { UserDefaults.standard.integer(forKey: gamesPlayedKey) }

    // MARK: Init

    init(playerFaction: String = "meridian",
         enemyFaction: String = "gravemoor",
         random: TMRandomSource = TMSystemRandom()) {

        self.random = random

        let factions = [playerFaction, enemyFaction]
        let generated = KRMapGenerator.generate(factions: factions, random: random)

        var players = [
            KRPlayer(id: .crimson, faction: playerFaction, isHuman: true),
            KRPlayer(id: .azure, faction: enemyFaction, isHuman: false),
        ]

        var heroes: [KRHero] = []
        for (index, town) in generated.towns.enumerated() {
            let owner = KRPlayerID(rawValue: index) ?? .crimson
            var hero = Self.makeHero(id: index, faction: town.faction, owner: owner,
                                     position: town.position, random: random)
            // A starting army worth exploring with, and nothing more.
            hero.army.add(creatureID: "\(town.faction)_1", count: 20)
            hero.army.add(creatureID: "\(town.faction)_2", count: 8)
            hero.movement = hero.maxMovement
            heroes.append(hero)
        }
        nextHeroID = heroes.count

        var built = KRGameState(map: generated.map, players: players,
                                heroes: heroes, towns: generated.towns)

        // Each player starts seeing their own corner.
        for index in players.indices {
            let id = players[index].id
            for hero in built.heroes(of: id) {
                players[index].fog.reveal(around: hero.position,
                                          radius: hero.scoutingRadius,
                                          in: built.map)
            }
            for town in built.towns(of: id) {
                players[index].fog.reveal(around: town.position, radius: 6, in: built.map)
            }
        }
        built.players = players
        self.state = built

        selectedHeroID = heroes.first { $0.owner == .crimson }?.id
        note("Week 1, Day 1. The realm is yours to take.", icon: "flag.fill")
        UserDefaults.standard.set(Self.gamesPlayed + 1, forKey: Self.gamesPlayedKey)
    }

    deinit { walkTask?.cancel() }

    /// Called from the view's `onDisappear` — the walk task holds this object.
    func pause() {
        walkTask?.cancel()
        walkTask = nil
        isWalking = false
    }

    // MARK: Heroes

    private static let heroNames: [String: [String]] = [
        "meridian":  ["Aurelia", "Corvin", "Selene", "Tarrant"],
        "thornwood": ["Bramwen", "Ysolde", "Fenrick", "Marek"],
        "ashen":     ["Vashti", "Korrin", "Emberly", "Draghan"],
        "gravemoor": ["Mortessa", "Cassian", "Nerith", "Valkorr"],
    ]

    private static func makeHero(id: KRHeroID,
                                 faction: String,
                                 owner: KRPlayerID,
                                 position: KRCoord,
                                 random: TMRandomSource) -> KRHero {
        let names = heroNames[faction] ?? ["Wanderer"]
        let name = names[id % names.count]
        let info = KRCatalog.shared.faction(faction)
        let title = info?.heroTitles.first ?? "Captain"
        var hero = KRHero(id: id, name: name, title: title, faction: faction,
                          owner: owner, position: position)
        // A starting secondary, so the skill system is felt from day one.
        hero.secondary["logistics"] = .basic
        hero.secondary["estates"] = .basic
        hero.spells = ["boltOfFire"]
        hero.mana = hero.maxMana
        hero.icon = ["person.fill", "figure.fencing", "crown.fill", "flame.fill"][id % 4]
        return hero
    }

    var selectedHero: KRHero? {
        guard let selectedHeroID else { return nil }
        return state.hero(selectedHeroID)
    }

    var humanPlayer: KRPlayer {
        state.players.first { $0.isHuman } ?? state.players[0]
    }

    var humanHeroes: [KRHero] { state.heroes(of: humanPlayer.id) }
    var humanTowns: [KRTown] { state.towns(of: humanPlayer.id) }

    func isRevealed(_ c: KRCoord) -> Bool { humanPlayer.fog.isRevealed(c) }

    // MARK: Selection and route preview

    func selectHero(_ id: KRHeroID) {
        selectedHeroID = id
        clearPreview()
    }

    func cycleHero() {
        let mine = humanHeroes.filter { $0.movement > 0 }
        guard !mine.isEmpty else { return }
        if let current = selectedHeroID, let index = mine.firstIndex(where: { $0.id == current }) {
            selectedHeroID = mine[(index + 1) % mine.count].id
        } else {
            selectedHeroID = mine[0].id
        }
        clearPreview()
    }

    func clearPreview() {
        previewPath = []
        previewTarget = nil
    }

    /// First tap shows the route, second tap on the same tile walks it — the
    /// classic adventure-map gesture, and the one that survives a fat finger.
    func tapTile(_ c: KRCoord) {
        guard !isWalking, !isEnemyThinking, !gameOver else { return }

        // Tapping one of your own heroes selects them instead.
        if let hero = state.hero(at: c), hero.owner == humanPlayer.id {
            selectHero(hero.id)
            return
        }
        // Tapping your own town opens it, if no hero is being routed there.
        if let town = state.town(at: c), town.owner == humanPlayer.id,
           previewTarget != c {
            if let hero = selectedHero, hero.position.distance(to: c) > 0 {
                showRoute(to: c)
                return
            }
            openTownID = town.id
            return
        }

        guard let hero = selectedHero, hero.owner == humanPlayer.id else { return }
        guard isRevealed(c) else { return }

        if previewTarget == c, !previewPath.isEmpty {
            walkSelectedHero()
        } else {
            showRoute(to: c)
        }
    }

    private func showRoute(to c: KRCoord) {
        guard let hero = selectedHero else { return }
        let occupied: (KRCoord) -> Bool = { [weak self] tile in
            guard let self else { return false }
            // Your own heroes block; an enemy on the goal tile is the point.
            guard let other = self.state.hero(at: tile), other.id != hero.id else { return false }
            return other.owner == hero.owner || tile != c
        }
        let path = KRPathfinder.path(from: hero.position, to: c, in: state.map, blocked: occupied)
        guard !path.isEmpty else { clearPreview(); return }
        previewPath = path
        previewTarget = c
    }

    /// How far along the shown route the hero gets today.
    var previewReachable: [KRCoord] {
        guard let hero = selectedHero else { return [] }
        return KRPathfinder.reachablePrefix(previewPath, in: state.map, movement: hero.movement)
    }

    // MARK: Walking

    private func walkSelectedHero() {
        guard let hero = selectedHero, !isWalking else { return }
        let steps = previewReachable
        guard !steps.isEmpty else {
            note("\(hero.name) has no movement left today.", icon: "figure.walk")
            return
        }

        isWalking = true
        walkTask?.cancel()
        walkTask = Task { @MainActor [weak self] in
            guard let self else { return }
            defer {
                self.isWalking = false
                self.walkTask = nil
            }
            for step in steps {
                if Task.isCancelled { return }
                let outcome = self.step(heroID: hero.id, to: step)
                if outcome == .stop { break }
                // A beat between tiles so the move reads as a journey.
                try? await Task.sleep(for: .milliseconds(90))
                if Task.isCancelled { return }
            }
            self.clearPreview()
            self.checkVictory()
        }
    }

    private enum StepOutcome { case moved, stop }

    /// One tile. Returns `.stop` when something on that tile ended the journey.
    private func step(heroID: KRHeroID, to destination: KRCoord) -> StepOutcome {
        guard let index = state.heroIndex(heroID) else { return .stop }
        let hero = state.heroes[index]
        let cost = state.map[destination].moveCost
        guard hero.movement >= cost else { return .stop }

        // Something living in the way ends the march, one way or another.
        if let other = state.hero(at: destination) {
            if other.owner == hero.owner { return .stop }
            state.heroes[index].movement -= cost
            startBattle(hero: state.heroes[index],
                        against: other.army,
                        defenderHero: other,
                        context: .enemyHero(heroID: other.id, at: destination))
            return .stop
        }

        if let object = state.map.object(at: destination), object.isBlocking {
            state.heroes[index].movement -= cost
            return interact(with: object, at: destination, heroIndex: index)
        }

        // Walking away ends the visit, or the town keeps handing its garrison to
        // a hero who left days ago.
        if let left = state.town(at: hero.position), left.visitingHeroID == hero.id,
           let leftIndex = state.townIndex(left.id) {
            state.towns[leftIndex].visitingHeroID = nil
        }
        state.heroes[index].movement -= cost
        state.heroes[index].position = destination
        revealAroundHero(state.heroes[index])

        if let object = state.map.object(at: destination), !object.isBlocking {
            _ = interact(with: object, at: destination, heroIndex: index)
        }
        return .moved
    }

    private func revealAroundHero(_ hero: KRHero) {
        guard let playerIndex = state.playerIndex(hero.owner) else { return }
        state.players[playerIndex].fog.reveal(around: hero.position,
                                              radius: hero.scoutingRadius,
                                              in: state.map)
    }

    // MARK: Interactions

    private func interact(with object: KRMapObject,
                          at c: KRCoord,
                          heroIndex: Int) -> StepOutcome {

        let hero = state.heroes[heroIndex]
        guard let playerIndex = state.playerIndex(hero.owner) else { return .stop }
        let isHuman = state.players[playerIndex].isHuman

        switch object {

        case .resourcePile(let resource, let amount):
            state.players[playerIndex].purse[resource] += amount
            state.map.setObject(nil, at: c)
            if isHuman { note("Found \(amount) \(resource.displayName).", icon: resource.icon) }
            return .moved

        case .campfire(let purse):
            state.players[playerIndex].purse = state.players[playerIndex].purse + purse
            state.map.setObject(nil, at: c)
            if isHuman {
                let summary = purse.entries.map { "\($0.amount) \($0.resource.displayName)" }
                    .joined(separator: ", ")
                note("A camp, lately abandoned: \(summary).", icon: "flame.fill")
            }
            return .moved

        case .mine(let resource, let owner, let guards):
            if owner == hero.owner {
                if isHuman { note("Your \(resource.displayName) mine.", icon: resource.icon) }
                return .stop
            }
            if !guards.isEmpty {
                startBattle(hero: hero, against: guards, defenderHero: nil,
                            context: .guardedMine(at: c, resource: resource))
                return .stop
            }
            state.map.setObject(.mine(resource, owner: hero.owner, guards: KRArmy()), at: c)
            if isHuman { note("\(resource.displayName) mine taken.", icon: resource.icon) }
            return .stop

        case .dwelling(let faction, let tier, let available):
            guard isHuman else { return .stop }
            guard available > 0,
                  let creature = KRCatalog.shared.creature(faction: faction, tier: tier, upgraded: false)
            else {
                note("The dwelling is empty.", icon: "tent.fill")
                return .stop
            }
            // Buy as many as purse and army slot allow, which is what the player
            // would do anyway with two more taps.
            let purse = state.players[playerIndex].purse
            var affordable = available
            for r in KRResource.allCases where creature.cost[r] > 0 {
                affordable = min(affordable, purse[r] / creature.cost[r])
            }
            guard affordable > 0, state.heroes[heroIndex].army.canAccept(creatureID: creature.id) else {
                note("You cannot take on any \(creature.name) here.", icon: "tent.fill")
                return .stop
            }
            state.players[playerIndex].purse = purse - (creature.cost * affordable)
            state.heroes[heroIndex].army.add(creatureID: creature.id, count: affordable)
            state.map.setObject(.dwelling(faction: faction, tier: tier,
                                          available: available - affordable), at: c)
            note("Recruited \(affordable) \(creature.name).", icon: "tent.fill")
            return .stop

        case .town(let townID):
            guard let townIndex = state.townIndex(townID) else { return .stop }
            let town = state.towns[townIndex]
            if town.owner == hero.owner {
                state.towns[townIndex].visitingHeroID = hero.id
                if isHuman { openTownID = townID }
                return .stop
            }
            if !town.garrison.isEmpty {
                startBattle(hero: hero, against: town.garrison, defenderHero: nil,
                            context: .enemyTown(townID: townID, at: c))
                return .stop
            }
            capture(townID: townID, by: hero.owner)
            return .stop

        case .guardBand(let army):
            startBattle(hero: hero, against: army, defenderHero: nil,
                        context: .wanderingBand(at: c))
            return .stop

        case .treasure(let purse, let guards):
            startBattle(hero: hero, against: guards, defenderHero: nil,
                        context: .guardedTreasure(at: c, purse: purse))
            return .stop

        case .shrine(let spellID):
            guard let spell = KRCatalog.shared.spell(spellID) else { return .stop }
            if spell.level > state.heroes[heroIndex].highestSpellLevelKnown {
                if isHuman { note("\(spell.name) is beyond you without deeper Wisdom.", icon: "book.fill") }
                return .stop
            }
            let known = state.heroes[heroIndex].spells.contains(spellID)
            state.heroes[heroIndex].spells.insert(spellID)
            if isHuman {
                note(known ? "You already knew \(spell.name)."
                           : "The shrine teaches \(spell.name).", icon: spell.icon)
            }
            return .stop

        case .obelisk(let revealed):
            guard !revealed else { return .stop }
            state.map.setObject(.obelisk(revealed: true), at: c)
            state.players[playerIndex].fog.reveal(around: c, radius: 10, in: state.map)
            if isHuman { note("The obelisk shows you the country around.", icon: "signpost.right.fill") }
            return .stop

        case .windmill(let lastWeek):
            guard lastWeek < state.week else {
                if isHuman { note("The windmill has nothing left this week.", icon: "wind") }
                return .stop
            }
            let rare: [KRResource] = [.quicksilver, .brimstone, .crystal, .gems]
            let resource = rare[random.int(in: 0...3)]
            let amount = random.int(in: 1...3)
            state.players[playerIndex].purse[resource] += amount
            state.map.setObject(.windmill(lastHarvestedWeek: state.week), at: c)
            if isHuman { note("The miller pays \(amount) \(resource.displayName).", icon: "wind") }
            return .stop

        case .scholar(let skill, let used):
            guard !used else { return .stop }
            state.heroes[heroIndex][skill] += 1
            state.map.setObject(.scholar(skill: skill, used: true), at: c)
            if isHuman { note("The scholar teaches: +1 \(skill.displayName).", icon: skill.icon) }
            return .stop

        case .monolith(let pairID):
            // Step out of the matching monolith, if one is standing.
            let twin = state.map.allCoords.first { other in
                other != c && {
                    if case .monolith(let id) = state.map.object(at: other) { return id == pairID }
                    return false
                }()
            }
            guard let twin, let exit = twin.neighbours.first(where: { state.map.isTraversable($0) })
            else { return .stop }
            state.heroes[heroIndex].position = exit
            revealAroundHero(state.heroes[heroIndex])
            if isHuman { note("The monolith sets you down elsewhere.", icon: "arrow.triangle.swap") }
            return .stop
        }
    }

    private func capture(townID: KRTownID, by owner: KRPlayerID) {
        guard let index = state.townIndex(townID) else { return }
        let previous = state.towns[index].owner
        state.towns[index].owner = owner
        state.towns[index].garrison = KRArmy()
        if let playerIndex = state.playerIndex(owner) {
            state.players[playerIndex].fog.reveal(around: state.towns[index].position,
                                                  radius: 6, in: state.map)
        }
        let name = state.towns[index].name
        if owner == humanPlayer.id {
            note("\(name) is yours.", icon: "building.columns.fill")
        } else if previous == humanPlayer.id {
            note("\(name) has fallen.", icon: "exclamationmark.triangle.fill")
        }
    }

    // MARK: Battles

    private func startBattle(hero: KRHero,
                             against army: KRArmy,
                             defenderHero: KRHero?,
                             context: KRBattleContext) {
        let isHuman = state.player(hero.owner)?.isHuman ?? false
        battleHeroID = hero.id
        pendingContext = context

        guard isHuman else {
            // The enemy's fights are settled without a screen.
            let outcome = KRAutoResolve.resolve(attacker: hero.army, defender: army,
                                                attackerHero: hero, defenderHero: defenderHero)
            apply(outcome: outcome, context: context, heroID: hero.id)
            return
        }

        var fortLevel = 0
        if case .enemyTown(let townID, _) = context {
            fortLevel = state.town(townID)?.fortLevel ?? 0
        }
        pendingBattle = KRBattle(attacker: hero.army,
                                 defender: army,
                                 attackerHero: hero,
                                 defenderHero: defenderHero,
                                 humanSide: .attacker,
                                 fortLevel: fortLevel,
                                 random: random)
    }

    /// Called by the battle view when the fight is over.
    func finishBattle() {
        guard let battle = pendingBattle, let outcome = battle.outcome,
              let context = pendingContext, let heroID = battleHeroID else { return }
        pendingBattle = nil
        pendingContext = nil
        battleHeroID = nil
        apply(outcome: outcome, context: context, heroID: heroID)
        checkVictory()
    }

    /// Skip the battle screen and take the auto-resolved result.
    func autoResolvePendingBattle() {
        guard let battle = pendingBattle, let context = pendingContext,
              let heroID = battleHeroID, let hero = state.hero(heroID) else { return }
        let defenderArmy = KRArmy(battle.aliveUnits(.defender).map {
            KRStack(creatureID: $0.creatureID, count: $0.count)
        })
        pendingBattle = nil
        pendingContext = nil
        battleHeroID = nil
        let outcome = KRAutoResolve.resolve(attacker: hero.army, defender: defenderArmy,
                                            attackerHero: hero, defenderHero: nil)
        apply(outcome: outcome, context: context, heroID: heroID)
        checkVictory()
    }

    private func apply(outcome: KRBattleOutcome,
                       context: KRBattleContext,
                       heroID: KRHeroID) {

        guard let heroIndex = state.heroIndex(heroID) else { return }
        let hero = state.heroes[heroIndex]
        let isHuman = state.player(hero.owner)?.isHuman ?? false
        let won = outcome.winner == .attacker

        state.heroes[heroIndex].army = outcome.attackerSurvivors

        guard won else {
            // A hero with no army is finished; the map keeps what beat them.
            if isHuman { note("\(hero.name) is defeated.", icon: "xmark.shield.fill") }
            removeHero(heroID)
            defeatCheck()
            return
        }

        award(experience: outcome.experienceAwarded, toHeroAt: heroIndex)
        if let raised = outcome.raised, let index = state.heroIndex(heroID) {
            state.heroes[index].army.add(creatureID: raised.creatureID, count: raised.count)
            if isHuman {
                let name = KRCatalog.shared.creature(raised.creatureID)?.name ?? "risen"
                note("\(raised.count) \(name) rise to follow you.", icon: "moon.fill")
            }
        }

        guard let playerIndex = state.playerIndex(hero.owner) else { return }

        switch context {
        case .wanderingBand(let c):
            state.map.setObject(nil, at: c)
            moveHeroOnto(c, heroID: heroID)
            if isHuman { note("The band is scattered.", icon: "flag.checkered") }

        case .guardedTreasure(let c, let purse):
            state.players[playerIndex].purse = state.players[playerIndex].purse + purse
            state.map.setObject(nil, at: c)
            moveHeroOnto(c, heroID: heroID)
            if isHuman {
                let summary = purse.entries.map { "\($0.amount) \($0.resource.displayName)" }
                    .joined(separator: ", ")
                note("The chest holds \(summary).", icon: "shippingbox.fill")
            }

        case .guardedMine(let c, let resource):
            state.map.setObject(.mine(resource, owner: hero.owner, guards: KRArmy()), at: c)
            if isHuman { note("\(resource.displayName) mine taken.", icon: resource.icon) }

        case .enemyHero(let otherID, let c):
            removeHero(otherID)
            if isHuman { note("The enemy hero is beaten from the field.", icon: "flag.checkered") }
            // A hero beaten on the steps of their own town leaves it standing
            // open. Landing on the tile has to take it, or the winner ends up
            // parked forever on a town they never captured.
            if let defended = state.town(at: c), defended.owner != hero.owner {
                if defended.garrison.isEmpty {
                    capture(townID: defended.id, by: hero.owner)
                    moveHeroOnto(c, heroID: heroID)
                }
                // Otherwise the garrison still holds it and the hero must come again.
            } else {
                moveHeroOnto(c, heroID: heroID)
            }
            defeatCheck()

        case .enemyTown(let townID, _):
            capture(townID: townID, by: hero.owner)
            defeatCheck()
        }
    }

    /// Takes an id rather than an index on purpose: the caller may have just
    /// removed the beaten hero from the array, which shifts every index after
    /// it. Re-resolving here is what keeps a won battle from teleporting the
    /// wrong hero — or indexing off the end of the array.
    private func moveHeroOnto(_ c: KRCoord, heroID: KRHeroID) {
        guard state.map.isEnterable(c), state.hero(at: c) == nil,
              let index = state.heroIndex(heroID) else { return }
        state.heroes[index].position = c
        revealAroundHero(state.heroes[index])
    }

    private func award(experience: Int, toHeroAt index: Int) {
        let before = state.heroes[index].level
        state.heroes[index].experience += experience
        let after = state.heroes[index].level
        guard after > before else { return }
        let faction = state.heroes[index].faction
        for level in (before + 1)...after {
            let skill = KRHero.levelUpSkill(faction: faction, level: level)
            state.heroes[index][skill] += 1
        }
        state.heroes[index].mana = state.heroes[index].maxMana
        if state.heroes[index].owner == humanPlayer.id {
            note("\(state.heroes[index].name) reaches level \(after).", icon: "star.fill")
        }
    }

    private func removeHero(_ id: KRHeroID) {
        state.heroes.removeAll { $0.id == id }
        for index in state.towns.indices where state.towns[index].visitingHeroID == id {
            state.towns[index].visitingHeroID = nil
        }
        if selectedHeroID == id {
            selectedHeroID = humanHeroes.first?.id
        }
    }

    // MARK: Hiring

    /// What a tavern actually does. Without this, a player who loses their only
    /// hero holds towns they can never march out of — the game stops being
    /// winnable without ever being lost.
    static let heroCost = KRPurse([.gold: 2500])
    static let maximumHeroes = 3

    func canHireHero(in townID: KRTownID) -> Bool {
        guard let town = state.town(townID), town.has("tavern"),
              let owner = town.owner, let playerIndex = state.playerIndex(owner),
              state.heroes(of: owner).count < Self.maximumHeroes,
              state.players[playerIndex].purse.canAfford(Self.heroCost),
              spawnTile(near: town.position) != nil
        else { return false }
        return true
    }

    @discardableResult
    func hireHero(in townID: KRTownID) -> KRHeroID? {
        guard canHireHero(in: townID),
              let town = state.town(townID), let owner = town.owner,
              let playerIndex = state.playerIndex(owner),
              let tile = spawnTile(near: town.position)
        else { return nil }

        state.players[playerIndex].purse = state.players[playerIndex].purse - Self.heroCost

        var hero = Self.makeHero(id: nextHeroID, faction: town.faction, owner: owner,
                                 position: tile, random: random)
        nextHeroID += 1
        // A small escort, so a new hire is worth walking out of the gate.
        hero.army.add(creatureID: "\(town.faction)_1", count: 8)
        hero.movement = hero.maxMovement
        state.heroes.append(hero)
        state.players[playerIndex].fog.reveal(around: tile, radius: hero.scoutingRadius,
                                              in: state.map)

        if state.players[playerIndex].isHuman {
            note("\(hero.name) takes your coin at the tavern.", icon: "person.badge.plus")
            selectedHeroID = hero.id
        }
        return hero.id
    }

    /// The town tile itself if it is free, else a free tile beside it.
    private func spawnTile(near position: KRCoord) -> KRCoord? {
        if state.hero(at: position) == nil { return position }
        return position.neighbours.first {
            state.map.isTraversable($0) && state.hero(at: $0) == nil
        }
    }

    // MARK: Towns

    func build(_ buildingID: String, in townID: KRTownID) {
        guard let townIndex = state.townIndex(townID),
              let building = KRCatalog.shared.building(buildingID),
              let owner = state.towns[townIndex].owner,
              let playerIndex = state.playerIndex(owner),
              state.towns[townIndex].buildable(building),
              state.players[playerIndex].purse.canAfford(building.cost)
        else { return }

        state.players[playerIndex].purse = state.players[playerIndex].purse - building.cost
        state.towns[townIndex].built.insert(buildingID)
        state.towns[townIndex].builtToday = true

        // A new dwelling starts with one week's worth waiting inside.
        if let tier = building.dwellingTier, building.upgraded != true,
           let creature = state.towns[townIndex].creature(tier: tier) {
            state.towns[townIndex].available[tier, default: 0] += creature.growth
        }
        if state.players[playerIndex].isHuman {
            note("\(building.name) built.", icon: building.icon)
        }
    }

    /// Recruits into the visiting hero if there is one, else into the garrison.
    func recruit(tier: Int, count: Int, in townID: KRTownID) {
        guard let townIndex = state.townIndex(townID),
              let owner = state.towns[townIndex].owner,
              let playerIndex = state.playerIndex(owner),
              let creature = state.towns[townIndex].creature(tier: tier),
              count > 0
        else { return }

        let available = state.towns[townIndex].available[tier] ?? 0
        var buying = min(count, available)
        let purse = state.players[playerIndex].purse
        for r in KRResource.allCases where creature.cost[r] > 0 {
            buying = min(buying, purse[r] / creature.cost[r])
        }
        guard buying > 0 else { return }

        let intoHero = state.towns[townIndex].visitingHeroID
            .flatMap { state.heroIndex($0) }

        if let heroIndex = intoHero, state.heroes[heroIndex].army.canAccept(creatureID: creature.id) {
            state.heroes[heroIndex].army.add(creatureID: creature.id, count: buying)
        } else if state.towns[townIndex].garrison.canAccept(creatureID: creature.id) {
            state.towns[townIndex].garrison.add(creatureID: creature.id, count: buying)
        } else {
            return
        }

        state.players[playerIndex].purse = purse - (creature.cost * buying)
        state.towns[townIndex].available[tier] = available - buying
    }

    /// Moves a stack between the visiting hero and the garrison.
    func transferStack(slot: Int, fromHeroToGarrison: Bool, in townID: KRTownID) {
        guard let townIndex = state.townIndex(townID),
              let heroID = state.towns[townIndex].visitingHeroID,
              let heroIndex = state.heroIndex(heroID) else { return }

        if fromHeroToGarrison {
            guard let stack = state.heroes[heroIndex].army[slot] else { return }
            // A hero must keep something to walk home with.
            guard state.heroes[heroIndex].army.stacks.count > 1 else { return }
            guard state.towns[townIndex].garrison.canAccept(creatureID: stack.creatureID) else { return }
            state.towns[townIndex].garrison.add(creatureID: stack.creatureID, count: stack.count)
            state.heroes[heroIndex].army[slot] = nil
        } else {
            guard let stack = state.towns[townIndex].garrison[slot] else { return }
            guard state.heroes[heroIndex].army.canAccept(creatureID: stack.creatureID) else { return }
            state.heroes[heroIndex].army.add(creatureID: stack.creatureID, count: stack.count)
            state.towns[townIndex].garrison[slot] = nil
        }
    }

    /// The mage guild teaches everything up to its level to whoever visits.
    func learnSpells(in townID: KRTownID) {
        guard let townIndex = state.townIndex(townID),
              let heroID = state.towns[townIndex].visitingHeroID,
              let heroIndex = state.heroIndex(heroID) else { return }
        let guildLevel = state.towns[townIndex].mageGuildLevel
        guard guildLevel > 0 else { return }
        let ceiling = min(guildLevel, state.heroes[heroIndex].highestSpellLevelKnown)
        var learned: [String] = []
        for spell in KRCatalog.shared.spells where spell.level <= ceiling {
            if state.heroes[heroIndex].spells.insert(spell.id).inserted {
                learned.append(spell.name)
            }
        }
        if !learned.isEmpty {
            note("Learned: \(learned.joined(separator: ", ")).", icon: "sparkles")
        }
    }

    // MARK: Turns

    func endTurn() {
        guard !isWalking, !isEnemyThinking, !gameOver else { return }
        clearPreview()
        openTownID = nil
        isEnemyThinking = true

        walkTask?.cancel()
        walkTask = Task { @MainActor [weak self] in
            guard let self else { return }
            defer {
                self.isEnemyThinking = false
                self.walkTask = nil
            }
            try? await Task.sleep(for: .milliseconds(250))
            if Task.isCancelled { return }
            self.resolveEndOfDay()
        }
    }

    /// Everything ending a day actually does. Separated from `endTurn` so the
    /// pacing (a Task and a beat, purely so the player can watch) is not tangled
    /// with the rules — and so a test can play four hundred days in a loop.
    func resolveEndOfDay() {
        runEnemyTurn()
        beginNewDay()
    }

    private func beginNewDay() {
        state.day += 1

        for index in state.players.indices {
            let id = state.players[index].id
            state.players[index].purse = state.players[index].purse + state.income(for: id)
        }
        for index in state.heroes.indices {
            state.heroes[index].movement = state.heroes[index].maxMovement
            let regain: Int
            switch state.heroes[index].mastery("mysticism") {
            case .none:     regain = 1
            case .basic:    regain = 2
            case .advanced: regain = 3
            case .expert:   regain = 4
            }
            state.heroes[index].mana = min(state.heroes[index].maxMana,
                                           state.heroes[index].mana + regain)
        }
        for index in state.towns.indices {
            state.towns[index].builtToday = false
        }

        if state.dayOfWeek == 1 {
            for index in state.towns.indices {
                state.towns[index].applyWeeklyGrowth()
            }
            note("Week \(state.week) begins. The dwellings have filled.", icon: "calendar")
        }
        checkVictory()
    }

    // MARK: Enemy

    /// A deliberately readable opponent: it recruits what it can, then sends its
    /// hero at the nearest thing worth taking. It does not cheat — it draws from
    /// the same purse rules and the same map knowledge the player would have.
    private func runEnemyTurn() {
        for player in state.players where !player.isHuman && !player.defeated {
            enemyBuildAndRecruit(player.id)
            enemyMove(player.id)
        }
    }

    private func enemyBuildAndRecruit(_ id: KRPlayerID) {
        for town in state.towns(of: id) {
            guard let townIndex = state.townIndex(town.id) else { continue }

            // Replace a fallen hero before anything else — a realm with no hero
            // is a realm that has stopped playing.
            if state.heroes(of: id).isEmpty, canHireHero(in: town.id) {
                hireHero(in: town.id)
            }

            // Build the cheapest useful thing it can pay for: dwellings first,
            // then the hall chain, then walls.
            let priorities = ["dwell1", "dwell2", "hall2", "dwell3", "fort1",
                              "dwell4", "hall3", "fort2", "dwell5", "dwell6",
                              "hall4", "fort3", "dwell7"]
            for buildingID in priorities {
                guard let building = KRCatalog.shared.building(buildingID),
                      state.towns[townIndex].buildable(building),
                      let playerIndex = state.playerIndex(id),
                      state.players[playerIndex].purse.canAfford(building.cost)
                else { continue }
                build(buildingID, in: town.id)
                break
            }

            // Then buy troops, biggest tier first.
            for tier in (1...7).reversed() where state.towns[townIndex].dwellingBuilt(tier: tier) {
                recruit(tier: tier, count: state.towns[townIndex].available[tier] ?? 0, in: town.id)
            }

            // Send the garrison out with a hero standing there.
            if let heroID = state.towns[townIndex].visitingHeroID {
                for slot in 0..<KRArmy.slotCount where state.towns[townIndex].garrison[slot] != nil {
                    transferStack(slot: slot, fromHeroToGarrison: false, in: town.id)
                }
                _ = heroID
            }
        }
    }

    private func enemyMove(_ id: KRPlayerID) {
        for hero in state.heroes(of: id) {
            guard let heroIndex = state.heroIndex(hero.id) else { continue }

            // Walk toward the best target within reach, one journey a day.
            guard let goal = enemyGoal(for: state.heroes[heroIndex]) else { continue }
            let path = KRPathfinder.path(from: state.heroes[heroIndex].position,
                                         to: goal, in: state.map,
                                         blocked: { [weak self] tile in
                guard let self else { return false }
                guard let other = self.state.hero(at: tile) else { return false }
                return other.owner == id
            })
            guard !path.isEmpty else { continue }

            let steps = KRPathfinder.reachablePrefix(path, in: state.map,
                                                     movement: state.heroes[heroIndex].movement)
            for stepTile in steps {
                guard state.heroIndex(hero.id) != nil else { break }
                if step(heroID: hero.id, to: stepTile) == .stop { break }
            }
        }
    }

    /// What the enemy wants: a weak player town first, then an unclaimed mine,
    /// then loose treasure. Distance-weighted so it does not cross the map for a
    /// pile of wood.
    private func enemyGoal(for hero: KRHero) -> KRCoord? {
        var best: (coord: KRCoord, score: Int)?

        func consider(_ c: KRCoord, _ value: Int) {
            guard state.map.isEnterable(c) else { return }
            let distance = max(1, hero.position.distance(to: c))
            let score = value / distance
            if score > (best?.score ?? 0) { best = (c, score) }
        }

        // A spent army goes home for the garrison rather than throwing itself at
        // the next thing it sees.
        for town in state.towns(of: hero.owner)
        where town.garrison.totalPower > hero.army.totalPower * 2 {
            consider(town.position, 6000)
        }
        for town in state.towns where town.owner != hero.owner {
            let defended = town.garrison.totalPower
            if hero.army.totalPower > defended * 5 / 4 {
                consider(town.position, 9000)
            }
        }
        for c in state.map.allCoords {
            switch state.map.object(at: c) {
            case .mine(_, let owner, let guards) where owner != hero.owner:
                if hero.army.totalPower > guards.totalPower * 3 / 2 {
                    consider(c, 3000)
                }
            case .resourcePile, .campfire:
                consider(c, 900)
            case .treasure(_, let guards):
                if hero.army.totalPower > guards.totalPower * 3 / 2 { consider(c, 2200) }
            case .guardBand(let army):
                if hero.army.totalPower > army.totalPower * 2 { consider(c, 700) }
            case .dwelling(_, _, let available) where available > 0:
                consider(c, 1400)
            default:
                break
            }
        }
        for other in state.heroes where other.owner != hero.owner {
            if hero.army.totalPower > other.army.totalPower * 3 / 2 {
                consider(other.position, 4000)
            }
        }
        return best?.coord
    }

    // MARK: Ending

    private func defeatCheck() {
        for index in state.players.indices {
            let id = state.players[index].id
            if !state.players[index].defeated, state.isDefeated(id) {
                state.players[index].defeated = true
            }
        }
    }

    private func checkVictory() {
        guard state.winner == nil else { return }
        defeatCheck()
        let standing = state.players.filter { !$0.defeated }
        guard standing.count == 1, let victor = standing.first else { return }
        state.winner = victor.id

        if victor.isHuman {
            note("The realm is yours.", icon: "crown.fill")
            let score = finalScore()
            if score > Self.highScore {
                UserDefaults.standard.set(score, forKey: Self.highScoreKey)
            }
        } else {
            note("Your banner falls.", icon: "xmark.shield.fill")
        }
    }

    /// Won sooner and richer scores higher. Read by the scoreboard.
    func finalScore() -> Int {
        guard state.winner == humanPlayer.id else { return 0 }
        let speed = max(0, 200 - state.day) * 50
        let holdings = humanTowns.count * 800
        let army = humanHeroes.reduce(0) { $0 + $1.army.totalPower } / 40
        let levels = humanHeroes.reduce(0) { $0 + $1.level } * 120
        return speed + holdings + army + levels
    }

    // MARK: Notices

    private func note(_ text: String, icon: String) {
        notices.append(KRNotice(id: nextNoticeID, text: text, icon: icon))
        nextNoticeID += 1
        if notices.count > 40 { notices.removeFirst(notices.count - 40) }
    }

    var latestNotice: KRNotice? { notices.last }
}
