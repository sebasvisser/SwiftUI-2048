//
//  PKVoyage.swift
//  SwiftUI2048
//
//  Thalassa — the boat.
//
//  This is the Voyage's whole runtime: which island the boat is at, and the
//  one crossing it may currently be making. Like TMWorld it owns no timer —
//  the view drives it from TimelineView(.animation) via `advance(by:)`, so
//  nothing on the run loop retains it.
//
//  Whether a crossing meets a creature is decided BEFORE it starts, by the
//  game logic rolling the run's seeded stream. The voyage just carries the
//  answer ("an encounter fires at 0.6 of the way across") and reports when
//  the boat gets there. Determinism stays where the seed is.
//

import Foundation
import Observation

@Observable
final class PKVoyage {

    /// One crossing in progress.
    struct Sailing: Equatable {
        let route: PKRoute
        /// True when travelling from `route.from` toward `route.to`.
        let forward: Bool
        /// 0...1 along the polyline, by arc length.
        var progress: Double = 0
        /// Seconds the whole crossing takes, from the route's chart length.
        let duration: Double
        /// Fraction of the way across at which a creature strikes, if one does.
        var encounterAt: Double?
        /// True while a battle owns the screen; the boat holds its position.
        var paused = false

        var destination: String { forward ? route.to : route.from }
        var origin: String { forward ? route.from : route.to }
    }

    // MARK: State

    private(set) var islandID: String
    private(set) var sailing: Sailing?

    /// Called when the boat reaches the far quay, after `islandID` updates.
    var onArrive: ((String) -> Void)?
    /// Called once when the crossing reaches its encounter point. The voyage
    /// pauses itself first; `resume()` continues after the battle.
    var onEncounter: ((PKRoute) -> Void)?

    let chart: PKChart

    init(chart: PKChart, at islandID: String) {
        self.chart = chart
        self.islandID = islandID
    }

    var isSailing: Bool { sailing != nil }

    // MARK: Crossing

    /// Seconds per unit of chart distance. The archipelago spans roughly a
    /// unit, so a long leg takes about eight seconds and a short hop three —
    /// long enough to feel like leaving, short enough to never nag.
    static let secondsPerUnit: Double = 11

    func beginSailing(_ route: PKRoute, encounterAt: Double?) {
        guard sailing == nil, route.from == islandID || route.to == islandID else { return }
        let forward = route.from == islandID
        let length = PKVoyage.length(of: polyline(for: route))
        sailing = Sailing(route: route,
                          forward: forward,
                          duration: max(2.5, length * PKVoyage.secondsPerUnit),
                          encounterAt: encounterAt)
    }

    /// Advances the crossing. `delta` is seconds since the last call.
    func advance(by delta: TimeInterval) {
        guard var current = sailing, !current.paused, delta > 0 else { return }

        current.progress = min(1, current.progress + delta / current.duration)

        if let at = current.encounterAt, current.progress >= at {
            current.encounterAt = nil
            current.paused = true
            sailing = current
            onEncounter?(current.route)
            return
        }

        if current.progress >= 1 {
            islandID = current.destination
            sailing = nil
            onArrive?(islandID)
            return
        }

        sailing = current
    }

    /// The battle is over and the boat may carry on.
    func resume() {
        sailing?.paused = false
    }

    /// The party is down; whatever crossing was underway is not completed.
    /// The caller decides where the player wakes up.
    func abandonCrossing(at island: String) {
        sailing = nil
        islandID = island
    }

    // MARK: Geometry

    /// The route's full polyline in unit chart coordinates, from → via → to.
    func polyline(for route: PKRoute) -> [CGPoint] {
        var points: [CGPoint] = []
        if let from = chart.island(route.from) { points.append(from.point) }
        points.append(contentsOf: route.via.compactMap { pair in
            pair.count == 2 ? CGPoint(x: pair[0], y: pair[1]) : nil
        })
        if let to = chart.island(route.to) { points.append(to.point) }
        return points
    }

    static func length(of polyline: [CGPoint]) -> Double {
        guard polyline.count > 1 else { return 0 }
        return zip(polyline, polyline.dropFirst()).reduce(0) { total, pair in
            total + hypot(pair.1.x - pair.0.x, pair.1.y - pair.0.y)
        }
    }

    /// A point a fraction of the way along a polyline, by arc length.
    static func point(along polyline: [CGPoint], fraction: Double) -> CGPoint {
        guard let first = polyline.first else { return .zero }
        guard polyline.count > 1 else { return first }

        let total = length(of: polyline)
        guard total > 0 else { return first }
        var remaining = min(max(fraction, 0), 1) * total

        for (a, b) in zip(polyline, polyline.dropFirst()) {
            let segment = hypot(b.x - a.x, b.y - a.y)
            if remaining <= segment, segment > 0 {
                let t = remaining / segment
                return CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
            }
            remaining -= segment
        }
        return polyline[polyline.count - 1]
    }

    /// Where to draw the boat, in unit chart coordinates. Docked, it rides at
    /// anchor west of its island — never over the marker, never over the
    /// lettering below it.
    var boatPosition: CGPoint {
        if let current = sailing {
            var line = polyline(for: current.route)
            if !current.forward { line.reverse() }
            return PKVoyage.point(along: line, fraction: eased(current.progress))
        }
        guard let island = chart.island(islandID) else { return .zero }
        return CGPoint(x: island.point.x - 0.062, y: island.point.y + 0.012)
    }

    /// The direction the bow points, in unit coordinates. Zero when docked.
    var boatHeading: CGVector {
        guard let current = sailing else { return .zero }
        var line = polyline(for: current.route)
        if !current.forward { line.reverse() }
        let here = PKVoyage.point(along: line, fraction: eased(current.progress))
        let ahead = PKVoyage.point(along: line, fraction: min(1, eased(current.progress) + 0.02))
        return CGVector(dx: ahead.x - here.x, dy: ahead.y - here.y)
    }

    /// Slow out of the harbour, steady across, slow to the quay.
    private func eased(_ t: Double) -> Double {
        t * t * (3 - 2 * t)
    }
}
