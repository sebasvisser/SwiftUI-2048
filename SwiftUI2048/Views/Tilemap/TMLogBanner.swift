//
//  TMLogBanner.swift
//  SwiftUI2048
//
//  The world's murmur, shared by Sunstone and Thalassa.
//
//  Fallout's message log earns its permanence with a dedicated screen region;
//  an overlay does not get that luxury. So this banner behaves like speech:
//  it appears when something is said, stays long enough to be read, and then
//  leaves the view alone. New lines restart the clock. It never intercepts
//  a touch — it is commentary, not interface.
//

import SwiftUI

struct TMLogBanner: View {

    /// The lines to show, oldest first. Callers pass the trimmed tail of
    /// their log — two or three lines, never the transcript.
    let lines: [String]

    /// How long the banner outlives its newest line.
    static let dwell: Duration = .seconds(6)

    @State private var visible = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if visible, !lines.isEmpty {
                VStack(alignment: .leading, spacing: .Compass.xxs) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { index, line in
                        Text(line)
                            .font(.Compass.caption)
                            .foregroundStyle(Color.Compass.textPrimary
                                .opacity(index == lines.count - 1 ? 1 : 0.55))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.Compass.sm)
                .background(Color.Compass.surfaceElevated.opacity(0.92),
                            in: RoundedRectangle(cornerRadius: .CompassRadius.md))
                .overlay(RoundedRectangle(cornerRadius: .CompassRadius.md)
                    .stroke(Color.Compass.borderSubtle, lineWidth: 1))
                .padding(.horizontal, .Compass.md)
                .padding(.top, .Compass.sm)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Log: \(lines.joined(separator: ". "))")
                .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .allowsHitTesting(false)
        .animation(reduceMotion ? nil : .Compass.snappy, value: visible)
        // One structured task per change of content: show, dwell, fade. A new
        // line cancels the old task, so the clock always restarts from the
        // latest thing said. No Timer, nothing retained.
        .task(id: lines) {
            guard !lines.isEmpty else {
                visible = false
                return
            }
            visible = true
            try? await Task.sleep(for: TMLogBanner.dwell)
            guard !Task.isCancelled else { return }
            visible = false
        }
    }
}
