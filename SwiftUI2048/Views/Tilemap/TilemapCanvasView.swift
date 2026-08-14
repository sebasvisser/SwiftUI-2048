//
//  TilemapCanvasView.swift
//  SwiftUI2048
//
//  Draws a tilemap and whatever is standing on it.
//
//  One Canvas rather than a view per tile: a 32x24 map is 768 tiles across three
//  layers, and SwiftUI will not keep up with two thousand views moving together.
//  Only the tiles inside the camera window are drawn.
//
//  `.interpolation(.none)` is applied to every image. Without it SwiftUI
//  smooths pixel art into mush at any scale that is not exactly 1:1.
//

import SwiftUI

struct TilemapCanvasView: View {

    let world: TMWorld
    let tileset: TMTileset?
    let sprites: TMSpriteAtlas?
    /// Who the player's frames are named after in the sprite atlas.
    var actorName: String = "player"
    /// On-screen size of one tile. Integer values keep pixel art sharp.
    var tileSide: CGFloat = 32

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The eight neighbours, in the order the forge assigns to the mask bits:
    /// N, NE, E, SE, S, SW, W, NW.
    static let neighbourhood: [(dx: Int, dy: Int)] = [
        (0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1),
    ]

    var body: some View {
        TimelineView(.animation(paused: !world.isStepping)) { timeline in
            Canvas { context, size in
                draw(in: &context, size: size)
            }
            .onChange(of: timeline.date) { previous, current in
                // Driving the clock from the timeline rather than a Timer means
                // nothing on the run loop retains the world.
                world.advance(by: current.timeIntervalSince(previous))
            }
        }
        .background(Color.Compass.surfaceSecondary)
        .clipped()
        .accessibilityRepresentation {
            // A canvas is opaque to VoiceOver, so the map is described instead.
            Text(accessibilityDescription)
        }
    }

    // MARK: - Drawing

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        let map = world.map
        let viewport = CGSize(width: size.width / tileSide, height: size.height / tileSide)
        let camera = world.cameraOrigin(viewportTiles: viewport)

        // One extra row and column each way so a tile part-way on screen still
        // draws rather than popping in at the edge.
        let firstX = Int(floor(camera.x)) - 1
        let firstY = Int(floor(camera.y)) - 1
        let lastX = Int(ceil(camera.x + viewport.width)) + 1
        let lastY = Int(ceil(camera.y + viewport.height)) + 1

        func screen(_ x: Double, _ y: Double) -> CGPoint {
            CGPoint(x: (x - camera.x) * tileSide, y: (y - camera.y) * tileSide)
        }

        func drawLayer(_ layer: [Int]?) {
            guard let tileset else { return }
            for y in firstY...lastY {
                for x in firstX...lastX {
                    let point = TMPoint(x: x, y: y)
                    guard let index = map.tile(layer, at: point),
                          let image = tileset.tile(index) else { continue }
                    let origin = screen(Double(x), Double(y))
                    context.draw(
                        Image(decorative: image, scale: 1).interpolation(.none),
                        in: CGRect(x: origin.x, y: origin.y, width: tileSide, height: tileSide)
                    )
                }
            }
        }

        // Ground is drawn from its own array because index 0 is a real tile
        // there, whereas on every other layer 0 means empty.
        if let tileset {
            for y in firstY...lastY {
                for x in firstX...lastX {
                    let point = TMPoint(x: x, y: y)
                    guard let index = map.groundTile(at: point) else { continue }
                    let origin = screen(Double(x), Double(y))
                    let rect = CGRect(x: origin.x, y: origin.y,
                                      width: tileSide, height: tileSide)

                    if let edge = tileset.edgeSet(for: index) {
                        // Two passes: what lies under this material, then the
                        // material itself cut to its neighbours. Where it is
                        // fully surrounded the cut is the whole tile, so the
                        // middle of a lawn costs the same as its edge.
                        if let under = tileset.tile(
                            tileset.variant(of: edge.beneath, x: x, y: y)) {
                            context.draw(Image(decorative: under, scale: 1)
                                .interpolation(.none), in: rect)
                        }
                        var mask = 0
                        for (bit, offset) in TilemapCanvasView.neighbourhood.enumerated() {
                            let neighbour = TMPoint(x: x + offset.dx, y: y + offset.dy)
                            // Off the map counts as more of the same, so a
                            // material never frays against the world's edge.
                            let same = map.contains(neighbour)
                                ? map.groundTile(at: neighbour) == index
                                : true
                            if same { mask |= 1 << bit }
                        }
                        if let cut = edge.tiles[mask] {
                            context.draw(Image(decorative: cut, scale: 1)
                                .interpolation(.none), in: rect)
                        }
                    } else if let image = tileset.tile(
                        tileset.variant(of: index, x: x, y: y)) {
                        context.draw(Image(decorative: image, scale: 1)
                            .interpolation(.none), in: rect)
                    }
                }
            }
        }

