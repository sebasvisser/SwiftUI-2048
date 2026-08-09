//
//  TMDialogueView.swift
//  SwiftUI2048
//
//  Conversation, shared by the tilemap games.
//
//  Follows the Salt and Rust dialogue screen, because that is the one part of
//  that game everyone agrees works: the line on top, the choices below, and a
//  locked choice stays visible with its reason showing — seeing the door you
//  cannot open yet is content.
//

import SwiftUI

struct TMDialogueView: View {

    let runner: TMDialogueRunner
    /// The host game's flags, read fresh each render so a flag set by the
    /// previous choice unlocks options in the same conversation.
    let flags: () -> Set<String>
    /// Resolves a speaker id to a display name and, optionally, a portrait.
    var speakerName: (String) -> String = { $0 }

    var body: some View {
        if let line = runner.line {
            ZStack {
                Color.Compass.surfacePrimary.opacity(0.96)
                    .ignoresSafeArea()

                VStack(alignment: .leading, spacing: 0) {
                    header(line)

                    ScrollView {
                        VStack(alignment: .leading, spacing: .Compass.lg) {
                            Text(line.text)
                                .font(.Compass.body)
                                .foregroundStyle(Color.Compass.textPrimary)
                                .lineSpacing(5)
                                .fixedSize(horizontal: false, vertical: true)

                            VStack(spacing: .Compass.sm) {
                                ForEach(runner.options(flags: flags())) { presented in
                                    optionRow(presented)
                                }

                                if runner.options(flags: flags()).isEmpty {
                                    Button {
                                        runner.end()
                                    } label: {
                                        optionLabel("Leave", locked: false, hint: nil)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            Spacer(minLength: .Compass.xl)
                        }
                        .padding(.Compass.lg)
                    }
                }
            }
        }
    }

    private func header(_ line: TMDialogueLine) -> some View {
        HStack(spacing: .Compass.md) {
            Text(line.speaker ?? runner.speakerName.map(speakerName) ?? "")
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Spacer()

            Button {
                runner.end()
            } label: {
                Image(systemName: "xmark")
                    .font(.Compass.captionStrong)
                    .foregroundStyle(Color.Compass.textTertiary)
            }
            .accessibilityLabel("Leave the conversation")
        }
        .padding(.horizontal, .Compass.lg)
        .padding(.vertical, .Compass.md)
        .background(Color.Compass.surfaceElevated)
    }

    private func optionRow(_ presented: TMDialogueRunner.PresentedOption) -> some View {
        Button {
            runner.choose(presented)
        } label: {
            optionLabel(presented.text, locked: !presented.isAvailable, hint: presented.hint)
        }
        .buttonStyle(.plain)
        .disabled(!presented.isAvailable)
        .accessibilityLabel(presented.text)
        .accessibilityHint(presented.hint ?? "")
        .accessibilityValue(presented.isAvailable ? "" : "Locked")
    }

    private func optionLabel(_ text: String, locked: Bool, hint: String?) -> some View {
        VStack(alignment: .leading, spacing: .Compass.xxs) {
            HStack(spacing: .Compass.sm) {
                // The lock is a glyph as well as a dimmed colour, per the
                // no-colour-alone rule.
                if locked {
                    Image(systemName: "lock.fill")
                        .font(.Compass.tag)
                        .foregroundStyle(Color.Compass.textTertiary)
                }
                Text(text)
                    .font(.Compass.bodySmall)
                    .foregroundStyle(locked ? Color.Compass.textDisabled : Color.Compass.textPrimary)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            if let hint {
                Text(hint)
                    .font(.Compass.caption)
                    .foregroundStyle(Color.Compass.textTertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.Compass.md)
        .background(Color.Compass.surfaceElevated,
                    in: RoundedRectangle(cornerRadius: .CompassRadius.sm))
        .overlay(RoundedRectangle(cornerRadius: .CompassRadius.sm)
            .stroke(Color.Compass.borderDefault, lineWidth: 1))
    }
}
