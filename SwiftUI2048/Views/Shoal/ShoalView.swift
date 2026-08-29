//
//  ShoalView.swift
//  SwiftUI2048
//
//  Shoal — choosing a level.
//

import SwiftUI

struct ShoalView: View {

    @State private var game: SLGameLogic?
    @State private var cleared = SLGameLogic.clearedIDs

    var body: some View {
        Group {
            if let game {
                SLBoardView(game: game, onExit: {
                    cleared = SLGameLogic.clearedIDs
                    self.game = nil
                }, onNext: next(after: game))
            } else {
                picker
            }
        }
        .background(Color.Compass.surfacePrimary)
        .navigationTitle("Shoal")
        .inlineNavigationTitle()
    }

    /// The next level in order — Shoal is a progression, so carrying straight on
    /// is nearly always what is wanted.
    private func next(after game: SLGameLogic) -> (() -> Void)? {
        let levels = SLCatalog.shared.levels
        guard let index = levels.firstIndex(where: { $0.id == game.level.id }),
              index + 1 < levels.count else { return nil }
        let following = levels[index + 1]
        return {
            cleared = SLGameLogic.clearedIDs
            game.load(following)
        }
    }

    private var picker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CGFloat.Compass.lg) {
                header
                ForEach(SLCatalog.shared.levels) { level in
                    card(level)
                }
            }
            .padding(CGFloat.Compass.base)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            Text("Ring the shoal")
                .font(.Compass.heroTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text("Drag through touching fish of one kind to take them. Bring the "
                 + "chain back round onto itself and you take every fish of that "
                 + "kind on the board — which is why the long greedy chain is "
                 + "usually the wrong move.")
                .font(.Compass.body)
                .foregroundStyle(Color.Compass.textSecondary)

            Label("\(cleared.count) of \(SLCatalog.shared.levels.count) cleared",
                  systemImage: "fish.fill")
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textTertiary)
        }
    }

    private func card(_ level: SLLevel) -> some View {
        let isCleared = cleared.contains(level.id)
        return Button {
            game = SLGameLogic(level: level)
        } label: {
            HStack(spacing: CGFloat.Compass.md) {
                Image(systemName: isCleared ? "checkmark.circle.fill" : "circle.dotted")
                    .font(.system(size: 20))
                    .foregroundStyle(isCleared ? Color.Compass.statusSuccess
                                               : Color.Compass.textTertiary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(level.name)
                        .font(.Compass.cardSubtitle)
                        .foregroundStyle(Color.Compass.textPrimary)
                    Text(level.blurb)
                        .font(.Compass.label)
                        .foregroundStyle(Color.Compass.textSecondary)
                    HStack(spacing: CGFloat.Compass.sm) {
                        ForEach(level.goalKinds, id: \.kind) { goal in
                            HStack(spacing: 2) {
                                SLKindMark(kind: goal.kind)
                                    .frame(width: 12, height: 12)
                                Text("\(goal.count)")
                                    .font(.Compass.label)
                                    .foregroundStyle(Color.Compass.textTertiary)
                            }
                        }
                        Text("· \(level.moves) moves")
                            .font(.Compass.label)
                            .foregroundStyle(Color.Compass.textTertiary)
                    }
                }
                Spacer()
            }
            .padding(CGFloat.Compass.md)
            .background(
                RoundedRectangle(cornerRadius: CGFloat.CompassRadius.sm)
                    .fill(Color.Compass.surfaceElevated)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(level.name). \(level.blurb) "
                            + level.goalKinds.map { "\($0.count) \($0.kind.spoken)" }
                                .joined(separator: ", ")
                            + ", \(level.moves) moves"
                            + (isCleared ? ", cleared" : ""))
    }
}
