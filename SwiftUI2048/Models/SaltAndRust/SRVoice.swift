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

    /// Off by default is the wrong choice for a feature you want noticed, and
    /// on by default is the wrong choice for a phone in a quiet room. The
    /// audio session is `ambient`, so the hardware mute switch decides — which
    /// is what a player expects from a game whose voice is not load-bearing.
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
            // `ambient` lets the mute switch win and does not stop the player's
            // own music. Voice here is flavour, not content.
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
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
