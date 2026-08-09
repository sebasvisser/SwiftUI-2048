//
//  GSGameLogic.swift
//  SwiftUI2048
//
//  Sunstone — the run: save state, the world, the puzzles, and the fights.
//
//  Puzzle solving lives here rather than in TMWorld because it is a rule of this
//  game, not of tilemaps. The engine only asks "does this object block?" and
//  this answers using the transition table in JSON.
//

import Foundation
import Observation

// MARK: - Save

struct GSSaveState: Codable, Equatable, Sendable {

    static let currentVersion = 1
    var version: Int = GSSaveState.currentVersion

    var mapID: String
    var x: Int
    var y: Int
    var facing: String

    var abilities: Set<GSAbility>
    var flags: Set<String>
    /// Per-object state, keyed `mapID/objectID` so two maps may reuse an id.
    var objectStates: [String: String]
    /// Health carried between fights, keyed by fighter id. Absent means full.
    var health: [String: Int]

    var puzzlesSolved: Int
    var battlesWon: Int
    var seed: UInt64

    init(startMap: String, at point: TMPoint, seed: UInt64) {
        self.mapID = startMap
        self.x = point.x
        self.y = point.y
        self.facing = "down"
        self.abilities = []
        self.flags = []
        self.objectStates = [:]
        self.health = [:]
        self.puzzlesSolved = 0
        self.battlesWon = 0
        self.seed = seed
    }

    var position: TMPoint {
        get { TMPoint(x: x, y: y) }
        set { x = newValue.x; y = newValue.y }
    }

    var facingDirection: GridDirection {
        get {
            switch facing {
            case "up": return .up
            case "left": return .left
            case "right": return .right
            default: return .down
            }
        }
        set {
            switch newValue {
            case .up: facing = "up"
            case .down: facing = "down"
            case .left: facing = "left"
            case .right: facing = "right"
            }
        }
    }

    static func key(map: String, object: String) -> String { "\(map)/\(object)" }
}

struct GSSaveStore {

    private let directory: URL
    private let filename = "sunstone_save.json"

    init(directory: URL? = nil) {
        if let directory {
            self.directory = directory
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory,
                                                in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.directory = base.appendingPathComponent("Sunstone", isDirectory: true)
        }
    }

    private var url: URL { directory.appendingPathComponent(filename) }

    var hasSave: Bool { FileManager.default.fileExists(atPath: url.path) }

    func load() -> GSSaveState? {
        guard let data = try? Data(contentsOf: url),
              let state = try? JSONDecoder().decode(GSSaveState.self, from: data),
              state.version == GSSaveState.currentVersion
        else { return nil }
        return state
    }

    @discardableResult
    func save(_ state: GSSaveState) -> Bool {
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try JSONEncoder().encode(state).write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    func clear() { try? FileManager.default.removeItem(at: url) }
}

// MARK: - Runtime

@Observable
final class GSGameLogic {

    enum Screen: Equatable {
        case title
        case world
        case battle
        case party
        case ending(String)
    }

    let content: GSContent?
    let contentError: String?
    private let store: GSSaveStore
    private let maps: [String: TMMap]
    private(set) var random: TMRandomSource

    private(set) var screen: Screen = .title
    private(set) var state: GSSaveState?
    private(set) var world: TMWorld?
    private(set) var battle: GSBattle?
    private(set) var notice: String?
    private(set) var pendingEncounter: GSEncounter?

    /// The world's murmur — Fallout's message log. Entering a place, looking at
    /// a thing, searching a pot: each prints a line here. It is most of what
    /// separates exploring from merely traversing.
    private(set) var log: [String] = []

    func append(toLog line: String?) {
        guard let line, !line.isEmpty else { return }
        log.append(line)
        if log.count > 5 { log.removeFirst(log.count - 5) }
        notice = nil        // the log supersedes the old single-banner channel
    }

    /// One conversation at a time; flags land in the save.
    let dialogueRunner = TMDialogueRunner()

