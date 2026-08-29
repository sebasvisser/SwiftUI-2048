//
//  SLBoardView.swift
//  SwiftUI2048
//
//  Shoal — the water.
//
//  One Canvas for the dots and the chain, because the chain is a line through
//  the grid rather than anything a layout could express, and a grid of invisible
//  buttons over the top so every square can still be read out and taken by name.
//
//  While a ring is being drawn, every fish of that kind lights up — the whole
//  board shows what the ring would take before the finger lifts. That preview is
//  the game teaching its own best move.
//

import SwiftUI

struct SLBoardView: View {

    @Bindable var game: SLGameLogic
    let onExit: () -> Void
    var onNext: (() -> Void)?

    @ScaledMetric(relativeTo: .caption) private var minimumCell: CGFloat = 34
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var level: SLLevel { game.level }

    var body: some View {
        VStack(spacing: CGFloat.Compass.md) {
            headerBar
            goals

            GeometryReader { geometry in
                let cell = cellSide(fitting: geometry.size)
                board(cell)
                    .frame(width: cell * CGFloat(level.width),
                           height: cell * CGFloat(level.height))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            footer
        }
        .padding(CGFloat.Compass.base)
        .hidingTabBar()
        .overlay { if game.isOver { finishOverlay } }
    }

    private func cellSide(fitting size: CGSize) -> CGFloat {
        let byWidth = size.width / CGFloat(level.width)
        let byHeight = size.height / CGFloat(level.height)
        return max(min(byWidth, byHeight), minimumCell)
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack {
            Button(action: onExit) {
                Label("Levels", systemImage: "chevron.left")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textLink)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back to the level list")

            Spacer()

            Label("\(game.movesLeft)", systemImage: "arrow.triangle.2.circlepath")
                .font(.Compass.captionStrong)
                // Running low is called out with a colour *and* the count itself,
                // which is the part that actually matters.
                .foregroundStyle(game.movesLeft <= 3 ? Color.Compass.statusWarning
                                                     : Color.Compass.textSecondary)
                .accessibilityLabel("\(game.movesLeft) moves left")
                .accessibilityAddTraits(.updatesFrequently)
        }
    }

    /// What the level wants, and how far along it is.
    private var goals: some View {
        HStack(spacing: CGFloat.Compass.md) {
            ForEach(level.goalKinds, id: \.kind) { goal in
                let left = game.remaining(goal.kind)
                HStack(spacing: CGFloat.Compass.xs) {
                    SLKindMark(kind: goal.kind)
                        .frame(width: 18, height: 18)
                    Text(left == 0 ? "done" : "\(left)")
                        .font(.Compass.captionStrong)
                        .foregroundStyle(left == 0 ? Color.Compass.statusSuccess
                                                   : Color.Compass.textPrimary)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(left == 0
                    ? "\(goal.kind.spoken): done"
                    : "\(goal.kind.spoken): \(left) still to take")
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Board

    private func board(_ cell: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in draw(in: &context, cell: cell) }
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                ForEach(0..<level.height, id: \.self) { y in
                    HStack(spacing: 0) {
                        ForEach(0..<level.width, id: \.self) { x in
                            square(SLPoint(x: x, y: y), cell: cell)
                        }
                    }
                }
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let point = SLPoint(x: Int(value.location.x / cell),
                                        y: Int(value.location.y / cell))
                    guard game.board.contains(point) else { return }
                    if game.chain.isEmpty {
                        game.beginChain(at: point)
                    } else {
                        game.extendChain(to: point)
                    }
                }
                .onEnded { _ in game.endChain() }
        )
    }

    /// Invisible, but a real control — the canvas cannot be read aloud, and a
    /// drag is not something VoiceOver can perform.
    private func square(_ point: SLPoint, cell: CGFloat) -> some View {
        let kind = game.board.kind(at: point)
        return Color.clear
            .frame(width: cell, height: cell)
            .contentShape(Rectangle())
            .accessibilityElement()
            .accessibilityLabel("Row \(point.y + 1), column \(point.x + 1)")
            .accessibilityValue(kind?.spoken ?? "empty")
            .accessibilityHint("Double tap to add this to the chain")
            .accessibilityAction {
                if game.chain.isEmpty { game.beginChain(at: point) }
                else { game.extendChain(to: point) }
            }
    }

    private func draw(in context: inout GraphicsContext, cell: CGFloat) {
        func centre(_ point: SLPoint) -> CGPoint {
            CGPoint(x: (CGFloat(point.x) + 0.5) * cell, y: (CGFloat(point.y) + 0.5) * cell)
        }
        let span = CGSize(width: CGFloat(level.width) * cell,
                          height: CGFloat(level.height) * cell)

        context.fill(Path(roundedRect: CGRect(origin: .zero, size: span),
                          cornerRadius: cell * 0.12),
                     with: .color(Color.Compass.surfaceElevated))

        // The chain, under the dots so it reads as a line threaded through them.
        if game.chain.count >= 2 {
            var line = Path()
            line.move(to: centre(game.chain.points[0]))
            for point in game.chain.points.dropFirst() { line.addLine(to: centre(point)) }
            context.stroke(line,
                           with: .color(colour(for: game.chain.kind ?? .coral).opacity(0.55)),
                           style: StrokeStyle(lineWidth: cell * 0.22,
                                              lineCap: .round, lineJoin: .round))
        }

        for y in 0..<level.height {
            for x in 0..<level.width {
                let point = SLPoint(x: x, y: y)
                guard let kind = game.board.kind(at: point) else { continue }
                let middle = centre(point)
                let marked = game.wouldTake(point)
                let inChain = game.isInChain(point)

                // A fish about to be taken swells and gets a ring round it. With
                // a closed ring that is the whole shoal at once, which is the
                // board showing the player what they have just earned.
                let size = cell * (marked ? 0.60 : 0.46)
                let box = CGRect(x: middle.x - size / 2, y: middle.y - size / 2,
                                 width: size, height: size)

                if marked {
                    context.stroke(Path(ellipseIn: box.insetBy(dx: -cell * 0.06,
                                                               dy: -cell * 0.06)),
                                   with: .color(Color.Compass.gold),
                                   lineWidth: max(2, cell * 0.05))
                }
                drawMark(kind.shape, in: box, colour: colour(for: kind),
                         emphasised: inChain, context: &context, cell: cell)
            }
        }
    }

    /// Each kind is a different shape, so the board is readable without relying
    /// on telling six hues apart.
    private func drawMark(_ shape: SLShape,
                          in box: CGRect,
                          colour: Color,
                          emphasised: Bool,
                          context: inout GraphicsContext,
                          cell: CGFloat) {
        var path = Path()
        switch shape {
        case .circle:
            path.addEllipse(in: box)
        case .square:
            path.addRoundedRect(in: box.insetBy(dx: box.width * 0.06, dy: box.height * 0.06),
                                cornerSize: CGSize(width: box.width * 0.2,
                                                   height: box.width * 0.2))
        case .triangle:
            path.move(to: CGPoint(x: box.midX, y: box.minY))
            path.addLine(to: CGPoint(x: box.maxX, y: box.maxY))
            path.addLine(to: CGPoint(x: box.minX, y: box.maxY))
            path.closeSubpath()
        case .diamond:
            path.move(to: CGPoint(x: box.midX, y: box.minY))
            path.addLine(to: CGPoint(x: box.maxX, y: box.midY))
            path.addLine(to: CGPoint(x: box.midX, y: box.maxY))
            path.addLine(to: CGPoint(x: box.minX, y: box.midY))
            path.closeSubpath()
        case .hexagon:
            for step in 0..<6 {
                let angle = Double(step) / 6 * 2 * .pi - .pi / 2
                let point = CGPoint(x: box.midX + cos(angle) * box.width / 2,
                                    y: box.midY + sin(angle) * box.height / 2)
                if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.closeSubpath()
        case .star:
            for step in 0..<10 {
                let angle = Double(step) / 10 * 2 * .pi - .pi / 2
                let radius = box.width / 2 * (step.isMultiple(of: 2) ? 1 : 0.46)
                let point = CGPoint(x: box.midX + cos(angle) * radius,
                                    y: box.midY + sin(angle) * radius)
                if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.closeSubpath()
        }
        context.fill(path, with: .color(colour))
        if emphasised {
            context.stroke(path, with: .color(Color.Compass.navyDeep), lineWidth: max(1.5, cell * 0.04))
        }
    }

    private func colour(for kind: SLKind) -> Color {
        switch kind {
        case .coral:  return Color.Compass.coral
        case .aegean: return Color.Compass.aegean
        case .olive:  return Color.Compass.olive
        case .gold:   return Color.Compass.gold
        case .plum:   return Color.Compass.plum
        case .navy:   return Color.Compass.navy
        }
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: CGFloat.Compass.sm) {
            if game.isRing {
                Label("A ring — this takes every one of them.",
                      systemImage: "circle.circle.fill")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.statusSuccess)
                    .accessibilityAddTraits(.updatesFrequently)
            } else if let caught = game.lastCatch, caught.count > 0 {
                Label(caught.ring
                      ? "Ringed the \(caught.kind.displayName) shoal — \(caught.count) taken."
                      : "\(caught.count) \(caught.kind.displayName) taken.",
                      systemImage: caught.ring ? "circle.circle.fill" : "checkmark")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textSecondary)
            } else {
                Label("Drag through touching fish of a kind. Close a ring to take them all.",
                      systemImage: "hand.draw")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textTertiary)
                    .multilineTextAlignment(.center)
            }

            Button { game.restart() } label: {
                Label("Restart", systemImage: "arrow.counterclockwise")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textPrimary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, CGFloat.Compass.sm)
                    .background(
                        RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                            .fill(Color.Compass.interactiveSecondary.opacity(0.25))
                    )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Restart the level")
        }
    }

