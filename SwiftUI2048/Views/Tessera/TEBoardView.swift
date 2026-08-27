//
//  TEBoardView.swift
//  SwiftUI2048
//
//  Tessera — the board.
//
//  Two decisions shape this screen. Tiles are real buttons rather than a drawn
//  canvas, so every one of them is a VoiceOver element that says where it is and
//  what it holds, and a Voice Control target; a 15x15 puzzle is 225 of them,
//  which SwiftUI handles without complaint. And a drag gesture sits alongside
//  the buttons rather than instead of them, so a run of eight tiles is one
//  swipe — the single thing that makes a nonogram bearable on a phone.
//
//  Tile size is computed from the width available rather than fixed: a 5x5 at
//  the size a 15x15 needs is a postage stamp adrift in an empty screen, and its
//  tiles are a poor target for a thumb. So the board fills the width it is
//  given, down to a `@ScaledMetric` floor that keeps the clue numbers legible at
//  large Dynamic Type sizes — below that it scrolls instead of shrinking.
//

import SwiftUI

struct TEBoardView: View {

    @Bindable var game: TEGameLogic
    let onExit: () -> Void

    /// The smallest a tile may get before the board scrolls instead. Scaled, so
    /// it grows with the user's text size.
    @ScaledMetric(relativeTo: .caption) private var minimumCell: CGFloat = 22
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The value a drag is painting, decided by the tile it started on.
    @State private var paintValue: TECell?
    @State private var lastPainted: (row: Int, column: Int)?

    private var puzzle: TEPuzzle { game.puzzle }

    /// Tiles across, counting the gutter the row clues need.
    private var columnsWide: CGFloat { CGFloat(puzzle.rowClueDepth + puzzle.width) }

    /// Fill the width, but never grow a 5x5 into absurdity nor shrink a 15x15
    /// below something a thumb can hit.
    private func cellSide(fitting width: CGFloat) -> CGFloat {
        let ideal = (width - CGFloat.Compass.sm * 2) / columnsWide
        return min(max(ideal, minimumCell), 56)
    }

    private func gutter(_ cell: CGFloat) -> CGFloat { CGFloat(puzzle.rowClueDepth) * cell }
    private func clueHeight(_ cell: CGFloat) -> CGFloat { CGFloat(puzzle.colClueDepth) * cell }

    var body: some View {
        VStack(spacing: CGFloat.Compass.md) {
            headerBar

            GeometryReader { geometry in
                let cell = cellSide(fitting: geometry.size.width)
                ScrollView([.horizontal, .vertical]) {
                    grid(cell)
                        .padding(CGFloat.Compass.sm)
                        .frame(minWidth: geometry.size.width,
                               minHeight: geometry.size.height)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            controls
        }
        .padding(CGFloat.Compass.base)
        .hidingTabBar()
        .overlay { if game.isSolved { solvedOverlay } }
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

            Text("\(game.filledCount) / \(game.targetCount)")
                .font(.Compass.captionStrong)
                .foregroundStyle(Color.Compass.textSecondary)
                .accessibilityLabel("\(game.filledCount) of \(game.targetCount) tiles filled")
                .accessibilityAddTraits(.updatesFrequently)

            if game.hintsUsed > 0 {
                Label("\(game.hintsUsed)", systemImage: "lightbulb.fill")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textTertiary)
                    .accessibilityLabel("\(game.hintsUsed) hints used")
            }
        }
    }

    // MARK: - Grid

