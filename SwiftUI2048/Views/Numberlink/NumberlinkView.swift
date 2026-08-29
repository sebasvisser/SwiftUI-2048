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
                }, onNext: next(after: game))
            } else {
                picker
            }
        }
        .background(Color.Compass.surfacePrimary)
        .navigationTitle("Numberlink")
        .inlineNavigationTitle()
    }

    /// The following board of the same size — which is exactly the next card in
    /// the section the player picked from, so "next" means what it looks like.
    private func next(after game: NLGameLogic) -> (() -> Void)? {
        let siblings = NLCatalog.shared.puzzles.filter { $0.size == game.puzzle.size }
        guard let index = siblings.firstIndex(where: { $0.id == game.puzzle.id }),
              index + 1 < siblings.count else { return nil }
        let following = siblings[index + 1]
        return {
            solved = NLGameLogic.solvedIDs
            game.load(following)
        }
    }

    private var picker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CGFloat.Compass.xl) {
                header
                // A section per board size rather than per tier: a tier now
                // holds two sizes and a couple of hundred boards, and one
                // undifferentiated wall of cards that long is not a list you
                // can find your place in.
                ForEach(NLDifficulty.allCases) { difficulty in
                    ForEach(difficulty.sizes, id: \.self) { size in
                        section(difficulty, size: size)
                    }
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

    private func section(_ difficulty: NLDifficulty, size: Int) -> some View {
        let puzzles = NLCatalog.shared.puzzles(difficulty).filter { $0.size == size }
        let done = puzzles.filter { solved.contains($0.id) }.count
        return VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            HStack {
                Label("\(difficulty.displayName) · \(size)×\(size)",
                      systemImage: difficulty.icon)
                    .font(.Compass.cardTitle)
                    .foregroundStyle(Color.Compass.textPrimary)
                Spacer()
                Text("\(done)/\(puzzles.count)")
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textTertiary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(difficulty.displayName), \(size) by \(size), "
                                + "\(done) of \(puzzles.count) solved")
            .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 62), spacing: CGFloat.Compass.sm)],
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
                Text("\(puzzle.colours)")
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
        .accessibilityLabel("Puzzle \(number), \(puzzle.size) by \(puzzle.size), \(puzzle.colours) flows"
                            + (isSolved ? ", solved" : ""))
    }
}
