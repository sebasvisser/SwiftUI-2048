//
//  KRMapView.swift
//  SwiftUI2048
//
//  Kingsreach — the adventure map.
//
//  One Canvas, as in the tilemap games: a 36x36 realm is 1296 tiles and SwiftUI
//  will not move that many views together. Only the tiles inside the camera
//  window are drawn.
//
//  Terrain is painted rather than tiled from a sheet. That is a deliberate
//  choice for this slice — the shapes here are flat colour with a material
//  boundary, so the map reads cleanly at phone size today and the drawing seam
//  is narrow enough that a forged tileset can drop into `paintTerrain` later
//  without touching anything else.
//

import SwiftUI

struct KRMapView: View {

    let game: KRGameLogic
    /// On-screen size of one tile at zoom 1.
    var baseTileSide: CGFloat = 34

    @Binding var camera: CGPoint
    @State private var zoom: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    /// Clamped so a tile is never too small to hit with a thumb, nor so large
    /// that the realm stops being readable as a map.
    private var tileSide: CGFloat {
        min(max(baseTileSide * zoom * pinch, 22), 64)
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                draw(in: &context, size: size)
            }
            .contentShape(Rectangle())
            .gesture(dragGesture(viewport: geometry.size))
            .gesture(
                MagnifyGesture()
                    .updating($pinch) { value, state, _ in state = value.magnification }
                    .onEnded { value in
                        zoom = min(max(zoom * value.magnification, 22 / baseTileSide),
                                   64 / baseTileSide)
                    }
            )
            .onTapGesture { location in
                guard let tile = tile(at: location, viewport: geometry.size) else { return }
                game.tapTile(tile)
            }
        }
        .background(Color.Compass.navyDeep)
        .accessibilityElement()
        .accessibilityLabel("Adventure map")
        .accessibilityValue(accessibilityDescription)
        .accessibilityAddTraits(.updatesFrequently)
    }

    // MARK: - Camera

    /// Top-left tile of the camera window, in tile units.
    private func origin(viewport: CGSize) -> CGPoint {
        let across = viewport.width / tileSide
        let down = viewport.height / tileSide
        let maxX = max(0, CGFloat(game.state.map.width) - across)
        let maxY = max(0, CGFloat(game.state.map.height) - down)
        return CGPoint(x: min(max(camera.x - across / 2, 0), maxX),
                       y: min(max(camera.y - down / 2, 0), maxY))
    }

    private func dragGesture(viewport: CGSize) -> some Gesture {
        DragGesture()
            .onChanged { value in
                camera.x -= value.translation.width / tileSide / 12
                camera.y -= value.translation.height / tileSide / 12
                clampCamera(viewport: viewport)
            }
    }

    private func clampCamera(viewport: CGSize) {
        camera.x = min(max(camera.x, 0), CGFloat(game.state.map.width))
        camera.y = min(max(camera.y, 0), CGFloat(game.state.map.height))
    }

    private func tile(at point: CGPoint, viewport: CGSize) -> KRCoord? {
        let start = origin(viewport: viewport)
        let coord = KRCoord(x: Int(point.x / tileSide + start.x),
                            y: Int(point.y / tileSide + start.y))
        return game.state.map.contains(coord) ? coord : nil
    }

    // MARK: - Drawing

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        let map = game.state.map
        let start = origin(viewport: size)
        let firstX = Int(start.x)
        let firstY = Int(start.y)
        let across = Int(size.width / tileSide) + 2
        let down = Int(size.height / tileSide) + 2

        // Sub-tile offset, so panning is smooth rather than snapping a tile at a time.
        let shiftX = (start.x - CGFloat(firstX)) * tileSide
        let shiftY = (start.y - CGFloat(firstY)) * tileSide

        func rect(_ c: KRCoord) -> CGRect {
            CGRect(x: CGFloat(c.x - firstX) * tileSide - shiftX,
                   y: CGFloat(c.y - firstY) * tileSide - shiftY,
                   width: tileSide, height: tileSide)
        }

        // 1 — terrain
        for dy in 0..<down {
            for dx in 0..<across {
                let c = KRCoord(x: firstX + dx, y: firstY + dy)
                guard map.contains(c) else { continue }
                let frame = rect(c)
                let revealed = game.isRevealed(c)
                guard revealed else {
                    context.fill(Path(frame), with: .color(Color.Compass.navyDeep))
                    continue
                }
                let terrain = map[c].terrain
                // Painted over a warm ground rather than laid down flat: the
                // palette has no brown in it, and a half-strength terracotta on
                // parchment reads as earth where full strength reads as alarm.
                context.fill(Path(frame), with: .color(Color.Compass.surfaceWarm))
                context.fill(Path(frame),
                             with: .color(colour(forTerrain: terrain)
                                .opacity(wash(forTerrain: terrain))))
                // Terrain costs movement, so which terrain it is must be legible
                // to someone who cannot separate olive from terracotta.
                drawTexture(forTerrain: terrain, in: &context, rect: frame)
                // A hairline grid: it makes distances countable, which is the
                // whole skill of planning a march.
                context.stroke(Path(frame), with: .color(Color.Compass.navyDeep.opacity(0.18)),
                               lineWidth: 0.5)
            }
        }

        // 2 — the route the player is considering
        drawRoute(in: &context, rect: rect)

        // 3 — objects
        for dy in 0..<down {
            for dx in 0..<across {
                let c = KRCoord(x: firstX + dx, y: firstY + dy)
                guard map.contains(c), game.isRevealed(c),
                      let object = map.object(at: c) else { continue }
                drawObject(object, at: c, in: &context, rect: rect(c))
            }
        }

        // 4 — heroes on top of everything
        for hero in game.state.heroes where game.isRevealed(hero.position) {
            drawHero(hero, in: &context, rect: rect(hero.position))
        }
    }

    private func drawRoute(in context: inout GraphicsContext,
                           rect: (KRCoord) -> CGRect) {
        let reachable = Set(game.previewReachable)
        guard !game.previewPath.isEmpty else { return }

        for (index, step) in game.previewPath.enumerated() {
            let frame = rect(step)
            let isReachable = reachable.contains(step)
            let isLast = index == game.previewPath.count - 1
            // Reachable today is a filled pip; beyond today is a hollow one, so
            // the limit of the day's march is visible without reading a number.
            let side = tileSide * (isLast ? 0.42 : 0.26)
            let dot = CGRect(x: frame.midX - side / 2, y: frame.midY - side / 2,
                             width: side, height: side)
            if isReachable {
                context.fill(Path(ellipseIn: dot), with: .color(Color.Compass.gold))
            } else {
                context.stroke(Path(ellipseIn: dot),
                               with: .color(Color.Compass.gold.opacity(0.7)), lineWidth: 2)
            }
        }
    }

    private func drawObject(_ object: KRMapObject,
                            at c: KRCoord,
                            in context: inout GraphicsContext,
                            rect frame: CGRect) {

        // Owned things carry their holder's banner colour as a plate behind the
        // glyph; the glyph itself always says what the thing is.
        var plate = Color.Compass.surfaceElevated.opacity(0.85)
        switch object {
        case .mine(_, let owner, _):
            if let owner { plate = colour(for: owner).opacity(0.9) }
        case .town(let id):
            if let owner = game.state.town(id)?.owner { plate = colour(for: owner).opacity(0.9) }
        default:
            break
        }

        let inset = frame.insetBy(dx: tileSide * 0.12, dy: tileSide * 0.12)
        context.fill(Path(roundedRect: inset, cornerRadius: tileSide * 0.18),
                     with: .color(plate))

        var symbol = context.resolve(Image(systemName: object.icon))
        symbol.shading = .color(Color.Compass.navyDeep)
        let glyph = CGSize(width: tileSide * 0.5, height: tileSide * 0.5)
        context.draw(symbol, in: CGRect(x: frame.midX - glyph.width / 2,
                                        y: frame.midY - glyph.height / 2,
                                        width: glyph.width, height: glyph.height))
    }

    private func drawHero(_ hero: KRHero,
                          in context: inout GraphicsContext,
                          rect frame: CGRect) {

        let isSelected = hero.id == game.selectedHeroID
        // Inset enough that a hero standing in a town does not erase the town.
        let disc = frame.insetBy(dx: tileSide * 0.2, dy: tileSide * 0.2)

        context.fill(Path(ellipseIn: disc), with: .color(colour(for: hero.owner)))
        context.stroke(Path(ellipseIn: disc),
                       with: .color(isSelected ? Color.Compass.gold : Color.Compass.navyDeep),
                       lineWidth: isSelected ? 3 : 1.5)

        var symbol = context.resolve(Image(systemName: hero.icon))
        symbol.shading = .color(.white)
        let glyph = CGSize(width: tileSide * 0.34, height: tileSide * 0.34)
        context.draw(symbol, in: CGRect(x: frame.midX - glyph.width / 2,
                                        y: frame.midY - glyph.height / 2,
                                        width: glyph.width, height: glyph.height))

        // A hero standing in their own town is a coral disc on a coral plate,
        // which reads as one blob. Whatever they are standing on gets a badge in
        // the corner so the tile still says what is underneath.
        guard let object = game.state.map.object(at: hero.position) else { return }
        let badgeSide = tileSide * 0.4
        let badge = CGRect(x: frame.minX + 1, y: frame.minY + 1,
                           width: badgeSide, height: badgeSide)
        context.fill(Path(roundedRect: badge, cornerRadius: badgeSide * 0.25),
                     with: .color(Color.Compass.surfaceElevated))
        var badgeSymbol = context.resolve(Image(systemName: object.icon))
        badgeSymbol.shading = .color(Color.Compass.navyDeep)
        context.draw(badgeSymbol, in: badge.insetBy(dx: badgeSide * 0.18, dy: badgeSide * 0.18))
    }

    // MARK: - Palette

    /// Terrain colours come from the Compass game palette, so the map sits in
    /// the same world as the rest of the app and adapts with it.
    private func colour(forTerrain id: String) -> Color {
        switch id {
        case "grass":  return Color.Compass.olive
        case "dirt":   return Color.Compass.terracottaDeep
        case "sand":   return Color.Compass.goldLight
        case "snow":   return Color.Compass.skyMist
        case "swamp":  return Color.Compass.oliveDeep
        case "rough":  return Color.Compass.terracottaLight
        case "lava":   return Color.Compass.terracotta
        case "water":  return Color.Compass.aegean
        case "rock":   return Color.Compass.navyDeep
        default:       return Color.Compass.olive
        }
    }

    /// How strongly a terrain colour is laid over the warm ground. Ground you
    /// walk on is muted; water and rock stay emphatic because they stop you.
    private func wash(forTerrain id: String) -> Double {
        switch id {
        case "grass":  return 0.85
        case "dirt":   return 0.50
        case "sand":   return 0.50
        case "snow":   return 0.85
        case "swamp":  return 0.80
        case "rough":  return 0.42
        case "lava":   return 0.90
        case "water":  return 1.0
        case "rock":   return 1.0
        default:       return 0.85
        }
    }

    /// A quiet mark per terrain, so terrain is never signalled by hue alone.
    /// Deliberately cheap — a few strokes a tile, over roughly a hundred tiles.
    private func drawTexture(forTerrain id: String,
                             in context: inout GraphicsContext,
                             rect frame: CGRect) {
        let ink = Color.Compass.navyDeep.opacity(0.28)
        let unit = frame.width
        var path = Path()

        switch id {
        case "grass":
            // Two short blades.
            for dx in [0.32, 0.62] {
                path.move(to: CGPoint(x: frame.minX + unit * dx, y: frame.minY + unit * 0.62))
                path.addLine(to: CGPoint(x: frame.minX + unit * dx, y: frame.minY + unit * 0.44))
            }
        case "dirt":
            // Furrows.
            for dy in [0.36, 0.62] {
                path.move(to: CGPoint(x: frame.minX + unit * 0.26, y: frame.minY + unit * dy))
                path.addLine(to: CGPoint(x: frame.minX + unit * 0.7, y: frame.minY + unit * dy))
            }
        case "sand", "snow":
            // Stipple.
            for (dx, dy) in [(0.32, 0.36), (0.62, 0.5), (0.4, 0.66)] {
                path.addEllipse(in: CGRect(x: frame.minX + unit * dx, y: frame.minY + unit * dy,
                                           width: unit * 0.08, height: unit * 0.08))
            }
        case "swamp":
            // Standing water.
            for dy in [0.4, 0.6] {
                path.move(to: CGPoint(x: frame.minX + unit * 0.28, y: frame.minY + unit * dy))
                path.addQuadCurve(to: CGPoint(x: frame.minX + unit * 0.7, y: frame.minY + unit * dy),
                                  control: CGPoint(x: frame.minX + unit * 0.5,
                                                   y: frame.minY + unit * (dy - 0.12)))
            }
        case "rough":
            // Scree.
            for (dx, dy) in [(0.3, 0.6), (0.55, 0.44)] {
                path.move(to: CGPoint(x: frame.minX + unit * dx, y: frame.minY + unit * dy))
                path.addLine(to: CGPoint(x: frame.minX + unit * (dx + 0.1),
                                         y: frame.minY + unit * (dy - 0.14)))
                path.addLine(to: CGPoint(x: frame.minX + unit * (dx + 0.2),
                                         y: frame.minY + unit * dy))
            }
        case "lava":
            // Cracks.
            path.move(to: CGPoint(x: frame.minX + unit * 0.28, y: frame.minY + unit * 0.66))
            path.addLine(to: CGPoint(x: frame.minX + unit * 0.48, y: frame.minY + unit * 0.44))
            path.addLine(to: CGPoint(x: frame.minX + unit * 0.72, y: frame.minY + unit * 0.6))
        case "water":
            // Waves.
            for dy in [0.38, 0.58] {
                path.move(to: CGPoint(x: frame.minX + unit * 0.22, y: frame.minY + unit * dy))
                path.addQuadCurve(to: CGPoint(x: frame.minX + unit * 0.52, y: frame.minY + unit * dy),
                                  control: CGPoint(x: frame.minX + unit * 0.37,
                                                   y: frame.minY + unit * (dy - 0.1)))
                path.addQuadCurve(to: CGPoint(x: frame.minX + unit * 0.8, y: frame.minY + unit * dy),
                                  control: CGPoint(x: frame.minX + unit * 0.66,
                                                   y: frame.minY + unit * (dy + 0.1)))
            }
        case "rock":
            // A peak: the one terrain you cannot cross.
            path.move(to: CGPoint(x: frame.minX + unit * 0.24, y: frame.minY + unit * 0.7))
            path.addLine(to: CGPoint(x: frame.minX + unit * 0.5, y: frame.minY + unit * 0.28))
            path.addLine(to: CGPoint(x: frame.minX + unit * 0.76, y: frame.minY + unit * 0.7))
            path.closeSubpath()
        default:
            return
        }

        if id == "rock" {
            context.fill(path, with: .color(Color.Compass.skyPale.opacity(0.35)))
        } else {
            context.stroke(path, with: .color(ink), lineWidth: max(0.8, unit * 0.035))
        }
    }

    private func colour(for player: KRPlayerID) -> Color {
        switch player {
        case .crimson: return Color.Compass.coral
        case .azure:   return Color.Compass.aegean
        case .verdant: return Color.Compass.olive
        case .amber:   return Color.Compass.gold
        }
    }

    // MARK: - Accessibility

    /// A canvas is opaque to VoiceOver, so the map describes itself: where the
    /// selected hero stands, what is beside them, and what the route would cost.
    private var accessibilityDescription: String {
        guard let hero = game.selectedHero else { return "No hero selected." }
        var parts = ["\(hero.name) at column \(hero.position.x + 1), row \(hero.position.y + 1)"]
        parts.append("\(hero.movement / 100) tiles of movement left")

        let nearby = hero.position.neighbours.compactMap { c -> String? in
            guard game.state.map.contains(c), game.isRevealed(c),
                  let object = game.state.map.object(at: c) else { return nil }
            return object.displayName
        }
        if !nearby.isEmpty {
            parts.append("Beside you: \(nearby.joined(separator: ", "))")
        }
        if !game.previewPath.isEmpty {
            parts.append("Route shown: \(game.previewReachable.count) of \(game.previewPath.count) tiles reachable today")
        }
        return parts.joined(separator: ". ") + "."
    }
}
