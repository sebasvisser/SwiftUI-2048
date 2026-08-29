//
//  PuzzleSolvedOverlay.swift
//  SwiftUI2048
//
//  What every puzzle game shows when you finish one.
//
//  This exists because the four of them had drifted apart: two offered a way
//  onward and two did not, and of the two that did, one generated a random
//  puzzle and the other replayed the level you had just finished. Finishing a
//  puzzle should do the same thing in all of them, so it is one view rather than
//  four that merely resemble each other.
//
//  The two actions are deliberately unequal. Carrying on is what a player almost
//  always wants next, so it is the large gold one; going back to the list is the
//  smaller quiet one beside it. Where there is no next puzzle — the end of a set
//  — the list button takes over the prominent role rather than leaving a gap.
//

import SwiftUI

struct PuzzleSolvedOverlay<Emblem: View>: View {

    /// The heading: "All joined", "Every crate home".
    let title: String
    /// One line under it — how many hints were taken, how many pushes it cost.
    let detail: String
    /// What the list is called in this game: "Puzzles", "Levels".
    let overviewTitle: String
    let onOverview: () -> Void
    /// Nil at the end of a set, which is what makes the button disappear.
    let onNext: (() -> Void)?

    @ViewBuilder var emblem: Emblem

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(title: String,
         detail: String,
         overviewTitle: String = "Puzzles",
         onOverview: @escaping () -> Void,
         onNext: (() -> Void)? = nil,
         @ViewBuilder emblem: () -> Emblem) {
        self.title = title
        self.detail = detail
        self.overviewTitle = overviewTitle
        self.onOverview = onOverview
        self.onNext = onNext
        self.emblem = emblem()
    }

    var body: some View {
        ZStack {
            Color.Compass.navyDeep.opacity(0.85).ignoresSafeArea()

            VStack(spacing: CGFloat.Compass.base) {
                emblem

                Text(title)
                    .font(.Compass.heroTitle)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)

                Text(detail)
                    .font(.Compass.body)
                    .foregroundStyle(Color.Compass.skyPale)
                    .multilineTextAlignment(.center)

                HStack(spacing: CGFloat.Compass.md) {
                    Button(action: onOverview) {
                        Text(overviewTitle)
                            .font(onNext == nil ? .Compass.cardTitle : .Compass.captionStrong)
                            .foregroundStyle(onNext == nil ? Color.Compass.textOnGold
                                                           : Color.Compass.textPrimary)
                            .padding(.horizontal, onNext == nil ? CGFloat.Compass.xxl
                                                                : CGFloat.Compass.lg)
                            .padding(.vertical, CGFloat.Compass.md)
                            .background(
                                Capsule().fill(onNext == nil ? Color.Compass.gold
                                                             : Color.Compass.surfaceElevated)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Back to the \(overviewTitle.lowercased())")

                    if let onNext {
                        Button(action: onNext) {
                            Text("Next")
                                .font(.Compass.cardTitle)
                                .foregroundStyle(Color.Compass.textOnGold)
                                .padding(.horizontal, CGFloat.Compass.xxl)
                                .padding(.vertical, CGFloat.Compass.md)
                                .background(Capsule().fill(Color.Compass.gold))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Next puzzle")
                    }
                }
            }
            .padding(CGFloat.Compass.xxl)
        }
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.96)))
    }
}

// MARK: - Emblems

/// The default emblem: the game's own glyph, large and gold.
struct PuzzleSolvedGlyph: View {
    let systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 46))
            .foregroundStyle(Color.Compass.gold)
            .accessibilityHidden(true)
    }
}
