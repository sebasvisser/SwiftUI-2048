//
//  ISOWorldView.swift
//  SwiftUI2048
//
//  The isometric world, drawn rather than generated.
//
//  Every value here — the face order, the rim light, the shadow ellipse, the
//  figure's bell curve, the cloud drift — comes from the Vesper and Nocturne
//  prototypes, so this is a port rather than an interpretation. The spec lives
//  in docs/art-bible.md §1 and the prototype source in docs/reference/.
//
//  Nothing is an image. That is why it stays sharp at any size, weighs nothing
//  in the bundle, and cannot drift between two pieces made an hour apart.
//

import SwiftUI

struct ISOWorldView: View {

    let scene: ISOScene
    let world: TMWorld
    /// Grid positions to mark with the scene accent — a goal, a lit door.
    var accents: [TMPoint] = []

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Always animating: the scene's slow breath is the only thing moving
        // when the player stands still, and it is most of why this style feels
        // calm rather than frozen. Under reduced motion there is nothing to
        // drive, so the timeline stops entirely.
        TimelineView(.animation(paused: reduceMotion && !world.isStepping)) { timeline in
            Canvas { context, size in
                let clock = timeline.date.timeIntervalSinceReferenceDate
                draw(in: &context, size: size, clock: reduceMotion ? 0 : clock)
            }
            .onChange(of: timeline.date) { previous, current in
                world.advance(by: current.timeIntervalSince(previous))
            }
        }
        .accessibilityRepresentation { Text(spokenDescription) }
    }

    // MARK: - Frame

    private func draw(in context: inout GraphicsContext, size: CGSize, clock: Double) {
        let palette = scene.palette

        drawSky(in: &context, size: size, palette: palette, clock: clock)

        var projection = ISOProjection.fitting(width: scene.width, height: scene.height,
                                               plinth: scene.plinthDepth, in: size)
        // The whole scene breathes. It is the only thing that moves when the
        // player is standing still, and it is most of why the style feels calm
        // rather than static.
        projection.bob = reduceMotion ? 0 : sin(clock * 0.8) * 3.2

        for solid in scene.solids {
            draw(solid, in: &context, projection: projection, palette: palette)
        }

        drawAccentGlow(in: &context, projection: projection, palette: palette, clock: clock)
        drawFigure(in: &context, projection: projection, palette: palette, clock: clock)
    }

    // MARK: - Sky

    private func drawSky(in context: inout GraphicsContext, size: CGSize,
                         palette: ISOPalette, clock: Double) {
        // The only gradient in the scene. Every surface is flat; this is what
        // gives the picture its air.
        // Indoors the sky becomes a flat field of the set's darkest tone: the
        // gradient, the clouds and the stars are subtracted rather than
        // replaced, so an interior is unmistakably the same place at night.
        if scene.isInterior {
            context.fill(Path(CGRect(origin: .zero, size: size)),
                         with: .color(palette.skyBottom))
            return
        }

        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(
                Gradient(colors: [palette.skyTop, palette.skyBottom]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: size.height))
        )

        if let star = palette.starColour {
            drawStars(in: &context, size: size, colour: star, clock: clock)
        }
        drawClouds(in: &context, size: size, palette: palette, clock: clock)
    }

    /// Ninety stars in the upper seventy per cent, twinkling on their own phase.
    /// Positions are derived from a fixed seed rather than stored, so a scene
    /// looks the same every time it is drawn — which also makes a screenshot
    /// test possible.
    private func drawStars(in context: inout GraphicsContext, size: CGSize,
                           colour: Color, clock: Double) {
        var generator = TMSeededRandom(seed: 20_482_048)
        for _ in 0..<90 {
            let x = Double(generator.int(in: 0...10_000)) / 10_000
            let y = Double(generator.int(in: 0...10_000)) / 10_000 * 0.7
            let r = Double(generator.int(in: 0...10_000)) / 10_000 * 1.3 + 0.4
            let phase = Double(generator.int(in: 0...10_000)) / 10_000 * 2 * .pi

            let twinkle = reduceMotion ? 0.7 : sin(clock * 1.5 + phase) * 0.35 + 0.65
            let rect = CGRect(x: x * size.width - r, y: y * size.height - r,
                              width: r * 2, height: r * 2)
            context.fill(Path(ellipseIn: rect), with: .color(colour.opacity(twinkle)))
        }
    }

    /// Three soft blobs: a radial fade clipped to a wide flat ellipse, drifting
    /// slowly across. The clipping is what gives them their flat-bottomed,
    /// deliberately artificial look.
    private func drawClouds(in context: inout GraphicsContext, size: CGSize,
                            palette: ISOPalette, clock: Double) {
        let tint = palette.skyTop.opacity(0.45)
        for i in 0..<3 {
            let drift = clock * 6 + Double(i) * 420
            let cx = drift.truncatingRemainder(dividingBy: size.width + 360) - 180
            let cy = size.height * (0.14 + Double(i) * 0.10)

            let shape = Path(ellipseIn: CGRect(x: cx - 130, y: cy - 34, width: 260, height: 68))
            var layer = context
            layer.clip(to: shape)
            layer.fill(
                Path(CGRect(x: cx - 130, y: cy - 130, width: 260, height: 260)),
                with: .radialGradient(
                    Gradient(colors: [tint, tint.opacity(0)]),
                    center: CGPoint(x: cx, y: cy), startRadius: 0, endRadius: 120)
            )
        }
    }

    // MARK: - Solids

    private func draw(_ solid: ISOSolid, in context: inout GraphicsContext,
                      projection: ISOProjection, palette: ISOPalette) {

        // A cypress is a silhouette, not a box: a symmetric almond in the
        // scene's deep tone, standing on the floor beneath it. It is the one
        // shape in the whole language that is not a solid, and a grove of them
        // is what tells you at a glance which parts of a map are planted.
        if solid.kind == .spire {
            let floor = projection.corners(solid.x, solid.y, 0)
            context.fill(quad(floor.n, floor.e, floor.s, floor.w),
                         with: .color(ISOScene.usesAltTone(x: solid.x, y: solid.y)
                                      ? palette.surfaceAlt : palette.surfaceTop))

            let centre = projection.point(Double(solid.x) + 0.5, Double(solid.y) + 0.5, 0)
            let tall = solid.height * ISOProjection.zH * projection.scale
            let wide = ISOProjection.tileW * 0.34 * projection.scale

            var almond = Path()
            almond.move(to: CGPoint(x: centre.x, y: centre.y - tall))
            almond.addQuadCurve(to: centre,
                                control: CGPoint(x: centre.x + wide, y: centre.y - tall * 0.45))
            almond.addQuadCurve(to: CGPoint(x: centre.x, y: centre.y - tall),
                                control: CGPoint(x: centre.x - wide, y: centre.y - tall * 0.45))
            context.fill(almond, with: .color(palette.deep))
            return
        }

        // Every column runs down to one shared floor, so the map reads as a
        // single slab with things standing on it rather than as loose blocks.
        // Interior sides are covered by their neighbours; only the rim shows.
        let top = projection.corners(solid.x, solid.y, solid.base + solid.height)
        let base = projection.corners(solid.x, solid.y, -scene.plinthDepth)

        // Left face, then right, then top — top last so its fill covers the seams.
        context.fill(quad(top.w, top.s, base.s, base.w), with: .color(palette.leftFace))
        context.fill(quad(top.s, top.e, base.e, base.s), with: .color(palette.rightFace))

        let topColour: Color
        switch solid.kind {
        case .water:
            topColour = palette.waterNear ?? palette.leftFace
        case .block:
            topColour = palette.surfaceTop
        case .accentFloor:
            topColour = palette.accent
        case .floor, .spire:
            topColour = ISOScene.usesAltTone(x: solid.x, y: solid.y)
                ? palette.surfaceAlt : palette.surfaceTop
        }
        context.fill(quad(top.n, top.e, top.s, top.w), with: .color(topColour))

        // A hairline of sun along the two far edges only. One pixel, never
        // scaled — it reads as light rather than as an outline.
        var rim = Path()
        rim.move(to: top.w)
        rim.addLine(to: top.n)
        rim.addLine(to: top.e)
        context.stroke(rim, with: .color(.white.opacity(0.22)), lineWidth: 1)
    }

    private func quad(_ a: CGPoint, _ b: CGPoint, _ c: CGPoint, _ d: CGPoint) -> Path {
        var path = Path()
        path.move(to: a)
        path.addLine(to: b)
        path.addLine(to: c)
        path.addLine(to: d)
        path.closeSubpath()
        return path
    }

    // MARK: - Accent

    /// A soft pool of the scene's accent on the one thing worth walking to.
    ///
    /// This is the lit-gateway treatment from the Nocturne prototype: the tile
    /// itself already carries the accent colour, and this puts light on the
    /// floor around it so the eye finds it from across the map. It pulses
    /// slowly, which is the only reason a still scene ever draws attention
    /// anywhere.
    private func drawAccentGlow(in context: inout GraphicsContext, projection: ISOProjection,
                                palette: ISOPalette, clock: Double) {
        guard !scene.accents.isEmpty else { return }
        let pulse = reduceMotion ? 0.5 : sin(clock * 1.8) * 0.5 + 0.5
        let radius = (34 + pulse * 10) * projection.scale

        for point in scene.accents {
            let centre = projection.point(Double(point.x) + 0.5, Double(point.y) + 0.5, 0)
            context.fill(
                Path(ellipseIn: CGRect(x: centre.x - radius, y: centre.y - radius * 0.5,
                                       width: radius * 2, height: radius)),
                with: .radialGradient(
                    Gradient(colors: [palette.accent.opacity(0.45 + pulse * 0.2),
                                      palette.accent.opacity(0)]),
                    center: centre, startRadius: 0, endRadius: radius)
            )
        }
    }

    // MARK: - The figure

    /// A bell, a head and a cap. The protagonist is ivory in every palette and
    /// only the cap takes the scene accent — that is what keeps them findable
    /// against six different grounds.
    private func drawFigure(in context: inout GraphicsContext, projection: ISOProjection,
                            palette: ISOPalette, clock: Double) {
        let position = world.renderPosition
        let foot = projection.point(position.x + 0.5, position.y + 0.5, 0)
        let s = projection.scale

        // Shadow sits on the floor and does not bob — it is the one thing that
        // tells you the figure is hovering rather than the world tilting.
        context.fill(
            Path(ellipseIn: CGRect(x: foot.x - 7.5 * s, y: foot.y - 3.4 * s,
                                   width: 15 * s, height: 6.8 * s)),
            with: .color(Color(red: 30/255, green: 20/255, blue: 50/255).opacity(0.22))
        )

        let hop = (world.isStepping && !reduceMotion)
            ? abs(sin(world.stepProgress * 2 * .pi)) * 2.2 * s : 0
        let by = foot.y - hop

        var robe = Path()
        robe.move(to: CGPoint(x: foot.x, y: by - 21 * s))
        robe.addQuadCurve(to: CGPoint(x: foot.x + 5.5 * s, y: by),
                          control: CGPoint(x: foot.x + 7.5 * s, y: by - 9 * s))
        robe.addLine(to: CGPoint(x: foot.x - 5.5 * s, y: by))
        robe.addQuadCurve(to: CGPoint(x: foot.x, y: by - 21 * s),
                          control: CGPoint(x: foot.x - 7.5 * s, y: by - 9 * s))
        context.fill(robe, with: .color(ISOPalette.figure))
        context.stroke(robe, with: .color(Color(red: 60/255, green: 40/255, blue: 70/255).opacity(0.18)),
                       lineWidth: 1)

        context.fill(
            Path(ellipseIn: CGRect(x: foot.x - 3.6 * s, y: by - 23.5 * s - 3.6 * s,
                                   width: 7.2 * s, height: 7.2 * s)),
            with: .color(ISOPalette.figure)
        )

        var cap = Path()
        cap.move(to: CGPoint(x: foot.x - 3.4 * s, y: by - 24.6 * s))
        cap.addLine(to: CGPoint(x: foot.x, y: by - 31 * s))
        cap.addLine(to: CGPoint(x: foot.x + 3.4 * s, y: by - 24.6 * s))
        cap.closeSubpath()
        context.fill(cap, with: .color(palette.accent))
    }

    // MARK: - Accessibility

    private var spokenDescription: String {
        let map = world.map
        var parts = ["\(map.name). Position \(world.position.x), \(world.position.y)."]
        let open = GridDirection.allCases
            .filter { world.canEnter(world.position.stepped($0)) }
            .map { direction -> String in
                switch direction {
                case .up: return "north"
                case .down: return "south"
                case .left: return "west"
                case .right: return "east"
                }
            }
        parts.append(open.isEmpty ? "No way out." : "Open: \(open.joined(separator: ", ")).")
        return parts.joined(separator: " ")
    }
}
