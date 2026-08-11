//
//  PKWalk.swift
//  SwiftUI2048
//
//  Thalassa — walking about inside a painting.
//
//  The grammar is the pre-rendered-background adventure's (Baldur's Gate,
//  the Final Fantasy VII–IX towns): a painted backdrop, a coarse walkable
//  region authored in the painting's own coordinate space, and a figure that
//  is SCALED BY DEPTH rather than sorted against cut-out scenery. Scale is
//  what sells the third dimension here, and it costs no extra art.
//
//  This file is deliberately small and knows nothing about SwiftUI. It is
//  also deliberately NOT TMWorld: that engine is Sunstone's, its grid is a
//  tilemap with warps and zones, and dragging it back into Thalassa is how
//  the two games started looking alike in the first place.
//

import Foundation

/// The walkable ground of one painted scene, as a coarse grid.
///
/// Coordinates are the painting's: unit x and y across the 16:9 image, the
/// same space the hotspots already live in, so a mesh and a hotspot can be
/// compared without converting anything.
struct PKWalkGrid: Codable, Equatable, Sendable {

    let columns: Int
    let rows: Int
    /// One string per row, '.' walkable and anything else not.
    let cells: [String]

    private func isOpen(column: Int, row: Int) -> Bool {
        guard row >= 0, row < rows, row < cells.count,
              column >= 0, column < columns else { return false }
        let line = Array(cells[row])
        guard column < line.count else { return false }
        return line[column] == "."
    }

    // MARK: Cells and points

    func cell(at point: CGPoint) -> (column: Int, row: Int) {
        (min(columns - 1, max(0, Int(point.x * Double(columns)))),
         min(rows - 1, max(0, Int(point.y * Double(rows)))))
    }

    /// The centre of a cell, in unit painting coordinates.
    func centre(column: Int, row: Int) -> CGPoint {
        CGPoint(x: (Double(column) + 0.5) / Double(columns),
                y: (Double(row) + 0.5) / Double(rows))
    }

    func isWalkable(_ point: CGPoint) -> Bool {
        let c = cell(at: point)
        return isOpen(column: c.column, row: c.row)
    }

    var walkableCells: [(column: Int, row: Int)] {
        (0..<rows).flatMap { row in
            (0..<columns).compactMap { column in
                isOpen(column: column, row: row) ? (column, row) : nil
            }
        }
    }

    /// The nearest walkable point to somewhere that may not be walkable —
    /// used to snap a tap on a wall to the ground in front of it, and to
    /// place the figure when a scene opens.
    func nearestWalkable(to point: CGPoint) -> CGPoint? {
        let target = cell(at: point)
        if isOpen(column: target.column, row: target.row) {
            return centre(column: target.column, row: target.row)
        }
        var best: (column: Int, row: Int)?
        var bestDistance = Double.greatestFiniteMagnitude
        for candidate in walkableCells {
            let dx = Double(candidate.column - target.column)
            let dy = Double(candidate.row - target.row)
            let distance = dx * dx + dy * dy
            if distance < bestDistance {
                bestDistance = distance
                best = candidate
            }
        }
        return best.map { centre(column: $0.column, row: $0.row) }
    }

    /// The vertical extent of the walkable ground, in unit y. The near edge
    /// is the bottom of the band and the far edge its top; the figure's
    /// scale is interpolated between them.
    var verticalRange: (near: Double, far: Double) {
        let occupied = walkableCells.map(\.row)
        guard let lowest = occupied.max(), let highest = occupied.min() else {
            return (near: 1, far: 0)
        }
        return (near: (Double(lowest) + 1) / Double(rows),
                far: Double(highest) / Double(rows))
    }

    // MARK: Routing

    /// A path of unit points from one place to another, or nil when the
    /// ground does not connect them. Breadth-first over four-connected
    /// cells: the meshes are at most 48×27, so the simplest correct search
    /// is also comfortably the fastest thing to reason about.
    func path(from start: CGPoint, to end: CGPoint) -> [CGPoint]? {
        let from = cell(at: start)
        guard let snapped = nearestWalkable(to: end) else { return nil }
        let to = cell(at: snapped)
        guard isOpen(column: from.column, row: from.row) else { return nil }
        if from == to { return [] }

        var cameFrom: [Int: Int] = [:]
        var seen: Set<Int> = [from.row * columns + from.column]
        var queue = [from]
        var head = 0

        while head < queue.count {
            let current = queue[head]
            head += 1
            if current == to { break }

            for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
                let nx = current.column + dx, ny = current.row + dy
                guard isOpen(column: nx, row: ny) else { continue }
                let key = ny * columns + nx
                guard !seen.contains(key) else { continue }
                seen.insert(key)
                cameFrom[key] = current.row * columns + current.column
                queue.append((nx, ny))
            }
        }

