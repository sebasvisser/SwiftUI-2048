//
//  PKChartView.swift
//  SwiftUI2048
//
//  Thalassa — the living chart.
//
//  The whole world view is one Canvas: the sea, the depth lines, the rhumb
//  lines, the islands, the lettering, the boat. Nothing is an image tile;
//  like Sunstone's renderer this draws its world, but in a different
//  language — a nautical chart that fills itself in as you sail it.
//
//  Islands are tap targets laid over the canvas as real buttons, so VoiceOver
//  users sail the same chart everyone else does.
//

import SwiftUI

struct PKChartView: View {

    let game: PKGameLogic
    let voyage: PKVoyage

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var lastTick: Date?

    private var chart: PKChart { voyage.chart }
    private var flags: Set<String> { game.state?.flags ?? [] }
    private var discovered: Set<String> { game.state?.discovered ?? [] }

    var body: some View {
        GeometryReader { proxy in
            ZStack {
                TimelineView(.animation(paused: reduceMotion && !voyage.isSailing)) { context in
                    Canvas { ctx, size in
                        let time = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
                        drawSea(&ctx, size: size, time: time)
                        drawRoutes(&ctx, size: size)
                        drawIslands(&ctx, size: size)
                        drawBoat(&ctx, size: size, time: time)
                        drawCompassRose(&ctx, size: size)
                    }
                    .background {
                        // The clock that moves the boat. Clamped so a
                        // backgrounded app doesn't teleport on return.
                        Color.clear
                            .onChange(of: context.date) { _, date in
                                let delta = date.timeIntervalSince(lastTick ?? date)
                                lastTick = date
                                voyage.advance(by: min(max(delta, 0), 0.1))
                            }
                    }
                }
                .accessibilityHidden(true)

                islandTargets(in: proxy.size)
            }
        }
        .background(Color.Compass.navyDeep)
        .onChange(of: voyage.islandID) {
            Haptics.impact(.light)
        }
    }

    // MARK: - Projection

    /// Unit chart coordinates to screen points, inset so no marker or its
    /// lettering is ever clipped.
    private func project(_ point: CGPoint, in size: CGSize) -> CGPoint {
        let inset: CGFloat = 34
        return CGPoint(x: inset + point.x * (size.width - inset * 2),
                       y: inset + point.y * (size.height - inset * 2))
    }

    // MARK: - Sea