        drawLayer(map.decor)

        // Actors are collected as data and sorted by y, so someone lower on the
        // map covers someone higher. Collecting closures instead would capture
        // the inout GraphicsContext, which Swift rightly refuses.
        struct Actor {
            let y: Double
            let origin: CGPoint
            let image: CGImage?
            let placeholder: Color
            let isPlayer: Bool
        }
        var actors: [Actor] = []

        for object in world.visibleObjects {
            guard object.x >= firstX, object.x <= lastX,
                  object.y >= firstY, object.y <= lastY else { continue }
            actors.append(Actor(
                y: Double(object.y),
                origin: screen(Double(object.x), Double(object.y)),
                image: object.sprite.flatMap { sprites?.frame($0) },
                placeholder: Color.Compass.terracotta,
                isPlayer: false
            ))
        }

        let actor = world.renderPosition
        actors.append(Actor(
            y: actor.y,
            origin: screen(actor.x, actor.y),
            image: sprites?.walkFrame(actorName,
                                      facing: world.facing,
                                      step: world.isStepping ? world.walkFrame + 1 : 0),
            placeholder: Color.Compass.interactivePrimary,
            isPlayer: true
        ))

        for entry in actors.sorted(by: { $0.y < $1.y }) {
            if let image = entry.image {
                drawSprite(image, at: entry.origin, in: &context)
            } else {
                // A placeholder beats an invisible actor: a map with missing art
                // stays playable rather than becoming a puzzle about ghosts.
                let inset = tileSide * (entry.isPlayer ? 0.2 : 0.15)
                let box = CGRect(x: entry.origin.x + inset,
                                 y: entry.origin.y + inset,
                                 width: tileSide - inset * 2,
                                 height: tileSide - inset * 2)
                let shape = entry.isPlayer ? Path(ellipseIn: box)
                                           : Path(roundedRect: box, cornerRadius: 3)
                context.fill(shape, with: .color(entry.placeholder))
            }
        }

        drawLayer(map.overlay)
    }

    /// Sprites are taller than a tile and stand *on* it, so they are drawn
    /// bottom-aligned to the tile and centred across it.
    private func drawSprite(_ image: CGImage, at origin: CGPoint, in context: inout GraphicsContext) {
        let scale = tileSide / 32
        let width = CGFloat(image.width) * scale
        let height = CGFloat(image.height) * scale
        let rect = CGRect(x: origin.x + (tileSide - width) / 2,
                          y: origin.y + tileSide - height,
                          width: width, height: height)
        context.draw(Image(decorative: image, scale: 1).interpolation(.none), in: rect)
    }

    // MARK: - Accessibility

    private var accessibilityDescription: String {
        let map = world.map
        var parts = ["\(map.name). Position \(world.position.x), \(world.position.y)."]

        let facingName: String
        switch world.facing {
        case .up: facingName = "north"
        case .down: facingName = "south"
        case .left: facingName = "west"
        case .right: facingName = "east"
        }
        parts.append("Facing \(facingName).")

        if let ahead = map.object(at: world.facedPoint) {
            parts.append("\(ahead.kind) ahead.")
        } else if !world.canEnter(world.facedPoint) {
            parts.append("Blocked ahead.")
        } else {
            parts.append("Clear ahead.")
        }

        let open = GridDirection.allCases.filter { world.canEnter(world.position.stepped($0)) }
        if open.isEmpty {
            parts.append("No way out.")
        } else {
            let names = open.map { direction -> String in
                switch direction {
                case .up: return "north"
                case .down: return "south"
                case .left: return "west"
                case .right: return "east"
                }
            }
            parts.append("Open: \(names.joined(separator: ", ")).")
        }
        return parts.joined(separator: " ")
    }
}
