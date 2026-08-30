//
//  HashiView.swift
//  SwiftUI2048
//
//  Hashi — choosing a puzzle.
//
//  There is no content file: a puzzle is a pure function of its number, so the
//  list is just the numbers 1 to 30 at each size, identical on every device and
//  generated the moment one is tapped.
//

import SwiftUI

struct HashiView: View {

    @State private var game: HWGameLogic?
    @State private var solved = HWGameLogic.solvedIDs
    @State private var building = false
    /// Which numbered puzzle is on screen. Hashi has no list to look a board up
    /// in — every one is generated from its number — so the number is what has
    /// to be remembered for "next" to mean anything.
    @State private var playing: Playing?

    private struct Playing {
        let difficulty: HWDifficulty
        let index: Int
    }

    /// How many numbered puzzles each size offers.
    private static let perDifficulty = 30

    var body: some View {
        Group {
            if let game {
                HWBoardView(game: game, onExit: {
                    solved = HWGameLogic.solvedIDs
                    playing = nil
                    self.game = nil
                }, onNext: next())
            } else {
                picker
            }
        }
        .background(Color.Compass.surfacePrimary)
        .navigationTitle("Bridges")
        .inlineNavigationTitle()
    }

    /// Generates a numbered puzzle and puts it on screen. Generation is
    /// milliseconds for an easy board but tens of them for a hard one, so it
    /// happens off the main thread either way.
    private func start(_ difficulty: HWDifficulty, index: Int) {
        guard !building, index >= 1, index <= Self.perDifficulty else { return }
        building = true
        Task.detached(priority: .userInitiated) {
            let puzzle = HWGenerator.puzzle(difficulty: difficulty, index: index)
            await MainActor.run {
                building = false
                guard let puzzle else { return }
                solved = HWGameLogic.solvedIDs
                playing = Playing(difficulty: difficulty, index: index)
                if let existing = game {
                    existing.load(puzzle)
                } else {
                    game = HWGameLogic(puzzle: puzzle)
                }
            }
        }
    }

    /// The next number at the same difficulty, or nothing at the end of the set.
    private func next() -> (() -> Void)? {
        guard let playing, playing.index < Self.perDifficulty else { return nil }
        return { start(playing.difficulty, index: playing.index + 1) }
    }

    private var picker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CGFloat.Compass.xl) {
                header
                ForEach(HWDifficulty.allCases) { difficulty in
                    section(difficulty)
                }
            }
            .padding(CGFloat.Compass.base)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            Text("Join every island")
                .font(.Compass.heroTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text("Each island says how many bridge-ends it must finish with. "
                 + "Bridges run straight, at most two between a pair, and never "
                 + "cross. When every number is met and every island can be "
                 + "reached from every other, it is done.")
                .font(.Compass.body)
                .foregroundStyle(Color.Compass.textSecondary)

            Label("\(solved.count) solved", systemImage: "point.3.connected.trianglepath.dotted")
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textTertiary)
        }
    }

    private func section(_ difficulty: HWDifficulty) -> some View {
        let shape = HWGenerator.shape(for: difficulty)
        return VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            Label("\(difficulty.displayName) · \(shape.islands) islands",
                  systemImage: difficulty.icon)
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: CGFloat.Compass.sm)],
                      spacing: CGFloat.Compass.sm) {
                ForEach(1...Self.perDifficulty, id: \.self) { index in
                    card(difficulty, index: index)
                }
            }
        }
    }

    private func card(_ difficulty: HWDifficulty, index: Int) -> some View {
        let id = "\(difficulty.rawValue)-\(index)"
        let isSolved = solved.contains(id)
        return Button {
            start(difficulty, index: index)
        } label: {
            VStack(spacing: 2) {
                Image(systemName: isSolved ? "checkmark.circle.fill" : "circle.dotted")
                    .font(.system(size: 18))
                    .foregroundStyle(isSolved ? Color.Compass.statusSuccess
                                              : Color.Compass.textTertiary)
                Text("\(index)")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textPrimary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, CGFloat.Compass.sm)
            .background(
                RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                    .fill(Color.Compass.surfaceElevated)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(difficulty.displayName) puzzle \(index)"
                            + (isSolved ? ", solved" : ""))
    }
}