    private func drawSea(_ ctx: inout GraphicsContext, size: CGSize, time: Double) {
        // Depth: darker toward the bottom of the chart, the way soundings
        // deepen away from the coast the player starts on.
        ctx.fill(Path(CGRect(origin: .zero, size: size)),
                 with: .linearGradient(
                    Gradient(colors: [Color.Compass.navy, Color.Compass.navyDeep]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: 0, y: size.height)))

        // Shallows: a pale breath around every island, and dotted depth
        // contours — the marks that make a chart read as a chart. An island
        // the boat has never reached is hearsay, and hearsay glows less.
        for island in chart.islands {
            let centre = project(island.point, in: size)
            let known = discovered.contains(island.id)
            ctx.fill(Path(ellipseIn: CGRect(x: centre.x - 46, y: centre.y - 46,
                                            width: 92, height: 92)),
                     with: .radialGradient(
                        Gradient(colors: [Color.Compass.aegeanLight.opacity(known ? 0.22 : 0.08),
                                          .clear]),
                        center: centre, startRadius: 4, endRadius: 46))
            for radius in [30.0, 40.0] {
                ctx.stroke(Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius,
                                                  width: radius * 2, height: radius * 2)),
                           with: .color(Color.Compass.aegeanGlow.opacity(known ? 0.12 : 0.05)),
                           style: StrokeStyle(lineWidth: 0.8, dash: [1, 5]))
            }
        }

        // Waves: small paired arcs, seeded placement, drifting slowly. With
        // Reduce Motion the sea holds still and loses nothing it needs.
        var seed: UInt64 = 0x2048_2048
        for _ in 0..<64 {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let px = Double((seed >> 33) % 1000) / 1000 * size.width
            let py = Double((seed >> 13) % 1000) / 1000 * size.height
            let phase = Double(seed % 628) / 100
            let drift = sin(time * 0.35 + phase) * 3
            var wave = Path()
            wave.move(to: CGPoint(x: px + drift, y: py))
            wave.addQuadCurve(to: CGPoint(x: px + drift + 9, y: py),
                              control: CGPoint(x: px + drift + 4.5, y: py - 3))
            wave.move(to: CGPoint(x: px + drift + 12, y: py + 3))
            wave.addQuadCurve(to: CGPoint(x: px + drift + 18, y: py + 3),
                              control: CGPoint(x: px + drift + 15, y: py + 1))
            ctx.stroke(wave, with: .color(Color.Compass.skyPale.opacity(0.10)),
                       style: StrokeStyle(lineWidth: 1))
        }
    }

    // MARK: - Routes

    private func routePath(_ route: PKRoute, in size: CGSize) -> Path {
        let points = voyage.polyline(for: route).map { project($0, in: size) }
        var path = Path()
        guard let first = points.first else { return path }
        path.move(to: first)
        guard points.count > 2 else {
            points.dropFirst().forEach { path.addLine(to: $0) }
            return path
        }
        // Midpoint smoothing: each waypoint becomes the control of a quad
        // curve, which is what turns a survey into a sailing line.
        for index in 1..<points.count - 1 {
            let mid = CGPoint(x: (points[index].x + points[index + 1].x) / 2,
                              y: (points[index].y + points[index + 1].y) / 2)
            path.addQuadCurve(to: index == points.count - 2 ? points[index + 1] : mid,
                              control: points[index])
        }
        return path
    }

    private func drawRoutes(_ ctx: inout GraphicsContext, size: CGSize) {
        for route in chart.routes {
            let open = route.isOpen(flags: flags)
            let active = voyage.sailing?.route.id == route.id
            let path = routePath(route, in: size)

            if active {
                ctx.stroke(path, with: .color(Color.Compass.aegeanGlow.opacity(0.35)),
                           style: StrokeStyle(lineWidth: 5, lineCap: .round))
            }
            // A line the boat has crossed is drawn with a surer hand — the
            // chart filling itself in, Fallout-fashion.
            let sailed = flags.contains("sailed_\(route.id)")
            ctx.stroke(path,
                       with: .color(Color.Compass.skyMist.opacity(
                            open ? (sailed ? 0.68 : 0.45) : 0.16)),
                       style: StrokeStyle(lineWidth: open ? (sailed ? 1.7 : 1.4) : 1.1,
                                          lineCap: .round,
                                          dash: open ? [1.5, 6] : [2, 8]))

            // A locked line wears its lock where the eye follows it.
            if !open {
                let mid = PKVoyage.point(along: voyage.polyline(for: route), fraction: 0.5)
                let at = project(mid, in: size)
                ctx.draw(Image(systemName: "lock.fill")
                            .resolved(font: .system(size: 9),
                                      colour: Color.Compass.skyMist.opacity(0.5)),
                         at: at)
            }
        }
    }

    // MARK: - Islands

    private func drawIslands(_ ctx: inout GraphicsContext, size: CGSize) {
        for island in chart.islands {
            let centre = project(island.point, in: size)
            let known = discovered.contains(island.id)

            if known {
                drawLandmass(&ctx, island: island, at: centre)
                drawSignature(&ctx, island: island, at: centre)
                ctx.draw(Text(island.name.uppercased())
                            .font(.Compass.tag)
                            .kerning(1.6)
                            .foregroundStyle(Color.Compass.skyMist.opacity(0.9)),
                         at: CGPoint(x: centre.x, y: centre.y + 30))
            } else {
                // Uncharted: the surveyor has heard of it, not seen it.
                ctx.stroke(Path(ellipseIn: CGRect(x: centre.x - 13, y: centre.y - 13,
                                                  width: 26, height: 26)),
                           with: .color(Color.Compass.skyMist.opacity(0.35)),
                           style: StrokeStyle(lineWidth: 1, dash: [2, 4]))
                ctx.draw(Text("?")
                            .font(.Compass.tag)
                            .foregroundStyle(Color.Compass.skyMist.opacity(0.4)),
                         at: centre)
            }
        }
    }

    /// The coastline: a seeded irregular blob, so no two islands share a
    /// shape and the same island never changes its own.
    private func drawLandmass(_ ctx: inout GraphicsContext, island: PKIsland, at centre: CGPoint) {
        var seed = UInt64(bitPattern: Int64(island.id.hashValue))
        var vertices: [CGPoint] = []
        let count = 8
        for index in 0..<count {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            let angle = Double(index) / Double(count) * 2 * .pi
            let radius = 13.0 + Double((seed >> 33) % 100) / 100 * 7
            vertices.append(CGPoint(x: centre.x + cos(angle) * radius,
                                    y: centre.y + sin(angle) * radius * 0.82))
        }
        var path = Path()
        path.move(to: CGPoint(x: (vertices[0].x + vertices[count - 1].x) / 2,
                              y: (vertices[0].y + vertices[count - 1].y) / 2))
        for index in 0..<count {
            let next = vertices[(index + 1) % count]
            let mid = CGPoint(x: (vertices[index].x + next.x) / 2,
                              y: (vertices[index].y + next.y) / 2)
            path.addQuadCurve(to: mid, control: vertices[index])
        }
        path.closeSubpath()

        ctx.fill(path, with: .color(Color.Compass.skyMist))
        ctx.stroke(path, with: .color(Color.Compass.textOnAccent.opacity(0.9)),
                   style: StrokeStyle(lineWidth: 1.2))
    }

    /// What the chart-maker drew on each island: its trade, in three strokes.
    private func drawSignature(_ ctx: inout GraphicsContext, island: PKIsland, at c: CGPoint) {
        switch island.id {
        case "harbour":
            // Roofs by a quay.
            var quay = Path()
            quay.move(to: CGPoint(x: c.x - 8, y: c.y + 6))
            quay.addLine(to: CGPoint(x: c.x + 8, y: c.y + 6))
            ctx.stroke(quay, with: .color(Color.Compass.navy), style: StrokeStyle(lineWidth: 1.4))
            for dx in [-5.0, 0.5, 6.0] {
                ctx.fill(Path(CGRect(x: c.x + dx - 2, y: c.y - 3, width: 4, height: 4)),
                         with: .color(Color.Compass.terracotta))
            }
        case "terraces":
            // Contour rows: the sixty-one, seen from a boat. Arcs centred far
            // below the island render as gently bowed terrace lines, not a
            // signal glyph.
            for (index, radius) in [16.0, 20.0, 24.0].enumerated() {
                var arc = Path()
                arc.addArc(center: CGPoint(x: c.x, y: c.y + 22 - Double(index) * 5),
                           radius: radius,
                           startAngle: .degrees(247), endAngle: .degrees(293), clockwise: false)
                ctx.stroke(arc, with: .color(Color.Compass.olive.opacity(index == 2 ? 0.6 : 0.9)),
                           style: StrokeStyle(lineWidth: 1.3))
            }
        case "pans":
            // Salt squares.
            for (dx, dy) in [(-6.0, -4.0), (0.5, -4.0), (-6.0, 2.5), (0.5, 2.5)] {
                ctx.stroke(Path(CGRect(x: c.x + dx, y: c.y + dy, width: 5.5, height: 5.5)),
                           with: .color(Color.Compass.navyMid.opacity(0.85)),
                           style: StrokeStyle(lineWidth: 1))
            }
        case "steps":
            // The stair, in profile.
            var stair = Path()
            stair.move(to: CGPoint(x: c.x - 7, y: c.y + 6))
            for step in 0..<4 {
                let x = c.x - 7 + Double(step) * 3.5
                let y = c.y + 6 - Double(step) * 3
                stair.addLine(to: CGPoint(x: x + 3.5, y: y))
                stair.addLine(to: CGPoint(x: x + 3.5, y: y - 3))
            }
            ctx.stroke(stair, with: .color(Color.Compass.navy), style: StrokeStyle(lineWidth: 1.4))
        case "blackwater":
            // The drowned cistern: a pool that gives no light back.
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 5, y: c.y - 4, width: 10, height: 8)),
                     with: .color(Color.Compass.navyDeep))
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - 5, y: c.y - 4, width: 10, height: 8)),
                       with: .color(Color.Compass.aegeanGlow.opacity(0.7)),
                       style: StrokeStyle(lineWidth: 0.9))
        case "lamp":
            // The tower, and its light. The light has burned for forty years
            // and the chart never shows it out — that is the story's canon,
            // not a reward state.
            var tower = Path()
            tower.move(to: CGPoint(x: c.x - 3, y: c.y + 6))
            tower.addLine(to: CGPoint(x: c.x - 1.5, y: c.y - 5))
            tower.addLine(to: CGPoint(x: c.x + 1.5, y: c.y - 5))
            tower.addLine(to: CGPoint(x: c.x + 3, y: c.y + 6))
            tower.closeSubpath()
            ctx.fill(tower, with: .color(Color.Compass.skyMist))
            ctx.stroke(tower, with: .color(Color.Compass.navy), style: StrokeStyle(lineWidth: 1))
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 2.5, y: c.y - 9, width: 5, height: 5)),
                     with: .color(Color.Compass.gold))
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 6, y: c.y - 12.5, width: 12, height: 12)),
                     with: .radialGradient(Gradient(colors: [Color.Compass.goldLight.opacity(0.5), .clear]),
                                           center: CGPoint(x: c.x, y: c.y - 6.5),
                                           startRadius: 1, endRadius: 7))
        default:
            break
        }
    }

    // MARK: - The boat

    private func drawBoat(_ ctx: inout GraphicsContext, size: CGSize, time: Double) {
        let at = project(voyage.boatPosition, in: size)
        let heading = voyage.boatHeading
        let sailingWest = heading.dx < 0
        let bob = reduceMotion ? 0 : sin(time * 1.8) * 1.6

        // The wake: the part of the line already sailed, fading astern.
        if let sailing = voyage.sailing {
            var line = voyage.polyline(for: sailing.route)
            if !sailing.forward { line.reverse() }
            let behind = max(0, sailing.progress - 0.12)
            var wake = Path()
            let steps = 8
            for step in 0...steps {
                let f = behind + (sailing.progress - behind) * Double(step) / Double(steps)
                let p = project(PKVoyage.point(along: line, fraction: f), in: size)
                if step == 0 { wake.move(to: p) } else { wake.addLine(to: p) }
            }
            ctx.stroke(wake, with: .linearGradient(
                Gradient(colors: [.clear, Color.Compass.skyPale.opacity(0.55)]),
                startPoint: project(PKVoyage.point(along: line, fraction: behind), in: size),
                endPoint: at),
                       style: StrokeStyle(lineWidth: 2, lineCap: .round))
        }

        ctx.drawLayer { layer in
            layer.translateBy(x: at.x, y: at.y + bob)
            if sailingWest { layer.scaleBy(x: -1, y: 1) }

            // Hull.
            var hull = Path()
            hull.move(to: CGPoint(x: -9, y: 0))
            hull.addQuadCurve(to: CGPoint(x: 9, y: 0), control: CGPoint(x: 0, y: 1.5))
            hull.addQuadCurve(to: CGPoint(x: 5, y: 5), control: CGPoint(x: 8, y: 4.5))
            hull.addLine(to: CGPoint(x: -5, y: 5))
            hull.addQuadCurve(to: CGPoint(x: -9, y: 0), control: CGPoint(x: -8, y: 4.5))
            hull.closeSubpath()
            layer.fill(hull, with: .color(Color.Compass.terracottaDeep))
            layer.stroke(hull, with: .color(Color.Compass.skyMist.opacity(0.7)),
                         style: StrokeStyle(lineWidth: 0.8))

            // Mast and sail.
            var mast = Path()
            mast.move(to: CGPoint(x: 0, y: 0))
            mast.addLine(to: CGPoint(x: 0, y: -14))
            layer.stroke(mast, with: .color(Color.Compass.navyDeep), style: StrokeStyle(lineWidth: 1.2))

            var sail = Path()
            sail.move(to: CGPoint(x: 1, y: -13))
            sail.addQuadCurve(to: CGPoint(x: 1, y: -1.5), control: CGPoint(x: 9, y: -7))
            sail.addLine(to: CGPoint(x: 1, y: -13))
            sail.closeSubpath()
            layer.fill(sail, with: .color(Color.Compass.skyMist))

            // The pennant: the one warm point on the whole sea.
            var pennant = Path()
            pennant.move(to: CGPoint(x: 0, y: -14))
            pennant.addLine(to: CGPoint(x: -4.5, y: -12.8))
            pennant.addLine(to: CGPoint(x: 0, y: -11.8))
            pennant.closeSubpath()
            layer.fill(pennant, with: .color(Color.Compass.gold))
        }
    }

    // MARK: - Compass rose

    private func drawCompassRose(_ ctx: inout GraphicsContext, size: CGSize) {
        let centre = CGPoint(x: size.width - 44, y: size.height - 48)
        let ink = Color.Compass.skyMist.opacity(0.28)

        for radius in [16.0, 11.0] {
            ctx.stroke(Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius,
                                              width: radius * 2, height: radius * 2)),
                       with: .color(ink), style: StrokeStyle(lineWidth: 0.8))
        }
        var star = Path()
        for index in 0..<8 {
            let angle = Double(index) * .pi / 4 - .pi / 2
            let long = index % 2 == 0
            let tip = CGPoint(x: centre.x + cos(angle) * (long ? 15 : 8),
                              y: centre.y + sin(angle) * (long ? 15 : 8))
            star.move(to: centre)
            star.addLine(to: tip)
        }
        ctx.stroke(star, with: .color(ink), style: StrokeStyle(lineWidth: 0.8))
        ctx.draw(Text("N").font(.Compass.tag).foregroundStyle(ink),
                 at: CGPoint(x: centre.x, y: centre.y - 23))
    }

    // MARK: - Tap targets

    /// Real buttons over the drawn islands: the chart VoiceOver sails.
    private func islandTargets(in size: CGSize) -> some View {
        ForEach(chart.islands) { island in
            let centre = project(island.point, in: size)
            let known = discovered.contains(island.id)

            Button {
                tap(island)
            } label: {
                Color.clear.frame(width: 52, height: 52).contentShape(Circle())
            }
            .buttonStyle(.plain)
            .position(centre)
            .accessibilityLabel(accessibilityLabel(for: island, known: known))
        }
    }

    private func tap(_ island: PKIsland) {
        guard voyage.sailing == nil else { return }
        if island.id == voyage.islandID {
            game.dock()
            return
        }
        guard let route = chart.route(between: voyage.islandID, and: island.id) else {
            game.append(toLog: "No line on your chart runs there.")
            return
        }
        game.sail(route)
    }

    private func accessibilityLabel(for island: PKIsland, known: Bool) -> String {
        if island.id == voyage.islandID { return "\(island.name), your position. Opens the island." }
        guard let route = chart.route(between: voyage.islandID, and: island.id) else {
            return known ? "\(island.name), no direct crossing" : "Uncharted island, no direct crossing"
        }
        let name = known ? island.name : "an uncharted island"
        return route.isOpen(flags: flags)
            ? "Sail \(route.name) to \(name)"
            : "\(route.name), locked. \(route.hint ?? "")"
    }
}

// MARK: - Symbol resolving

private extension Image {
    /// A styled SF Symbol ready for Canvas drawing.
    func resolved(font: Font, colour: Color) -> Text {
        Text("\(self)").font(font).foregroundStyle(colour)
    }
}
