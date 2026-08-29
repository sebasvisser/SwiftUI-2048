//
//  NLBoardView.swift
//  SwiftUI2048
//
//  Numberlink — the board.
//
//  Drawn as one Canvas, because the thing being drawn is a continuous ribbon
//  through the grid rather than a set of independent cells — the corners have to
//  join up, and that is far easier to draw than to lay out. A single drag
//  gesture over the whole grid does the input.
//
//  A canvas is opaque to VoiceOver, so an invisible grid of buttons sits on top
//  purely for assistive access: each announces its square and what runs through
//  it, and activating one draws toward it a step at a time.
//

import SwiftUI

struct NLBoardView: View {

    @Bindable var game: NLGameLogic
    let onExit: () -> Void
    /// Nil at the end of a set; the button hides itself then.
    var onNext: (() -> Void)?

    @ScaledMetric(relativeTo: .caption) private var minimumCell: CGFloat = 28
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var puzzle: NLPuzzle { game.puzzle }

    var body: some View {
        VStack(spacing: CGFloat.Compass.md) {
            headerBar

            GeometryReader { geometry in
                let cell = cellSide(fitting: geometry.size)
                board(cell)
                    .frame(width: cell * CGFloat(puzzle.size),
                           height: cell * CGFloat(puzzle.size))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            footer
        }
        .padding(CGFloat.Compass.base)
        .hidingTabBar()
        .overlay { if game.isSolved { solvedOverlay } }
    }

    private func cellSide(fitting size: CGSize) -> CGFloat {
        let ideal = min(size.width, size.height) / CGFloat(puzzle.size)
        return max(ideal, minimumCell)
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack {
            Button(action: onExit) {
                Label("Puzzles", systemImage: "chevron.left")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textLink)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back to the puzzle list")

            Spacer()

            Text("\(game.joinedCount) / \(puzzle.colours) joined")
                .font(.Compass.captionStrong)
                .foregroundStyle(Color.Compass.textSecondary)
                .accessibilityAddTraits(.updatesFrequently)

            Text("· \(game.filledCount * 100 / game.cellCount)%")
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textTertiary)
                .accessibilityLabel("\(game.filledCount * 100 / game.cellCount) percent covered")
        }
    }

    // MARK: - Board

    private func board(_ cell: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in draw(in: &context, cell: cell) }
                .allowsHitTesting(false)

