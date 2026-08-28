//
//  HWBoardView.swift
//  SwiftUI2048
//
//  Hashi — the board.
//
//  Bridges are drawn in one Canvas underneath; islands are real Buttons on top.
//  That split is deliberate: lines are much easier to draw than to lay out, and
//  islands are what the player actually aims at, so they get to be proper
//  controls with VoiceOver labels and Voice Control names.
//
//  A satisfied island dims and a bridge count is drawn as one or two real lines
//  rather than a number, so the board can be read at a glance without counting.
//

import SwiftUI

struct HWBoardView: View {

    @Bindable var game: HWGameLogic
    let onExit: () -> Void

    @ScaledMetric(relativeTo: .caption) private var minimumCell: CGFloat = 30
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var puzzle: HWPuzzle { game.puzzle }

    var body: some View {
        VStack(spacing: CGFloat.Compass.md) {
            headerBar

            GeometryReader { geometry in
                let cell = cellSide(fitting: geometry.size)
                board(cell)
                    .frame(width: cell * CGFloat(puzzle.width),
                           height: cell * CGFloat(puzzle.height))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            footer
        }
        .padding(CGFloat.Compass.base)
        .hidingTabBar()
        .overlay { if game.isSolved { solvedOverlay } }
    }

    /// Islands need to stay comfortably tappable, so the board fills whichever
    /// dimension runs out first and never shrinks below a scaled floor.
    private func cellSide(fitting size: CGSize) -> CGFloat {
        let byWidth = size.width / CGFloat(puzzle.width)
        let byHeight = size.height / CGFloat(puzzle.height)
        return max(min(byWidth, byHeight), minimumCell)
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

            Text("\(game.bridgesLaid) / \(game.bridgesRequired)")
                .font(.Compass.captionStrong)
                .foregroundStyle(Color.Compass.textSecondary)
                .accessibilityLabel("\(game.bridgesLaid) of \(game.bridgesRequired) bridges laid")
                .accessibilityAddTraits(.updatesFrequently)

            if game.hintsUsed > 0 {
                Label("\(game.hintsUsed)", systemImage: "lightbulb.fill")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textTertiary)
                    .accessibilityLabel("\(game.hintsUsed) hints used")
            }
        }
    }

    // MARK: - Board

    private func board(_ cell: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in draw(in: &context, cell: cell) }
                .allowsHitTesting(false)
                .accessibilityHidden(true)

            ForEach(puzzle.islands) { island in
                islandButton(island, cell: cell)
                    .position(x: (CGFloat(island.position.x) + 0.5) * cell,
                              y: (CGFloat(island.position.y) + 0.5) * cell)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { game.clearSelection() }
    }

    private func draw(in context: inout GraphicsContext, cell: CGFloat) {
        func centre(_ point: HWPoint) -> CGPoint {
            CGPoint(x: (CGFloat(point.x) + 0.5) * cell, y: (CGFloat(point.y) + 0.5) * cell)
        }

        for connection in puzzle.connections {
            let count = game.board[connection.id]
            guard count > 0 else { continue }
            let hinted = game.hintedConnection == connection.id
            let colour = hinted ? Color.Compass.gold : Color.Compass.navy
            let from = centre(connection.from)
            let to = centre(connection.to)
            // Two bridges are drawn as two lines, never as a thicker one — the
            // count has to be readable, not inferred from weight.
            let offsets: [CGFloat] = count == 1 ? [0] : [-cell * 0.11, cell * 0.11]
            for offset in offsets {
                var path = Path()
                if connection.horizontal {
                    path.move(to: CGPoint(x: from.x, y: from.y + offset))
                    path.addLine(to: CGPoint(x: to.x, y: to.y + offset))
                } else {
                    path.move(to: CGPoint(x: from.x + offset, y: from.y))
                    path.addLine(to: CGPoint(x: to.x + offset, y: to.y))
                }
                context.stroke(path, with: .color(colour), lineWidth: max(2, cell * 0.07))
            }
        }
    }

    private func islandButton(_ island: HWIsland, cell: CGFloat) -> some View {
        let satisfied = game.isSatisfied(island)
        let overloaded = game.isOverloaded(island)
        let selected = game.selectedIsland == island.id
        let candidate = game.candidatePartners.contains(island.id)
        let diameter = cell * 0.78

        return Button {
            game.tapIsland(island.id)
        } label: {
            ZStack {
                Circle()
                    .fill(overloaded ? Color.Compass.statusErrorSubtle
                          : satisfied ? Color.Compass.surfaceSecondary
                          : Color.Compass.surfaceElevated)
                Circle()
                    .strokeBorder(selected ? Color.Compass.gold
                                  : candidate ? Color.Compass.textLink
                                  : overloaded ? Color.Compass.statusError
                                  : Color.Compass.borderStrong,
                                  lineWidth: selected || candidate ? 3 : 1.5)
                Text("\(island.required)")
                    .font(.system(size: diameter * 0.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(satisfied ? Color.Compass.textTertiary
                                               : Color.Compass.textPrimary)
                // Satisfied is shown by a tick as well as by dimming, and
                // overloaded by a glyph, so neither rides on colour alone.
                if satisfied || overloaded {
                    Image(systemName: overloaded ? "exclamationmark" : "checkmark")
                        .font(.system(size: diameter * 0.28, weight: .bold))
                        .foregroundStyle(overloaded ? Color.Compass.statusError
                                                    : Color.Compass.statusSuccess)
                        .offset(y: diameter * 0.34)
                }
            }
            .frame(width: diameter, height: diameter)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Island needing \(island.required), at column "
                            + "\(island.position.x + 1), row \(island.position.y + 1)")
        .accessibilityValue("\(game.degree(of: island)) of \(island.required) bridges"
                            + (satisfied ? ", complete" : ""))
        .accessibilityHint(selected ? "Selected. Tap an island it faces to lay a bridge."
                           : candidate ? "Tap to lay or change a bridge from the selected island."
                           : "Tap to start a bridge here.")
    }

    // MARK: - Footer

    private var footer: some View {
        VStack(spacing: CGFloat.Compass.sm) {
            if let refusal = game.refusal {
                Label(refusal, systemImage: "xmark.octagon.fill")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.statusWarning)
                    .accessibilityAddTraits(.updatesFrequently)
            } else if game.selectedIsland != nil {
                Label("Now tap an island it faces.", systemImage: "hand.tap.fill")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textSecondary)
            } else {
                Label("Tap an island, then one it faces. Again for a second bridge.",
                      systemImage: "hand.tap")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textTertiary)
            }

            HStack(spacing: CGFloat.Compass.sm) {
                action("Hint", icon: "lightbulb.fill") { game.hint() }
                action("Clear", icon: "arrow.counterclockwise") { game.clear() }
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
        ZStack {
            Color.Compass.navyDeep.opacity(0.85).ignoresSafeArea()
            VStack(spacing: CGFloat.Compass.base) {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 48))
                    .foregroundStyle(Color.Compass.gold)
                Text("All joined")
                    .font(.Compass.heroTitle)
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                Text(game.hintsUsed == 0
                     ? "Solved without a single hint."
                     : "Solved with \(game.hintsUsed) hint\(game.hintsUsed == 1 ? "" : "s").")
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.skyPale)
                Button(action: onExit) {
                    Text("Puzzles")
                        .font(.Compass.cardTitle)
                        .foregroundStyle(Color.Compass.textOnGold)
                        .padding(.horizontal, CGFloat.Compass.xxl)
                        .padding(.vertical, CGFloat.Compass.md)
                        .background(Capsule().fill(Color.Compass.gold))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Back to the puzzle list")
            }
            .padding(CGFloat.Compass.xxl)
        }
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96)))
        .animation(reduceMotion ? nil : .Compass.standard, value: game.isSolved)
    }
}