    var hasSave: Bool { store.hasSave }

    init(content: GSContent? = nil,
         maps: [String: TMMap]? = nil,
         store: GSSaveStore = GSSaveStore(),
         random: TMRandomSource = TMSystemRandom()) {

        if let content {
            self.content = content
            self.contentError = nil
        } else {
            do {
                self.content = try GSContentLoader.loadBundled()
                self.contentError = nil
            } catch {
                self.content = nil
                self.contentError = error.localizedDescription
            }
        }
        self.maps = maps ?? ((try? TMMapLoader.loadAll(in: "Maps/Sunstone")) ?? [:])
        self.store = store
        self.random = random
    }

    // MARK: Lifecycle

    func newGame() {
        guard let content else { return }
        let seed = UInt64.random(in: 1...UInt64.max)
        state = GSSaveState(startMap: content.startMap,
                            at: maps[content.startMap]?.spawn ?? TMPoint(x: 1, y: 1),
                            seed: seed)
        random = TMSeededRandom(seed: seed)
        buildWorld()
        screen = .world
        notice = "The lamp on the summit has gone out."
        save()
    }

    func continueGame() {
        guard let loaded = store.load() else { return }
        state = loaded
        random = TMSeededRandom(seed: loaded.seed)
        buildWorld()
        screen = .world
    }

    private func buildWorld() {
        guard let current = state, !maps.isEmpty, let content else { return }
        let built = TMWorld(maps: maps, startMap: current.mapID, start: current.position)
        built.flags = current.flags
        built.objectStates = objectStates(on: current.mapID, from: current)
        built.teleport(to: current.position, facing: current.facingDirection)

        // The engine asks; the transition table answers.
        built.isSolid = { [weak self] object, state in
            guard let kind = content.objectKind(object.kind) else { return object.blocks }
            _ = self
            return kind.isSolid(in: state)
        }

        built.wanderRandom = random
        built.onWarp = { [weak self] _ in self?.didChangeMap() }
        built.onInteract = { [weak self] object in self?.interact(with: object) }
        built.onZone = { [weak self] zone, _ in self?.enterZone(zone) }
        world = built
    }

    /// Object state is stored per map, so switching maps swaps the overlay.
    private func objectStates(on mapID: String, from state: GSSaveState) -> [String: String] {
        var overlay: [String: String] = [:]
        for (key, value) in state.objectStates {
            let parts = key.split(separator: "/", maxSplits: 1)
            if parts.count == 2, parts[0] == mapID {
                overlay[String(parts[1])] = value
            }
        }
        return overlay
    }

    private func didChangeMap() {
        guard var current = state, let world else { return }
        current.mapID = world.map.id
        current.position = world.position
        state = current
        world.objectStates = objectStates(on: world.map.id, from: current)
        // The arrival line prints once per visit, not once per game — coming
        // back to a place should still feel like arriving somewhere.
        append(toLog: world.map.enterText)
        save()
    }

    func didFinishStep() {
        guard var current = state, let world else { return }
        current.position = world.position
        current.mapID = world.map.id
        current.facingDirection = world.facing
        state = current
    }

    // MARK: Abilities and puzzles

    var abilities: [GSAbility] {
        GSAbility.allCases.filter { state?.abilities.contains($0) ?? false }
    }

    /// Applies an ability to whatever the player is facing.
    ///
    /// Returns a sentence about what happened, including when nothing did — a
    /// silent failure in a puzzle game reads as a bug. `solvedSomething` reports
    /// whether the world actually changed, so the view can decide about feedback;
    /// haptics are a UI concern and do not belong down here.
    private(set) var solvedSomething = false