        let destination = to.row * columns + to.column
        guard seen.contains(destination) else { return nil }

        var steps: [CGPoint] = []
        var key = destination
        let origin = from.row * columns + from.column
        while key != origin {
            steps.append(centre(column: key % columns, row: key / columns))
            guard let previous = cameFrom[key] else { return nil }
            key = previous
        }
        return steps.reversed()
    }
}

/// Where the figure is, and where it is going. No timers: the view advances
/// this from `TimelineView(.animation)`, the same contract as the voyage.
@Observable
final class PKWalker {

    /// Unit points per second. A scene is one unit wide, so this crosses a
    /// painting in about four seconds — a walk, not a scurry.
    static let speed: Double = 0.26

    private(set) var position: CGPoint
    private(set) var route: [CGPoint] = []
    /// Distance walked, which drives the step cycle. Kept rather than a
    /// frame index so the cycle is continuous across a change of route.
    private(set) var travelled: Double = 0

    /// What to do on arrival — the LucasArts rule: touching a thing walks
    /// you to it and then does the obvious thing to it.
    private(set) var errand: String?

    var isWalking: Bool { !route.isEmpty }

    /// Which way the figure faces, for choosing its painted pose.
    enum Facing: String, Equatable, Sendable {
        case towards   // down the painting, toward the viewer
        case away      // up the painting, into the distance
        case left
        case right
    }
    private(set) var facing: Facing = .towards

    init(at position: CGPoint) {
        self.position = position
    }

    func stand(at point: CGPoint) {
        position = point
        route = []
        errand = nil
    }

    /// Sets off. `errand` is a hotspot id to activate on arrival, if any.
    func walk(_ path: [CGPoint], errand: String? = nil) {
        route = path
        self.errand = errand
    }

    func cancel() {
        route = []
        errand = nil
    }

    /// Advances along the route. Returns the errand when the figure arrives,
    /// so the caller can act on it exactly once.
    @discardableResult
    func advance(by delta: TimeInterval) -> String? {
        guard delta > 0, var next = route.first else { return nil }

        var budget = PKWalker.speed * delta
        while budget > 0, let target = route.first {
            next = target
            let dx = target.x - position.x
            let dy = target.y - position.y
            let distance = (dx * dx + dy * dy).squareRoot()

            if distance <= budget {
                position = target
                travelled += distance
                budget -= distance
                route.removeFirst()
            } else {
                let step = budget / distance
                position = CGPoint(x: position.x + dx * step, y: position.y + dy * step)
                travelled += budget
                budget = 0
            }
        }

        // Face the way the last movement went. The vertical axis wins ties
        // because a figure walking into the painting reads more strongly
        // than one edging sideways.
        let dx = next.x - position.x
        let dy = next.y - position.y
        if abs(dy) >= abs(dx) * 0.75 {
            if abs(dy) > 0.0001 { facing = dy > 0 ? .towards : .away }
        } else if abs(dx) > 0.0001 {
            facing = dx > 0 ? .right : .left
        }

        if route.isEmpty {
            let finished = errand
            errand = nil
            return finished
        }
        return nil
    }
}

/// How large the figure is drawn at a given depth, and the ground it stands
/// on. Pulled out of the view so it can be asserted about.
enum PKPerspective {

    /// Height of the figure as a fraction of the scene's height, at the near
    /// edge of the walkable ground and at the far edge. A figure that does
    /// not change size as it walks upstage reads as a sticker on a picture;
    /// this ratio is the whole illusion.
    static let nearHeight: Double = 0.30
    static let farHeight: Double = 0.13

    /// 0 at the far edge of the ground, 1 at the near edge.
    static func depth(of y: Double, near: Double, far: Double) -> Double {
        guard near > far else { return 1 }
        return min(1, max(0, (y - far) / (near - far)))
    }

    static func height(at y: Double, near: Double, far: Double) -> Double {
        let t = depth(of: y, near: near, far: far)
        return farHeight + (nearHeight - farHeight) * t
    }
}
