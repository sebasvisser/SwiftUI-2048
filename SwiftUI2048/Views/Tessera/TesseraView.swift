//
//  TesseraView.swift
//  SwiftUI2048
//
//  Tessera — choosing a picture.
//
//  A solved puzzle shows its picture in the list; an unsolved one shows only its
//  size. That is the whole reward loop of a nonogram — you are working to find
//  out what the thing is — and printing the answer on the way in would give it
//  away for nothing.
//

import SwiftUI

struct TesseraView: View {

    @State private var game: TEGameLogic?
    @State private var solved = TEGameLogic.solvedIDs

    var body: some View {
        Group {
            if let game {
                TEBoardView(game: game, onExit: {
                    solved = TEGameLogic.solvedIDs
                    self.game = nil
                }, onNext: next(after: game))
            } else {
                picker
            }
        }
        .background(Color.Compass.surfacePrimary)
        .navigationTitle("Tessera")
        .inlineNavigationTitle()
    }

    /// What "Next" does here. Within an authored set it is the following
    /// picture at the same difficulty; in endless mode there is always another,
    /// so it generates one. At the end of a set there is no next, and the button
    /// takes itself away.
    private func next(after game: TEGameLogic) -> (() -> Void)? {
        if game.puzzle.id.hasPrefix("endless-") {
            return {
                solved = TEGameLogic.solvedIDs
                game.loadEndless()
            }
        }
        let siblings = TECatalog.shared.puzzles(game.puzzle.difficulty)
        guard let index = siblings.firstIndex(where: { $0.id == game.puzzle.id }),
              index + 1 < siblings.count else { return nil }
        let following = siblings[index + 1]
        return {
            solved = TEGameLogic.solvedIDs
            game.load(following)
        }
    }

    // MARK: - Picker

    private var picker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CGFloat.Compass.xl) {
                header

                ForEach(TEDifficulty.allCases) { difficulty in
                    section(difficulty)
                }

                endless
            }
            .padding(CGFloat.Compass.base)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            Text("The numbers are the picture")
                .font(.Compass.heroTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text("Beside every row and column are the lengths of the runs of "
                 + "tiles in it, in order. Work out which tiles must be filled "
                 + "and the picture comes out. No clock, no penalty — every "
                 + "puzzle here can be reasoned to the end without guessing.")
                .font(.Compass.body)
                .foregroundStyle(Color.Compass.textSecondary)

            let total = TECatalog.shared.puzzles.count
            let done = solved.filter { !$0.hasPrefix("endless-") }.count
            Label("\(done) of \(total) pictures found", systemImage: "square.grid.3x3.fill")
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textTertiary)
        }
    }

    private func section(_ difficulty: TEDifficulty) -> some View {
        let puzzles = TECatalog.shared.puzzles(difficulty)
        return VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            Label("\(difficulty.displayName) · \(TEGenerator.size(for: difficulty))×\(TEGenerator.size(for: difficulty))",
                  systemImage: difficulty.icon)
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 104), spacing: CGFloat.Compass.sm)],
                      spacing: CGFloat.Compass.sm) {
                ForEach(Array(puzzles.enumerated()), id: \.element.id) { index, puzzle in
                    card(puzzle, number: index + 1)
                }
            }
        }
    }

    private func card(_ puzzle: TEPuzzle, number: Int) -> some View {
        let isSolved = solved.contains(puzzle.id)
        return Button {
            game = TEGameLogic(puzzle: puzzle)
        } label: {
            VStack(spacing: CGFloat.Compass.xs) {
                ZStack {
                    RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                        .fill(Color.Compass.surfaceSecondary)
                    if isSolved {
                        TEPictureThumbnail(puzzle: puzzle)
                            .padding(CGFloat.Compass.sm)
                    } else {
                        Image(systemName: "questionmark")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(Color.Compass.textTertiary)
                    }
                }
                .frame(height: 84)

                // Unsolved cards are numbered rather than all reading "5×5",
                // so you can tell which one you were part-way through.
                Text(isSolved ? puzzle.name : "No. \(number)")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(isSolved ? Color.Compass.textPrimary
                                              : Color.Compass.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(CGFloat.Compass.sm)
            .background(
                RoundedRectangle(cornerRadius: CGFloat.CompassRadius.md)
                    .fill(Color.Compass.surfaceElevated)
            )
            .overlay(alignment: .topTrailing) {
                // Solved is marked with a glyph, not only by showing the picture.
                if isSolved {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color.Compass.statusSuccess)
                        .padding(CGFloat.Compass.xs)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isSolved ? "\(puzzle.name), solved"
                            : "Puzzle number \(number), unsolved, \(puzzle.width) by \(puzzle.height)")
        .accessibilityHint("Opens the puzzle")
    }

    private var endless: some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            Label("Endless", systemImage: "infinity")
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text("Fresh pictures, generated and checked the same way — if one "
                 + "cannot be reasoned out, it is thrown away before you see it.")
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textSecondary)

            HStack(spacing: CGFloat.Compass.sm) {
                ForEach(TEDifficulty.allCases) { difficulty in
                    Button {
                        let side = TEGenerator.size(for: difficulty)
                        let random = TMSystemRandom()
                        if let generated = TEGenerator.puzzle(
                            width: side, height: side, difficulty: difficulty,
                            index: TEGameLogic.gamesPlayed + 1, random: random) {
                            game = TEGameLogic(puzzle: generated, random: random)
                        }
                    } label: {
                        Label(difficulty.displayName, systemImage: difficulty.icon)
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
                    .accessibilityLabel("New \(difficulty.displayName) puzzle")
                }
            }
        }
    }
}

// MARK: - Thumbnail

/// The finished picture, small. One Canvas rather than a stack of rectangles —
/// a 15x15 thumbnail is 225 shapes and there may be twenty of them on screen.
struct TEPictureThumbnail: View {
    let puzzle: TEPuzzle

    var body: some View {
        Canvas { context, size in
            let side = min(size.width / CGFloat(puzzle.width),
                           size.height / CGFloat(puzzle.height))
            let originX = (size.width - side * CGFloat(puzzle.width)) / 2
            let originY = (size.height - side * CGFloat(puzzle.height)) / 2
            for row in 0..<puzzle.height {
                for column in 0..<puzzle.width where puzzle.isFilled(row: row, column: column) {
                    let rect = CGRect(x: originX + CGFloat(column) * side,
                                      y: originY + CGFloat(row) * side,
                                      width: side, height: side)
                    context.fill(Path(rect), with: .color(Color.Compass.navy))
                }
            }
        }
        .accessibilityHidden(true)
    }
}
