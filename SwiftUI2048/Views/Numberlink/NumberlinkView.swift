//
//  NumberlinkView.swift
//  SwiftUI2048
//
//  Numberlink — choosing a board.
//

import SwiftUI

struct NumberlinkView: View {

    @State private var game: NLGameLogic?
    @State private var solved = NLGameLogic.solvedIDs

    var body: some View {
        Group {
            if let game {
                NLBoardView(game: game, onExit: {
                    solved = NLGameLogic.solvedIDs
                    self.game = nil
                })
            } else {
                picker
            }
        }
        .background(Color.Compass.surfacePrimary)
        .navigationTitle("Numberlink")
        .inlineNavigationTitle()
    }

    private var picker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CGFloat.Compass.xl) {
                header
                ForEach(NLDifficulty.allCases) { difficulty in
                    section(difficulty)
                }
            }
            .padding(CGFloat.Compass.base)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            Text("Join every pair")
                .font(.Compass.heroTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text("Each shape appears twice. Drag from one to the other without "
                 + "crossing another flow — and fill every square on the way. "
                 + "Covering the whole board is what makes the answer the only "
                 + "one there is.")
                .font(.Compass.body)
                .foregroundStyle(Color.Compass.textSecondary)

            Label("\(solved.count) of \(NLCatalog.shared.puzzles.count) solved",
                  systemImage: "point.topleft.down.to.point.bottomright.curvepath.fill")
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textTertiary)
        }
    }

    private func section(_ difficulty: NLDifficulty) -> some View {
        let puzzles = NLCatalog.shared.puzzles(difficulty)
        return VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            Label("\(difficulty.displayName) · \(difficulty.size)×\(difficulty.size)",
                  systemImage: difficulty.icon)
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: CGFloat.Compass.sm)],
                      spacing: CGFloat.Compass.sm) {
                ForEach(Array(puzzles.enumerated()), id: \.element.id) { index, puzzle in
                    card(puzzle, number: index + 1)
                }
            }
        }
    }

    private func card(_ puzzle: NLPuzzle, number: Int) -> some View {
        let isSolved = solved.contains(puzzle.id)
        return Button {
            game = NLGameLogic(puzzle: puzzle)
        } label: {
            VStack(spacing: 2) {
                Image(systemName: isSolved ? "checkmark.circle.fill" : "circle.dotted")
                    .font(.system(size: 18))
                    .foregroundStyle(isSolved ? Color.Compass.statusSuccess
                                              : Color.Compass.textTertiary)
                Text("\(number)")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textPrimary)
                Text("\(puzzle.colours) flows")
                    .font(.Compass.label)
                    .foregroundStyle(Color.Compass.textTertiary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, CGFloat.Compass.sm)
            .background(
                RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                    .fill(Color.Compass.surfaceElevated)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Puzzle \(number), \(puzzle.colours) flows"
                            + (isSolved ? ", solved" : ""))
    }
}
