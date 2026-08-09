//
//  SRDialogueView.swift
//  SwiftUI2048
//
//  Salt and Rust — conversation. Locked options stay on screen with their
//  requirement showing: seeing the door another character could have opened
//  is content, and it is what makes a second run appealing.
//

import SwiftUI

struct SRDialogueView: View {

    let game: SRGameLogic
    /// One character is voiced. Where a recording exists it plays as the line
    /// appears; where it does not, nothing changes.
    @State private var voice = SRVoice()

    var body: some View {
        ZStack {
            Color.Compass.surfacePrimary.opacity(0.96)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                if let speaker = game.currentSpeaker {
                    speakerHeader(speaker)
                }

                ScrollView {
                    VStack(alignment: .leading, spacing: .Compass.lg) {
                        if let line = game.currentLine {
                            Text(line.text)
                                .font(.Compass.body)
                                .foregroundStyle(Color.Compass.textPrimary)
                                .lineSpacing(5)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        VStack(spacing: .Compass.sm) {
                            ForEach(game.presentedOptions) { presented in
                                optionRow(presented)
                            }
                        }

                        if game.presentedOptions.isEmpty {
                            Button {
                                game.closeConversation()
                            } label: {
                                optionLabel("End the conversation", locked: false, requirement: nil)
                            }
                            .buttonStyle(.plain)
                        }

                        Spacer(minLength: .Compass.xl)
                    }
                    .padding(.Compass.lg)
                }
            }
        }
        // Speak the line as it arrives, and again whenever the player moves to
        // a new one. Interrupting rather than queueing: they have moved on.
        .onChange(of: clipID) { _, _ in speakCurrentLine() }
        .onAppear { speakCurrentLine() }
        .onDisappear { voice.stop() }
    }

    /// A stable identity for the line on screen, so the change handler fires
    /// once per line rather than on every redraw.
    private var clipID: String {
        guard let clip = game.currentClip else { return "" }
        return "\(clip.dialogue)_\(clip.line)"
    }

    private func speakCurrentLine() {
        guard let clip = game.currentClip else { return }
        voice.speak(dialogue: clip.dialogue, line: clip.line)
    }

    /// Whether this conversation has any recordings at all.
    private var hasAnyVoice: Bool {
        guard let clip = game.currentClip else { return false }
        return SRVoice.hasClip(dialogue: clip.dialogue, line: clip.line)
    }

    private func speakerHeader(_ npc: SRNPC) -> some View {
        HStack(spacing: .Compass.md) {
            Image(systemName: npc.icon)
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.terracotta)

            Text(npc.name)
                .font(.Compass.cardTitle)
                .foregroundStyle(Color.Compass.textPrimary)

            Spacer()

            // Only offered where this character actually has recordings, so the
            // control never promises audio that does not exist.
            if hasAnyVoice {
                Button {
                    voice.isEnabled.toggle()
                    if voice.isEnabled { speakCurrentLine() }
                } label: {
                    Image(systemName: voice.isEnabled
                          ? (voice.isSpeaking ? "waveform" : "speaker.wave.2")
                          : "speaker.slash")
                        .font(.Compass.captionStrong)
                        .foregroundStyle(voice.isEnabled ? Color.Compass.interactivePrimary
                                                         : Color.Compass.textTertiary)
                        .contentTransition(.symbolEffect(.replace))
                }
                .accessibilityLabel(voice.isEnabled ? "Turn the voice off" : "Turn the voice on")
                .accessibilityValue(voice.isSpeaking ? "Speaking" : "Silent")
            }

            Button {
                game.closeConversation()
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

    private func optionRow(_ presented: SRGameLogic.PresentedOption) -> some View {
        Button {
            game.choose(presented)
        } label: {
            optionLabel(presented.text,
                        locked: !presented.isAvailable,
                        requirement: presented.requirementLabel)
        }
        .buttonStyle(.plain)
        .disabled(!presented.isAvailable)
    }

    private func optionLabel(_ text: String, locked: Bool, requirement: String?) -> some View {
        HStack(alignment: .top, spacing: .Compass.sm) {
            Image(systemName: locked ? "lock" : "chevron.right")
                .font(.Compass.caption)
                .foregroundStyle(locked
                                 ? Color.Compass.textDisabled
                                 : Color.Compass.interactivePrimary)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: .Compass.xxs) {
                Text(text)
                    .font(.Compass.bodySmall)
                    .foregroundStyle(locked
                                     ? Color.Compass.textDisabled
                                     : Color.Compass.textPrimary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)

                if let requirement = requirement {
                    Text(requirement)
                        .font(.Compass.tag)
                        .tracking(0.8)
                        .foregroundStyle(Color.Compass.statusWarning)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.Compass.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .fill(locked
                      ? Color.Compass.surfaceSecondary.opacity(0.5)
                      : Color.Compass.surfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: .CompassRadius.md)
                .stroke(Color.Compass.borderSubtle, lineWidth: locked ? 1 : 0)
        )
    }
}