    // MARK: - Finished

    private var finishOverlay: some View {
        PuzzleSolvedOverlay(
            title: game.isWon ? "The shoal is in" : "The shoal got away",
            detail: game.isWon
                ? (game.movesLeft > 0
                   ? "Cleared with \(game.movesLeft) move\(game.movesLeft == 1 ? "" : "s") to spare."
                   : "Cleared on the very last move.")
                : "Out of moves. Try a ring earlier.",
            overviewTitle: "Levels",
            onOverview: onExit,
            onNext: game.isWon ? onNext : { game.restart() }
        ) {
            PuzzleSolvedGlyph(systemName: game.isWon ? "fish.fill" : "arrow.counterclockwise")
        }
        .animation(reduceMotion ? nil : .Compass.standard, value: game.isOver)
    }
}

// MARK: - A kind, drawn small

/// The shape and colour of one kind, for goal rows and level cards.
struct SLKindMark: View {
    let kind: SLKind

    var body: some View {
        Canvas { context, size in
            let box = CGRect(origin: .zero, size: size).insetBy(dx: 1, dy: 1)
            var path = Path()
            switch kind.shape {
            case .circle: path.addEllipse(in: box)
            case .square: path.addRoundedRect(in: box, cornerSize: CGSize(width: 3, height: 3))
            case .triangle:
                path.move(to: CGPoint(x: box.midX, y: box.minY))
                path.addLine(to: CGPoint(x: box.maxX, y: box.maxY))
                path.addLine(to: CGPoint(x: box.minX, y: box.maxY))
                path.closeSubpath()
            case .diamond:
                path.move(to: CGPoint(x: box.midX, y: box.minY))
                path.addLine(to: CGPoint(x: box.maxX, y: box.midY))
                path.addLine(to: CGPoint(x: box.midX, y: box.maxY))
                path.addLine(to: CGPoint(x: box.minX, y: box.midY))
                path.closeSubpath()
            case .hexagon, .star:
                let points = kind.shape == .hexagon ? 6 : 10
                for step in 0..<points {
                    let angle = Double(step) / Double(points) * 2 * .pi - .pi / 2
                    let radius = box.width / 2
                        * (kind.shape == .star && !step.isMultiple(of: 2) ? 0.46 : 1)
                    let point = CGPoint(x: box.midX + cos(angle) * radius,
                                        y: box.midY + sin(angle) * radius)
                    if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
                path.closeSubpath()
            }
            context.fill(path, with: .color(SLKindMark.colour(kind)))
        }
        .accessibilityHidden(true)
    }

    static func colour(_ kind: SLKind) -> Color {
        switch kind {
        case .coral:  return Color.Compass.coral
        case .aegean: return Color.Compass.aegean
        case .olive:  return Color.Compass.olive
        case .gold:   return Color.Compass.gold
        case .plum:   return Color.Compass.plum
        case .navy:   return Color.Compass.navy
        }
    }
}
