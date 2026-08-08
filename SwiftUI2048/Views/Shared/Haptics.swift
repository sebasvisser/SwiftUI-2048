//
//  Haptics.swift
//  SwiftUI2048
//
//  One place where the games ask for haptic feedback.
//
//  The feedback generators are UIKit-only, and the macOS target is native AppKit
//  rather than Catalyst, so calling them directly from a view is what broke that
//  target. Every game routes through here instead: on iOS it taps the Taptic
//  engine, everywhere else it does nothing.
//

import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

enum Haptics {

    enum Impact {
        case light
        case medium
        case heavy

        #if canImport(UIKit)
        var style: UIImpactFeedbackGenerator.FeedbackStyle {
            switch self {
            case .light:  return .light
            case .medium: return .medium
            case .heavy:  return .heavy
            }
        }
        #endif
    }

    enum Notification {
        case success
        case warning
        case error

        #if canImport(UIKit)
        var kind: UINotificationFeedbackGenerator.FeedbackType {
            switch self {
            case .success: return .success
            case .warning: return .warning
            case .error:   return .error
            }
        }
        #endif
    }

    /// A physical tap — a tile landing, a button committing.
    static func impact(_ impact: Impact) {
        #if canImport(UIKit)
        UIImpactFeedbackGenerator(style: impact.style).impactOccurred()
        #endif
    }

    /// An outcome — the word was right, the run is over.
    static func notify(_ notification: Notification) {
        #if canImport(UIKit)
        UINotificationFeedbackGenerator().notificationOccurred(notification.kind)
        #endif
    }
}