    private func grid(_ cell: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom, spacing: 0) {
                // Empty corner above the row clues.
                Color.clear.frame(width: gutter(cell), height: clueHeight(cell))
                ForEach(0..<puzzle.width, id: \.self) { column in
                    columnClue(column, cell: cell)
                }
            }
            HStack(alignment: .top, spacing: 0) {
                VStack(spacing: 0) {
                    ForEach(0..<puzzle.height, id: \.self) { row in
                        rowClue(row, cell: cell)
                    }
                }
                tiles(cell)
            }
        }
    }

    private func columnClue(_ column: Int, cell: CGFloat) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            ForEach(Array(puzzle.colClues[column].enumerated()), id: \.offset) { _, value in
                Text("\(value)")
                    .font(.Compass.label)
                    .foregroundStyle(game.isColumnSatisfied(column)
                                     ? Color.Compass.textDisabled : Color.Compass.textPrimary)
                    .frame(width: cell, height: cell)
            }
        }
        .frame(width: cell, height: clueHeight(cell), alignment: .bottom)
        .background(alignment: .bottom) {
            // Every fifth column gets a tint, so long runs stay countable.
            if (column / 5) % 2 == 1 {
                Color.Compass.surfaceSecondary.opacity(0.5)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Column \(column + 1) clue: "
                            + puzzle.colClues[column].map(String.init).joined(separator: ", ")
                            + (game.isColumnSatisfied(column) ? ", complete" : ""))
    }

    private func rowClue(_ row: Int, cell: CGFloat) -> some View {
        HStack(spacing: 0) {
            Spacer(minLength: 0)
            ForEach(Array(puzzle.rowClues[row].enumerated()), id: \.offset) { _, value in
                Text("\(value)")
                    .font(.Compass.label)
                    .foregroundStyle(game.isRowSatisfied(row)
                                     ? Color.Compass.textDisabled : Color.Compass.textPrimary)
                    .frame(width: cell, height: cell)
            }
        }
        .frame(width: gutter(cell), height: cell, alignment: .trailing)
        .background {
            if (row / 5) % 2 == 1 {
                Color.Compass.surfaceSecondary.opacity(0.5)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Row \(row + 1) clue: "
                            + puzzle.rowClues[row].map(String.init).joined(separator: ", ")
                            + (game.isRowSatisfied(row) ? ", complete" : ""))
    }

    private func tiles(_ cell: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<puzzle.height, id: \.self) { row in
                HStack(spacing: 0) {
                    ForEach(0..<puzzle.width, id: \.self) { column in
                        tile(row: row, column: column, cell: cell)
                    }
                }
            }
        }
        .overlay { blockLines(cell) }
        .contentShape(Rectangle())
        // Painting a run in one swipe. It sits alongside the buttons rather than
        // over them, so a tap is still a tap.
        .simultaneousGesture(
            DragGesture(minimumDistance: 8)
                .onChanged { value in paint(at: value.location, cell: cell) }
                .onEnded { _ in
                    paintValue = nil
                    lastPainted = nil
                }
        )
    }

    private func tile(row: Int, column: Int, cell: CGFloat) -> some View {
        let state = game.board[row, column]
        let flagged = game.isFlagged(row: row, column: column)
        let hinted = game.hintedCell.map { $0.row == row && $0.column == column } ?? false

        return Button {
            game.tap(row: row, column: column)
        } label: {
            ZStack {
                Rectangle()
                    .fill(fillColour(state))
                Rectangle()
                    .stroke(Color.Compass.borderSubtle, lineWidth: 0.5)
                if state == .marked {
                    Image(systemName: "xmark")
                        .font(.system(size: cell * 0.4, weight: .semibold))
                        .foregroundStyle(Color.Compass.textTertiary)
                }
                if flagged {
                    // A mistake is called out by a glyph, not by colour alone.
                    Image(systemName: "exclamationmark")
                        .font(.system(size: cell * 0.5, weight: .bold))
                        .foregroundStyle(Color.Compass.textInverse)
                }
                if hinted {
                    Rectangle()
                        .stroke(Color.Compass.gold, lineWidth: 2.5)
                }
            }
            .frame(width: cell, height: cell)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Row \(row + 1), column \(column + 1)")
        .accessibilityValue(describe(state))
        .accessibilityHint(game.mode == .fill ? "Fills the tile" : "Marks the tile as background")
    }

    private func fillColour(_ cell: TECell) -> Color {
        switch cell {
        case .filled:  return Color.Compass.navy
        case .marked:  return Color.Compass.surfaceSecondary
        case .unknown: return Color.Compass.surfaceElevated
        }
    }

    private func describe(_ cell: TECell) -> String {
        switch cell {
        case .filled:  return "Filled"
        case .marked:  return "Marked as background"
        case .unknown: return "Empty"
        }
    }

    /// Heavier rules every five tiles. Counting to seven along an unbroken grid
    /// is where mistakes come from.
    private func blockLines(_ cell: CGFloat) -> some View {
        Canvas { context, size in
            let colour = Color.Compass.borderStrong
            for column in stride(from: 5, to: puzzle.width, by: 5) {
                let x = CGFloat(column) * cell
                context.stroke(Path { $0.move(to: CGPoint(x: x, y: 0))
                                      $0.addLine(to: CGPoint(x: x, y: size.height)) },
                               with: .color(colour), lineWidth: 1.5)
            }
            for row in stride(from: 5, to: puzzle.height, by: 5) {
                let y = CGFloat(row) * cell
                context.stroke(Path { $0.move(to: CGPoint(x: 0, y: y))
                                      $0.addLine(to: CGPoint(x: size.width, y: y)) },
                               with: .color(colour), lineWidth: 1.5)
            }
            context.stroke(Path(CGRect(origin: .zero, size: size)),
                           with: .color(colour), lineWidth: 1.5)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - Painting

    private func paint(at location: CGPoint, cell: CGFloat) {
        let column = Int(location.x / cell)
        let row = Int(location.y / cell)
        guard game.board.contains(row: row, column: column) else { return }
        if let last = lastPainted, last.row == row, last.column == column { return }

        // The first tile of a drag decides what the whole drag writes, so a
        // swipe never toggles tiles back and forth under the finger.
        let value = paintValue ?? game.valueAfterTapping(row: row, column: column)
        paintValue = value
        lastPainted = (row, column)
        game.set(row: row, column: column, to: value)
    }

    // MARK: - Controls

    private var controls: some View {
        VStack(spacing: CGFloat.Compass.sm) {
            Picker("Mode", selection: $game.mode) {
                ForEach(TEGameLogic.Mode.allCases) { mode in
                    Label(mode.displayName, systemImage: mode.icon).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel("What a tap does")

            HStack(spacing: CGFloat.Compass.sm) {
                action("Hint", icon: "lightbulb.fill") { game.hint() }
                action("Check", icon: "checkmark.seal.fill") { game.check() }
                action("Clear", icon: "arrow.counterclockwise") { game.clear() }
            }

            if game.hasFlaggedMistakes {
                Label("Marked tiles are not part of the picture.",
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.statusWarning)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
    }

    private func action(_ title: String,
                        icon: String,
                        perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Label(title, systemImage: icon)
                .font(.Compass.captionStrong)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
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
                TEPictureThumbnail(puzzle: puzzle)
                    .frame(width: 160, height: 160)
                    .padding(CGFloat.Compass.md)
                    .background(
                        RoundedRectangle(cornerRadius: CGFloat.CompassRadius.md)
                            .fill(Color.Compass.surfaceElevated)
                    )

                Text(puzzle.name)
                    .font(.Compass.heroTitle)
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)

                Text(game.hintsUsed == 0
                     ? "Solved without a single hint."
                     : "Solved with \(game.hintsUsed) hint\(game.hintsUsed == 1 ? "" : "s").")
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.skyPale)

                HStack(spacing: CGFloat.Compass.md) {
                    Button(action: onExit) {
                        Text("Puzzles")
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.textPrimary)
                            .padding(.horizontal, CGFloat.Compass.xl)
                            .padding(.vertical, CGFloat.Compass.md)
                            .background(Capsule().fill(Color.Compass.surfaceElevated))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Back to the puzzle list")

                    Button { game.loadEndless() } label: {
                        Text("Another")
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.textOnGold)
                            .padding(.horizontal, CGFloat.Compass.xl)
                            .padding(.vertical, CGFloat.Compass.md)
                            .background(Capsule().fill(Color.Compass.gold))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Generate another puzzle this size")
                }
            }
            .padding(CGFloat.Compass.xxl)
        }
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96)))
        .animation(reduceMotion ? nil : .Compass.standard, value: game.isSolved)
    }
}