            // Invisible, but real controls — the canvas cannot be read aloud.
            VStack(spacing: 0) {
                ForEach(0..<puzzle.size, id: \.self) { y in
                    HStack(spacing: 0) {
                        ForEach(0..<puzzle.size, id: \.self) { x in
                            accessibilityCell(NLPoint(x: x, y: y), cell: cell)
                        }
                    }
                }
            }
        }
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let point = NLPoint(x: Int(value.location.x / cell),
                                        y: Int(value.location.y / cell))
                    guard puzzle.contains(point) else { return }
                    if game.drawing == nil {
                        game.beginDrag(at: point)
                    } else {
                        game.dragged(to: point)
                    }
                }
                .onEnded { _ in game.endDrag() }
        )
    }

    private func accessibilityCell(_ point: NLPoint, cell: CGFloat) -> some View {
        let colour = game.owner(of: point)
        let terminal = puzzle.terminal(at: point)
        return Color.clear
            .frame(width: cell, height: cell)
            .contentShape(Rectangle())
            .accessibilityElement()
            .accessibilityLabel("Row \(point.y + 1), column \(point.x + 1)")
            .accessibilityValue(
                terminal.map { "\(NLPalette.name($0)) terminal" }
                    ?? (colour >= 0 ? "\(NLPalette.name(colour)) flow" : "Empty"))
            .accessibilityHint("Double tap to draw the flow here")
            .accessibilityAction {
                if game.drawing == nil { game.beginDrag(at: point) }
                else { game.dragged(to: point) }
            }
    }

    private func draw(in context: inout GraphicsContext, cell: CGFloat) {
        func centre(_ point: NLPoint) -> CGPoint {
            CGPoint(x: (CGFloat(point.x) + 0.5) * cell, y: (CGFloat(point.y) + 0.5) * cell)
        }
        let span = CGFloat(puzzle.size) * cell
        let board = CGRect(x: 0, y: 0, width: span, height: span)

        // A board of its own rather than bare page. Without it the grid had
        // nothing to sit against and the whole thing read as a faint suggestion.
        context.fill(Path(roundedRect: board, cornerRadius: cell * 0.12),
                     with: .color(Color.Compass.surfaceElevated))

        // The grid. This began as `borderSubtle` (#EEF1F4) and my first attempt
        // at fixing it moved to `borderDefault` (#E2E6EA) — a change of almost
        // nothing, since both sit around 1.1:1 against the board and neither is
        // really visible. Even `borderStrong` only reaches about 1.5:1.
        //
        // A grid you count squares along is a UI component, so it wants 3:1.
        // `textTertiary` is the lightest Compass token that gets there, and it
        // is adaptive, so the line holds up in dark mode too.
        for index in 0...puzzle.size {
            let offset = CGFloat(index) * cell
            context.stroke(Path { $0.move(to: CGPoint(x: offset, y: 0))
                                  $0.addLine(to: CGPoint(x: offset, y: span)) },
                           with: .color(Color.Compass.textTertiary), lineWidth: 1)
            context.stroke(Path { $0.move(to: CGPoint(x: 0, y: offset))
                                  $0.addLine(to: CGPoint(x: span, y: offset)) },
                           with: .color(Color.Compass.textTertiary), lineWidth: 1)
        }
        context.stroke(Path(roundedRect: board, cornerRadius: cell * 0.12),
                       with: .color(Color.Compass.textSecondary), lineWidth: 2)

        // The ribbons. Each is drawn twice: a dark casing, then the colour
        // inside it. Three of the twelve flow colours are pale — a light gold on
        // a near-white page is about 1.4:1, which is why this game came back as
        // hard to read — and an outline gives every flow a defined edge whatever
        // its fill.
        for index in 0..<puzzle.colours {
            let path = game.board.path(index)
            guard path.count >= 2 else { continue }
            var line = Path()
            line.move(to: centre(path[0]))
            for point in path.dropFirst() { line.addLine(to: centre(point)) }

            let width = cell * 0.44
            context.stroke(line, with: .color(Color.Compass.navyDeep.opacity(0.55)),
                           style: StrokeStyle(lineWidth: width + max(2, cell * 0.07),
                                              lineCap: .round, lineJoin: .round))
            context.stroke(line, with: .color(colour(for: index)),
                           style: StrokeStyle(lineWidth: width,
                                              lineCap: .round, lineJoin: .round))
        }

        // Terminals: a filled disc, ringed for the same reason, carrying the
        // flow's glyph in whichever ink actually shows against that fill.
        for index in 0..<puzzle.colours {
            for terminal in [puzzle.terminals[index].a, puzzle.terminals[index].b] {
                let middle = centre(terminal)
                let diameter = cell * 0.70
                let box = CGRect(x: middle.x - diameter / 2, y: middle.y - diameter / 2,
                                 width: diameter, height: diameter)
                context.fill(Path(ellipseIn: box), with: .color(colour(for: index)))
                context.stroke(Path(ellipseIn: box),
                               with: .color(Color.Compass.navyDeep.opacity(0.65)),
                               lineWidth: max(1.5, cell * 0.05))

                var glyph = context.resolve(Image(systemName: NLPalette.symbol(index)))
                glyph.shading = .color(ink(for: index))
                let side = diameter * 0.5
                context.draw(glyph, in: CGRect(x: middle.x - side / 2, y: middle.y - side / 2,
                                               width: side, height: side))
            }
        }
    }

    /// Twelve colours behind twenty-four glyphs, so a colour only ever repeats
    /// against a different shape. The glyph is the primary identifier; the
    /// colour is what makes a flow followable along its length.
    ///
    /// Three of them are pale by design — the palette needs the hue range — so
    /// they are marked, and everything drawn on or around them adapts rather
    /// than assuming white on a dark fill.
    private static let flowColours: [(fill: Color, isPale: Bool)] = [
        (.Compass.coral, false),          (.Compass.aegean, false),
        (.Compass.olive, false),          (.Compass.gold, true),
        (.Compass.plum, false),           (.Compass.terracotta, false),
        (.Compass.navy, false),           (.Compass.aegeanLight, true),
        (.Compass.oliveDeep, false),      (.Compass.goldLight, true),
        (.Compass.terracottaDeep, false), (.Compass.navyMid, false),
    ]

    private func colour(for index: Int) -> Color {
        Self.flowColours[index % Self.flowColours.count].fill
    }

    /// The glyph colour for a terminal. White on a light gold disc is unreadable;
    /// the dark ink is what makes those three flows legible at all.
    private func ink(for index: Int) -> Color {
        Self.flowColours[index % Self.flowColours.count].isPale
            ? Color.Compass.navyDeep : .white
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: CGFloat.Compass.sm) {
            Label("Drag from one shape to its twin. Fill every square.",
                  systemImage: "hand.draw")
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textTertiary)

            HStack(spacing: CGFloat.Compass.sm) {
                action("Hint", icon: "lightbulb.fill") { game.hint() }
                action("Clear", icon: "arrow.counterclockwise") { game.clearAll() }
            }
        }
    }

    private func action(_ title: String, icon: String,
                        perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Label(title, systemImage: icon)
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
        .disabled(game.isSolved)
        .accessibilityLabel(title)
    }

    // MARK: - Solved

    private var solvedOverlay: some View {
        PuzzleSolvedOverlay(
            title: "Every square filled",
            detail: game.hintsUsed == 0
                ? "Solved without a single hint."
                : "Solved with \(game.hintsUsed) hint\(game.hintsUsed == 1 ? "" : "s").",
            onOverview: onExit,
            onNext: onNext
        ) {
            PuzzleSolvedGlyph(systemName: "point.topleft.down.to.point.bottomright.curvepath.fill")
        }
        .animation(reduceMotion ? nil : .Compass.standard, value: game.isSolved)
    }
}
