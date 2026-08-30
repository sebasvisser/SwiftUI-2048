//
//  SRVoice.swift
//  SwiftUI2048
//
//  Salt and Rust — spoken dialogue.
//
//  The clips are generated at build time by Tools/voice/generate_voice.py and
//  bundled as MP3s. Nothing here touches the network: the app only ever plays a
//  file that is already in the bundle, which is the same arrangement the
//  Romanian course tooling uses and for the same reason.
//
//  Only quoted speech is voiced. The narration around it — "She is coiling a
//  line and does not stop" — stays on the page, because she is not the one
//  describing her own hands.
//

import AVFoundation
import Foundation
import Observation

@Observable
final class SRVoice {

    /// On by default, and audible when it is on.
    ///
    /// This used to run the session as `ambient`, on the reasoning that the
    /// hardware mute switch should decide. That reasoning was wrong in practice:
    /// most phones live on silent, so the voice was inaudible for most players
    /// while every part of the machinery reported success. A feature nobody can
    /// hear is not a considerate default, it is a broken one.
    ///
    /// It is `playback` now, which the silent switch does not touch — the same
    /// category an audiobook uses, and appropriate because the player has opted
    /// in through a visible control they can opt straight back out of.
    var isEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isEnabled, forKey: SRVoice.enabledKey)
            if !isEnabled { stop() }
        }
    }

    private(set) var isSpeaking = false
    /// The clip currently playing, so a view can show which line is being read.
    private(set) var speakingClip: String?

    private var player: AVAudioPlayer?
    private var delegate: PlaybackDelegate?

    private static let enabledKey = "SaltAndRustVoiceEnabled"

    init() {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: SRVoice.enabledKey) == nil {
            defaults.set(true, forKey: SRVoice.enabledKey)
        }
        self.isEnabled = defaults.bool(forKey: SRVoice.enabledKey)
    }

    /// Whether a line has a recording at all. Most do not — one character is
    /// voiced — so the UI must not promise audio it cannot deliver.
    static func hasClip(dialogue: String, line: String) -> Bool {
        url(dialogue: dialogue, line: line) != nil
    }

    private static func url(dialogue: String, line: String) -> URL? {
        // Clips are laid out by speaker, but a line already knows its dialogue
        // and the dialogue is per-character, so the file name alone is unique.
        SRArtCatalog.bundle.url(forResource: "\(dialogue)_\(line)",
                                withExtension: "mp3",
                                subdirectory: "Voice/mira")
    }

    /// Speaks a line, replacing anything already playing.
    ///
    /// Interrupting rather than queueing is deliberate: the player has moved on,
    /// and hearing the previous answer over the new question is worse than
    /// hearing nothing.
    func speak(dialogue: String, line: String) {
        guard isEnabled, let url = SRVoice.url(dialogue: dialogue, line: line) else { return }
        stop()

        do {
            #if canImport(UIKit)
            // `playback` so the silent switch does not swallow it, `spokenAudio`
            // because that is what this is, and `duckOthers` so whatever the
            // player had on drops under her rather than fighting her.
            try AVAudioSession.sharedInstance().setCategory(.playback,
                                                            mode: .spokenAudio,
                                                            options: [.duckOthers])
            try AVAudioSession.sharedInstance().setActive(true)
            #endif

            let made = try AVAudioPlayer(contentsOf: url)
            let finish = PlaybackDelegate { [weak self] in
                self?.isSpeaking = false
                self?.speakingClip = nil
            }
            made.delegate = finish
            made.prepareToPlay()
            made.play()

            player = made
            delegate = finish
            isSpeaking = true
            speakingClip = "\(dialogue)_\(line)"
        } catch {
            // A missing or unplayable clip is never worth interrupting a game
            // for; the line is on screen either way.
            isSpeaking = false
            speakingClip = nil
        }
    }

    func stop() {
        player?.stop()
        player = nil
        delegate = nil
        isSpeaking = false
        speakingClip = nil
        #if canImport(UIKit)
        // Hand the session back so anything we ducked comes straight up again.
        try? AVAudioSession.sharedInstance().setActive(false,
                                                       options: [.notifyOthersOnDeactivation])
        #endif
    }
}

/// AVAudioPlayer's delegate is not weakly held by us, so it lives here.
private final class PlaybackDelegate: NSObject, AVAudioPlayerDelegate {
    private let onFinish: () -> Void

    init(onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
    }

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        onFinish()
    }
}