    @discardableResult
    func use(_ ability: GSAbility) -> String {
        solvedSomething = false
        guard let content, let world, var current = state else { return "" }
        guard current.abilities.contains(ability) else { return "You do not know \(ability.displayName)." }

        guard let object = world.map.object(at: world.facedPoint),
              let kind = content.objectKind(object.kind) else {
            notice = "Nothing here answers."
            return notice!
        }

        let currentState = world.state(of: object)
        guard let next = kind.result(of: ability, from: currentState) else {
            // Telling the player what it *would* answer to, once they have that
            // ability, is what turns a locked door into a signpost.
            let responders = kind.responders(from: currentState)
                .filter { current.abilities.contains($0) }
            notice = responders.isEmpty
                ? "\(ability.displayName) does nothing to this."
                : "It answers to \(responders.map(\.displayName).joined(separator: " or "))."
            return notice!
        }

        current.objectStates[GSSaveState.key(map: world.map.id, object: object.id)] = next
        current.puzzlesSolved += 1
        if let flag = kind.states[next]?.flag {
            current.flags.insert(flag)
        }
        state = current
        world.objectStates[object.id] = next
        world.flags = current.flags
        solvedSomething = true

        notice = kind.states[next]?.describe ?? "The way opens."
        save()
        return notice!
    }

    /// The Look verb: whatever is in front of you, say something about it.
    /// An object interaction wins; then a one-time find; then a look line;
    /// then an honest nothing. Silence is never the answer — Fallout's log
    /// always replies, and that reply is the texture of exploring.
    func look() {
        guard let world, !world.isStepping else { return }
        if world.interact() != nil { return }

        let spot = world.facedPoint
        if let find = world.map.find(at: spot) {
            let key = "found_\(world.map.id)_\(spot.x)_\(spot.y)"
            if !(state?.flags.contains(key) ?? false) {
                append(toLog: find.text)
                if var current = state {
                    current.flags.insert(key)
                    if let extra = find.sets { current.flags.insert(extra) }
                    state = current
                    world.flags = current.flags
                    save()
                }
                return
            }
        }
        if let look = world.map.look(at: spot) {
            append(toLog: look.text)
            return
        }
        append(toLog: "Nothing that wants looking at.")
    }

    private func interact(with object: TMObject) {
        guard let content, let world else { return }

        switch object.kind {
        case "npc":
            guard let id = object.script,
                  let dialogue = content.dialogue(id),
                  let current = state else { return }
            dialogueRunner.onSetFlag = { [weak self] flag in
                guard let self, var now = self.state else { return }
                now.flags.insert(flag)
                self.state = now
                self.world?.flags = now.flags
            }
            dialogueRunner.onEnd = { [weak self] in
                self?.world?.isInputLocked = false
                self?.save()
            }
            world.isInputLocked = true
            dialogueRunner.begin(dialogue, speaker: object.id, flags: current.flags)
            return
        case "sign":
            notice = object.script
            return
        case "rest":
            restoreParty()
            notice = "You rest. Everyone is whole again."
            return
        case "fight":
            guard let id = object.script, let encounter = content.encounter(id) else { return }
            if let flag = encounter.flag, state?.flags.contains(flag) ?? false {
                notice = "Nothing left to fight here."
                return
            }
            begin(encounter)
            return
        default:
            break
        }

        // Anything else with rules is a puzzle object: say what it responds to.
        guard let kind = content.objectKind(object.kind) else { return }
        let currentState = world.state(of: object)
        if let described = kind.state(currentState)?.describe {
            notice = described
        } else {
            let responders = kind.responders(from: currentState)
            notice = responders.isEmpty
                ? "It does not move."
                : "It looks like it would answer to \(responders.map(\.displayName).joined(separator: " or "))."
        }
    }

    private func enterZone(_ zone: TMZone) {
        guard zone.kind == .trigger, let content,
              let encounter = content.encounter(zone.key) else { return }
        if let flag = encounter.flag, state?.flags.contains(flag) ?? false { return }
        begin(encounter)
    }

    // MARK: Battles

