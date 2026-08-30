//
//  SokobanView.swift
//  SwiftUI2048
//
//  Sokoban — choosing a warehouse.
//

import SwiftUI

struct SokobanView: View {

    @State private var game: SKGameLogic?
    @State private var solved = SKGameLogic.solvedIDs

    var body: some View {
        Group {
            if let game {
                SKBoardView(game: game, onExit: {
                    solved = SKGameLogic.solvedIDs
                    self.game = nil
                }, onNext: next(after: game))
            } else {
                picker
            }
        }
        .background(Color.Compass.surfacePrimary)
        .navigationTitle("Warehouse")
        .inlineNavigationTitle()
    }

    /// The next level in the same difficulty. Sokoban levels are a progression
    /// rather than a pile, so carrying straight on is nearly always the wanted
    /// move once a warehouse is cleared.
    private func next(after game: SKGameLogic) -> (() -> Void)? {
        let siblings = SKCatalog.shared.levels(game.level.difficulty)
        guard let index = siblings.firstIndex(where: { $0.id == game.level.id }),
              index + 1 < siblings.count else { return nil }
        let following = siblings[index + 1]
        return {
            solved = SKGameLogic.solvedIDs
            game.load(following)
        }
    }

    private var picker: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CGFloat.Compass.xl) {
                header
                ForEach(SKDifficulty.allCases) { difficulty in
                    section(difficulty)
                }
            }
            .padding(CGFloat.Compass.base)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            Text("Push, never pull")
                .font(.Compass.heroTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text("Get every crate onto a marked square. You can only push, only "
                 + "one crate at a time, and never pull — so a crate shoved into "
                 + "a corner stays there. Undo as often as you like.")
                .font(.Compass.body)
                .foregroundStyle(Color.Compass.textSecondary)

            Label("\(solved.count) of \(SKCatalog.shared.levels.count) cleared",
                  systemImage: "shippingbox.fill")
                .font(.Compass.caption)
                .foregroundStyle(Color.Compass.textTertiary)
        }
    }

    private func section(_ difficulty: SKDifficulty) -> some View {
        let levels = SKCatalog.shared.levels(difficulty)
        return VStack(alignment: .leading, spacing: CGFloat.Compass.sm) {
            Label(difficulty.displayName, systemImage: difficulty.icon)
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: CGFloat.Compass.sm)],
                      spacing: CGFloat.Compass.sm) {
                ForEach(levels) { level in
                    card(level)
                }
            }
        }
    }

    private func card(_ level: SKLevel) -> some View {
        let isSolved = solved.contains(level.id)
        let best = SKGameLogic.bestPushes(for: level.id)
        return Button {
            game = SKGameLogic(level: level)
        } label: {
            HStack(spacing: CGFloat.Compass.md) {
                Image(systemName: isSolved ? "checkmark.circle.fill" : "shippingbox")
                    .font(.system(size: 20))
                    .foregroundStyle(isSolved ? Color.Compass.statusSuccess
                                              : Color.Compass.textTertiary)
                VStack(alignment: .leading, spacing: 1) {
                    Text(level.name)
                        .font(.Compass.cardSubtitle)
                        .foregroundStyle(Color.Compass.textPrimary)
                    Text(best.map { "\(level.crateCount) crates · best \($0)" }
                         ?? "\(level.crateCount) crates")
                        .font(.Compass.label)
                        .foregroundStyle(Color.Compass.textSecondary)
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
        .accessibilityLabel("\(level.name), \(level.crateCount) crates"
                            + (isSolved ? ", cleared" : "")
                            + (best.map { ", best \($0) pushes" } ?? ""))
    }
}
