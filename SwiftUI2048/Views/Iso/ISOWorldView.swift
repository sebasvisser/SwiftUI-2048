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

        // A follow camera, not a fit. Fitting the whole map on screen is what
        // made the world read as a gameboard: a board is a thing you look AT,
        // a place is a thing you look OUT FROM. About nine tiles are visible
        // across, the world runs past every edge, and the slab side only
        // appears when you actually reach the coast of the map.
        var projection = ISOProjection.following(world.renderPosition, in: size)
        projection.bob = reduceMotion ? 0 : sin(clock * 0.8) * 3.2

        // One painter's list for everything, exactly as the prototypes do it:
        // tiles keyed x + y, actors keyed x + y + 0.6 so they stand in front of
        // their own tile and behind anything a full tile nearer. Drawing the
        // player after all solids — the old way — put him in front of walls he
        // was standing behind.
        enum Item {
            case solid(ISOSolid)
            case object(TMObject)
            case player
        }
        var items: [(key: Double, item: Item)] = []

        // Cull to the visible window plus a margin, or a 50x40 map redraws
        // two thousand invisible tiles every frame.
        let visible = projection.visibleTileBounds(in: size)
        for solid in scene.solids
        where visible.contains(x: solid.x, y: solid.y) {
            items.append((Double(solid.x + solid.y), .solid(solid)))
        }
        for object in world.visibleObjects {
            let at = world.currentPosition(of: object)
            guard visible.contains(x: at.x, y: at.y) else { continue }
            items.append((Double(at.x + at.y) + 0.6, .object(object)))
        }
        let actor = world.renderPosition
        items.append((actor.x + actor.y + 0.6, .player))

        items.sort { $0.key < $1.key }

        for entry in items {
            switch entry.item {
            case .solid(let solid):
                draw(solid, in: &context, projection: projection, palette: palette)
            case .object(let object):
                draw(object, in: &context, projection: projection, palette: palette, clock: clock)
            case .player:
                drawFigure(in: &context, projection: projection, palette: palette, clock: clock)
            }
        }

        drawAccentGlow(in: &context, projection: projection, palette: palette, clock: clock)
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

        if solid.decor != 0 {
            let centre = projection.point(Double(solid.x) + 0.5, Double(solid.y) + 0.5,
                                          solid.base + solid.height)
            drawProp(solid.decor, at: centre, scale: projection.scale,
                     in: &context, palette: palette)
        }
    }

    /// The furniture. Klamath is a cattle pen because of its fence posts; a
    /// place is its props. Each one is a handful of flat-tone shapes in the
    /// scene's own palette — nothing is an image, so every palette gets its
    /// furniture recoloured for free.
    private func drawProp(_ index: Int, at c: CGPoint, scale s: Double,
                          in context: inout GraphicsContext, palette: ISOPalette) {
        switch index {
        case 21:    // bush — a low double blob
            context.fill(Path(ellipseIn: CGRect(x: c.x - 6 * s, y: c.y - 7 * s,
                                                width: 9 * s, height: 6.5 * s)),
                         with: .color(palette.deep))
            context.fill(Path(ellipseIn: CGRect(x: c.x - 1 * s, y: c.y - 6 * s,
                                                width: 7 * s, height: 5.5 * s)),
                         with: .color(palette.deep.opacity(0.85)))

        case 22:    // flowers — three ivory dots on stems
            for (dx, dy) in [(-3.5, -4.0), (0.5, -5.5), (3.5, -3.5)] {
                context.fill(Path(ellipseIn: CGRect(x: c.x + dx * s - 1.1 * s,
                                                    y: c.y + dy * s - 1.1 * s,
                                                    width: 2.2 * s, height: 2.2 * s)),
                             with: .color(ISOPalette.figure))
            }

        case 23:    // doorway — the sheared arch, on the wall behind
            var layer = context
            layer.translateBy(x: c.x, y: c.y)
            layer.concatenate(CGAffineTransform(a: 1, b: 0.5, c: 0, d: 1, tx: 0, ty: 0))
            let w = 11.0 * s, h = 19.0 * s
            var arch = Path()
            arch.move(to: CGPoint(x: -w / 2, y: 0))
            arch.addLine(to: CGPoint(x: -w / 2, y: -h * 0.62))
            arch.addArc(center: CGPoint(x: 0, y: -h * 0.62), radius: w / 2,
                        startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            arch.addLine(to: CGPoint(x: w / 2, y: 0))
            arch.closeSubpath()
            layer.fill(arch, with: .color(palette.deep))

        case 24:    // fence — two posts and a rail, following the tile diagonal
            let a = CGPoint(x: c.x - 9 * s, y: c.y - 4.5 * s)
            let b = CGPoint(x: c.x + 9 * s, y: c.y + 4.5 * s)
            for post in [a, b] {
                context.fill(Path(CGRect(x: post.x - 1 * s, y: post.y - 11 * s,
                                         width: 2 * s, height: 11 * s)),
                             with: .color(palette.deep))
            }
            var rail = Path()
            rail.move(to: CGPoint(x: a.x, y: a.y - 8 * s))
            rail.addLine(to: CGPoint(x: b.x, y: b.y - 8 * s))
            context.stroke(rail, with: .color(palette.deep), lineWidth: 2 * s)

        case 25:    // amphora
            drawAmphora(at: c, scale: s, in: &context, palette: palette)

        case 26:    // barrel — squat cylinder with two hoops
            context.fill(Path(roundedRect: CGRect(x: c.x - 5 * s, y: c.y - 12 * s,
                                                  width: 10 * s, height: 12 * s),
                              cornerRadius: 3 * s),
                         with: .color(palette.leftFace))
            context.fill(Path(ellipseIn: CGRect(x: c.x - 5 * s, y: c.y - 14 * s,
                                                width: 10 * s, height: 4 * s)),
                         with: .color(palette.surfaceAlt))
            for dy in [4.0, 8.0] {
                context.stroke(Path(ellipseIn: CGRect(x: c.x - 5 * s, y: c.y - (14 - dy) * s,
                                                      width: 10 * s, height: 4 * s)),
                               with: .color(palette.deep.opacity(0.5)), lineWidth: 1)
            }

        case 27:    // cart — a tilted bed on one visible wheel
            var bed = Path()
            bed.move(to: CGPoint(x: c.x - 11 * s, y: c.y - 7 * s))
            bed.addLine(to: CGPoint(x: c.x + 9 * s, y: c.y - 11 * s))
            bed.addLine(to: CGPoint(x: c.x + 11 * s, y: c.y - 5 * s))
            bed.addLine(to: CGPoint(x: c.x - 9 * s, y: c.y - 1 * s))
            bed.closeSubpath()
            context.fill(bed, with: .color(palette.rightFace))
            context.stroke(Path(ellipseIn: CGRect(x: c.x - 4 * s, y: c.y - 7 * s,
                                                  width: 8 * s, height: 8 * s)),
                           with: .color(palette.deep), lineWidth: 1.8 * s)

        case 28:    // well — a stone ring, two uprights, a windlass bar
            // Ring wall: outer ellipse over a short cylinder side.
            context.fill(Path(ellipseIn: CGRect(x: c.x - 10 * s, y: c.y - 6 * s,
                                                width: 20 * s, height: 10 * s)),
                         with: .color(palette.rightFace))
            context.fill(Path(ellipseIn: CGRect(x: c.x - 10 * s, y: c.y - 10 * s,
                                                width: 20 * s, height: 10 * s)),
                         with: .color(palette.leftFace))
            context.fill(Path(ellipseIn: CGRect(x: c.x - 7 * s, y: c.y - 8.6 * s,
                                                width: 14 * s, height: 7 * s)),
                         with: .color(palette.deep))
            for dx in [-8.0, 8.0] {
                context.fill(Path(CGRect(x: c.x + dx * s - 1 * s, y: c.y - 24 * s,
                                         width: 2 * s, height: 17 * s)),
                             with: .color(palette.deep))
            }
            context.fill(Path(CGRect(x: c.x - 9 * s, y: c.y - 25 * s,
                                     width: 18 * s, height: 2 * s)),
                         with: .color(palette.deep))

        case 29:    // rubble — three lumps of what used to be something
            for (dx, dy, r) in [(-4.5, -3.0, 4.5), (2.5, -4.0, 3.6), (0.0, -1.0, 2.8)] {
                context.fill(Path(ellipseIn: CGRect(x: c.x + dx * s - r * s,
                                                    y: c.y + dy * s - r * 0.7 * s,
                                                    width: r * 2 * s, height: r * 1.4 * s)),
                             with: .color(palette.rightFace))
            }

        case 30:    // campfire — a stone ring, cold
            for angle in stride(from: 0.0, to: 2 * .pi, by: .pi / 3) {
                let x = c.x + cos(angle) * 6 * s
                let y = c.y - 3 * s + sin(angle) * 3 * s
                context.fill(Path(ellipseIn: CGRect(x: x - 1.8 * s, y: y - 1.4 * s,
                                                    width: 3.6 * s, height: 2.8 * s)),
                             with: .color(palette.rightFace))
            }
            context.fill(Path(ellipseIn: CGRect(x: c.x - 3 * s, y: c.y - 4.5 * s,
                                                width: 6 * s, height: 3 * s)),
                         with: .color(palette.deep))

        case 31:    // scrub tuft — three dry blades
            for (dx, lean) in [(-2.0, -1.5), (0.0, 0.3), (2.0, 1.8)] {
                var blade = Path()
                blade.move(to: CGPoint(x: c.x + dx * s, y: c.y - 1 * s))
                blade.addQuadCurve(to: CGPoint(x: c.x + (dx + lean) * s, y: c.y - 7 * s),
                                   control: CGPoint(x: c.x + dx * s, y: c.y - 4.5 * s))
                context.stroke(blade, with: .color(palette.deep.opacity(0.8)),
                               lineWidth: 1.2 * s)
            }

        case 32:    // debris — flat shards, walked over and around
            for (dx, dy, w, h) in [(-4.0, -1.5, 5.0, 2.2), (1.5, -3.0, 3.6, 1.8), (3.0, 0.0, 2.8, 1.6)] {
                context.fill(Path(roundedRect: CGRect(x: c.x + dx * s, y: c.y + dy * s,
                                                      width: w * s, height: h * s),
                                  cornerRadius: 0.8 * s),
                             with: .color(palette.rightFace.opacity(0.7)))
            }

        default:
            break
        }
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

    // MARK: - Objects

    /// Everything standing on the map, drawn as flat-tone shapes in the scene's
    /// own palette. The isometric renderer originally drew none of this — nine
    /// NPCs, the braziers, the summit door, every sign, all placed and all
    /// invisible — which is a large part of why the world read as an empty
    /// board. Nothing here is an image.
    private func draw(_ object: TMObject, in context: inout GraphicsContext,
                      projection: ISOProjection, palette: ISOPalette, clock: Double) {
        let at = world.currentPosition(of: object)
        let centre = projection.point(Double(at.x) + 0.5, Double(at.y) + 0.5, 0)
        let s = projection.scale
        let state = world.state(of: object)

        switch object.kind {
        case "npc", "trainer":
            drawPerson(at: centre, scale: s, in: &context, palette: palette)

        case "sign":
            // A post with a board on it. The first version rotated the board
            // "for character" and the transform maths sent it floating a tile
            // away from its own pole. Straight is fine; straight is honest.
            context.fill(
                Path(CGRect(x: centre.x - 0.9 * s, y: centre.y - 15 * s,
                            width: 1.8 * s, height: 15 * s)),
                with: .color(palette.deep))
            context.fill(
                Path(roundedRect: CGRect(x: centre.x - 7 * s, y: centre.y - 22 * s,
                                         width: 14 * s, height: 8 * s),
                     cornerRadius: 1.5 * s),
                with: .color(palette.rightFace))
            context.fill(
                Path(roundedRect: CGRect(x: centre.x - 5.5 * s, y: centre.y - 20.5 * s,
                                         width: 11 * s, height: 5 * s),
                     cornerRadius: 1 * s),
                with: .color(palette.surfaceAlt))

        case "fight":
            // A low altar: slab, then bowl.
            drawSlab(at: centre, w: 16, h: 7, rise: 6, scale: s, in: &context, palette: palette)
            context.fill(
                Path(ellipseIn: CGRect(x: centre.x - 4.5 * s, y: centre.y - 9.5 * s,
                                       width: 9 * s, height: 4 * s)),
                with: .color(palette.deep))

        case "rest", "heal":
            drawSlab(at: centre, w: 15, h: 8, rise: 4, scale: s, in: &context, palette: palette)
            context.fill(
                Path(roundedRect: CGRect(x: centre.x - 6 * s, y: centre.y - 9 * s,
                                         width: 7 * s, height: 4 * s),
                     cornerRadius: 2 * s),
                with: .color(ISOPalette.figure.opacity(0.9)))

        case "boulder":
            guard state != "cleared" else { break }
            var lump = Path()
            lump.addArc(center: CGPoint(x: centre.x, y: centre.y - 5 * s), radius: 7.5 * s,
                        startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            lump.closeSubpath()
            context.fill(lump, with: .color(palette.rightFace))
            context.fill(
                Path(ellipseIn: CGRect(x: centre.x - 7.5 * s, y: centre.y - 6.5 * s,
                                       width: 9 * s, height: 3.5 * s)),
                with: .color(palette.surfaceTop.opacity(0.35)))

        case "barrier":
            if state == "cleared" {
                context.fill(
                    Path(ellipseIn: CGRect(x: centre.x - 8 * s, y: centre.y - 3 * s,
                                           width: 16 * s, height: 6 * s)),
                    with: .color(palette.deep.opacity(0.5)))
            } else {
                // Dead thorn: a row of crossing spikes.
                for i in -2...2 {
                    let x = centre.x + Double(i) * 3.6 * s
                    var spike = Path()
                    spike.move(to: CGPoint(x: x - 2 * s, y: centre.y))
                    spike.addLine(to: CGPoint(x: x + Double(i % 2 == 0 ? 2 : -1) * s,
                                              y: centre.y - 13 * s))
                    spike.addLine(to: CGPoint(x: x + 2 * s, y: centre.y))
                    spike.closeSubpath()
                    context.fill(spike, with: .color(palette.deep))
                }
            }

        case "gap":
            if state == "bridged" {
                context.fill(
                    Path(roundedRect: CGRect(x: centre.x - 12 * s, y: centre.y - 4 * s,
                                             width: 24 * s, height: 8 * s),
                         cornerRadius: 2 * s),
                    with: .color(palette.leftFace))
            } else {
                // A dark trench, cut into the ground.
                var trench = Path()
                trench.move(to: CGPoint(x: centre.x - 13 * s, y: centre.y - 1 * s))
                trench.addLine(to: CGPoint(x: centre.x, y: centre.y - 7 * s))
                trench.addLine(to: CGPoint(x: centre.x + 13 * s, y: centre.y - 1 * s))
                trench.addLine(to: CGPoint(x: centre.x, y: centre.y + 5 * s))
                trench.closeSubpath()
                context.fill(trench, with: .color(palette.deep))
            }

        case "platform":
            drawSlab(at: centre, w: 18, h: 9, rise: 3, scale: s, in: &context, palette: palette)

        case let kind where kind.hasPrefix("brazier"):
            // Pillar, bowl, and — once lit — the scene's one warm note.
            context.fill(
                Path(CGRect(x: centre.x - 2 * s, y: centre.y - 12 * s,
                            width: 4 * s, height: 12 * s)),
                with: .color(palette.rightFace))
            context.fill(
                Path(ellipseIn: CGRect(x: centre.x - 6 * s, y: centre.y - 15 * s,
                                       width: 12 * s, height: 5 * s)),
                with: .color(palette.leftFace))
            if state == "lit" {
                let flicker = reduceMotion ? 0.0 : sin(clock * 6 + Double(object.x)) * 1.2
                var flame = Path()
                flame.move(to: CGPoint(x: centre.x - 3 * s, y: centre.y - 15 * s))
                flame.addQuadCurve(to: CGPoint(x: centre.x, y: centre.y - (24 + flicker) * s),
                                   control: CGPoint(x: centre.x - 3.5 * s, y: centre.y - 20 * s))
                flame.addQuadCurve(to: CGPoint(x: centre.x + 3 * s, y: centre.y - 15 * s),
                                   control: CGPoint(x: centre.x + 3.5 * s, y: centre.y - 20 * s))
                flame.closeSubpath()
                context.fill(flame, with: .color(palette.accent))
            }

        case "summit_door":
            // The Vesper arch, sheared onto the face plane.
            var layer = context
            layer.translateBy(x: centre.x, y: centre.y)
            layer.concatenate(CGAffineTransform(a: 1, b: 0.5, c: 0, d: 1, tx: 0, ty: 0))
            let w = 15.0 * s, h = 26.0 * s
            var arch = Path()
            arch.move(to: CGPoint(x: -w / 2, y: 0))
            arch.addLine(to: CGPoint(x: -w / 2, y: -h * 0.62))
            arch.addArc(center: CGPoint(x: 0, y: -h * 0.62), radius: w / 2,
                        startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            arch.addLine(to: CGPoint(x: w / 2, y: 0))
            arch.closeSubpath()
            layer.fill(arch, with: .color(state == "open" ? palette.accent
                                                          : palette.deep))

        case "item":
            drawAmphora(at: centre, scale: s * 0.8, in: &context, palette: palette)

        default:
            // Unknown kinds still show — a placeholder beats an invisible thing
            // the player can bump into but never see.
            context.fill(
                Path(ellipseIn: CGRect(x: centre.x - 4 * s, y: centre.y - 8 * s,
                                       width: 8 * s, height: 8 * s)),
                with: .color(palette.deep))
        }
    }

    /// A person who is not the player: the same bell, in the scene's own tones
    /// rather than ivory — the protagonist stays the only ivory thing alive.
    private func drawPerson(at foot: CGPoint, scale s: Double,
                            in context: inout GraphicsContext, palette: ISOPalette) {
        context.fill(
            Path(ellipseIn: CGRect(x: foot.x - 6.5 * s, y: foot.y - 3 * s,
                                   width: 13 * s, height: 6 * s)),
            with: .color(Color(red: 20/255, green: 12/255, blue: 40/255).opacity(0.22)))

        var robe = Path()
        robe.move(to: CGPoint(x: foot.x, y: foot.y - 19 * s))
        robe.addQuadCurve(to: CGPoint(x: foot.x + 5 * s, y: foot.y),
                          control: CGPoint(x: foot.x + 6.8 * s, y: foot.y - 8 * s))
        robe.addLine(to: CGPoint(x: foot.x - 5 * s, y: foot.y))
        robe.addQuadCurve(to: CGPoint(x: foot.x, y: foot.y - 19 * s),
                          control: CGPoint(x: foot.x - 6.8 * s, y: foot.y - 8 * s))
        context.fill(robe, with: .color(palette.rightFace))

        context.fill(
            Path(ellipseIn: CGRect(x: foot.x - 3.2 * s, y: foot.y - 24.5 * s,
                                   width: 6.4 * s, height: 6.4 * s)),
            with: .color(palette.surfaceTop))
    }

    /// A small raised slab — altar bases, beds, floating platforms.
    private func drawSlab(at centre: CGPoint, w: Double, h: Double, rise: Double,
                          scale s: Double, in context: inout GraphicsContext,
                          palette: ISOPalette) {
        let top = CGRect(x: centre.x - w / 2 * s, y: centre.y - (rise + h) * s,
                         width: w * s, height: h * s)
        context.fill(
            Path(CGRect(x: top.minX, y: top.midY, width: top.width, height: rise * s + h / 2 * s)),
            with: .color(palette.rightFace))
        context.fill(Path(ellipseIn: top), with: .color(palette.surfaceAlt))
    }

    private func drawAmphora(at centre: CGPoint, scale s: Double,
                             in context: inout GraphicsContext, palette: ISOPalette) {
        var body = Path()
        body.move(to: CGPoint(x: centre.x - 2.5 * s, y: centre.y - 13 * s))
        body.addQuadCurve(to: CGPoint(x: centre.x, y: centre.y),
                          control: CGPoint(x: centre.x - 6.5 * s, y: centre.y - 5 * s))
        body.addQuadCurve(to: CGPoint(x: centre.x + 2.5 * s, y: centre.y - 13 * s),
                          control: CGPoint(x: centre.x + 6.5 * s, y: centre.y - 5 * s))
        body.closeSubpath()
        context.fill(body, with: .color(palette.rightFace))
        context.fill(
            Path(ellipseIn: CGRect(x: centre.x - 3.2 * s, y: centre.y - 14.5 * s,
                                   width: 6.4 * s, height: 2.6 * s)),
            with: .color(palette.deep))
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