    private func begin(_ encounter: GSEncounter) {
        guard let content, let current = state else { return }
        let party = content.fighters.filter { fighter in
            guard let required = fighter.requires else { return true }
            return current.flags.contains(required)
        }
        guard let live = GSBattle(party: party, encounter: encounter,
                                  content: content, random: random) else { return }

        // Wounds carry between fights, so retreating to rest is a real choice.
        for index in live.allies.indices {
            if let carried = current.health[live.allies[index].id] {
                live.setHealth(of: index, to: carried)
            }
        }

        battle = live
        pendingEncounter = encounter
        notice = encounter.intro
        world?.isInputLocked = true
        screen = .battle
    }

    func concludeBattle() {
        guard let battle, var current = state else { return }

        for ally in battle.allies {
            current.health[ally.id] = max(ally.health, ally.isDown ? 1 : ally.health)
        }

        switch battle.outcome {
        case .won:
            current.battlesWon += 1
            if let encounter = pendingEncounter {
                if let flag = encounter.flag { current.flags.insert(flag) }
                if let granted = encounter.grants {
                    current.abilities.insert(granted)
                    notice = "You learn \(granted.displayName). \(granted.blurb)"
                } else {
                    notice = "The way is clear."
                }
                if let reward = encounter.reward { current.flags.insert(reward) }
            }
        case .lost:
            // Losing costs the walk back, not the run.
            notice = "You wake at the last place you rested."
            for key in current.health.keys { current.health[key] = nil }
            current.mapID = content?.startMap ?? current.mapID
            current.position = maps[current.mapID]?.spawn ?? current.position
        case .ongoing:
            break
        }

        state = current
        self.battle = nil
        pendingEncounter = nil
        buildWorld()
        world?.isInputLocked = false

        if let ending = resolveEnding(current) {
            screen = .ending(ending.id)
        } else {
            screen = .world
        }
        save()
    }

    private func resolveEnding(_ current: GSSaveState) -> GSEnding? {
        content?.endings.first { ending in
            ending.requires.allSatisfy { current.flags.contains($0) }
        }
    }

    func ending(_ id: String) -> GSEnding? {
        content?.endings.first { $0.id == id }
    }

    // MARK: Party

    func restoreParty() {
        guard var current = state else { return }
        current.health.removeAll()
        state = current
        save()
    }

    var party: [GSFighter] {
        guard let content, let current = state else { return [] }
        return content.fighters.filter { fighter in
            guard let required = fighter.requires else { return true }
            return current.flags.contains(required)
        }
    }

    func health(of fighter: GSFighter) -> Int {
        state?.health[fighter.id] ?? fighter.maxHealth
    }

    /// The palette of wherever the player is standing.
    ///
    /// A battle is not a separate place: it happens here, and it should be lit
    /// by here. Falls back to the map's own declaration when there is no world
    /// yet — the title screen, or a run that has not started.
    var scenePalette: ISOPalette {
        ISOPalette.named(world?.map.palette)
    }

    func show(_ screen: Screen) { self.screen = screen }
    func clearNotice() { notice = nil }

    func save() {
        guard let state else { return }
        store.save(state)
        publishStatistics()
    }

    // MARK: Scoreboard

    static var abilitiesFound: Int { UserDefaults.standard.integer(forKey: "SunstoneAbilities") }
    static var puzzlesSolved: Int { UserDefaults.standard.integer(forKey: "SunstonePuzzles") }
    static var gamesPlayed: Int { UserDefaults.standard.integer(forKey: "SunstoneGamesPlayed") }

    func publishStatistics() {
        guard let state else { return }
        let defaults = UserDefaults.standard
        defaults.set(max(state.abilities.count, GSGameLogic.abilitiesFound), forKey: "SunstoneAbilities")
        defaults.set(max(state.puzzlesSolved, GSGameLogic.puzzlesSolved), forKey: "SunstonePuzzles")
    }

    func recordGameStarted() {
        UserDefaults.standard.set(GSGameLogic.gamesPlayed + 1, forKey: "SunstoneGamesPlayed")
    }
}
