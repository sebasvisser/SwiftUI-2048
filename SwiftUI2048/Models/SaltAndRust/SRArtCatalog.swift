//
//  SRArtCatalog.swift
//  SwiftUI2048
//
//  Salt and Rust — resolves the `art` names in the content JSON to bundled images.
//
//  The art ships as a folder reference under Resources/Art rather than as asset
//  catalog entries, which is what lets a few hundred files land in the bundle
//  without a project-file edit each. Categories map to subdirectories.
//
//  Every lookup can fail and that is by design: a name with no file behind it
//  returns nil and the view falls back to the SF Symbol it drew before any art
//  existed. Adding art is therefore never able to break the game.
//

import Foundation
import SwiftUI

enum SRArtCategory: String {
    case locations
    case portraits
    case items
    case enemies

    /// Painterly full-bleed art is JPEG (no alpha, a tenth the size); anything
    /// that has to sit on a varied background keeps its alpha and stays PNG.
    var extensions: [String] {
        switch self {
        case .locations, .portraits: return ["jpg", "png"]
        case .items, .enemies:       return ["png", "jpg"]
        }
    }
}

/// Marker whose only job is to name the bundle this file was compiled into.
private final class SRArtBundleMarker {}

enum SRArtCatalog {

    /// In the app this resolves to the app bundle; under test it resolves to the
    /// test bundle. Hardcoding `.main` would work in the app and silently find
    /// nothing in tests, which is exactly the kind of gap this catalog exists to
    /// avoid.
    static let bundle = Bundle(for: SRArtBundleMarker.self)

    private static let root = "Art"
    private static let cache = NSCache<NSString, PlatformImage>()
    /// Names already looked up and found missing. Without this, a game with no
    /// art bundled hits the file system on every single view update.
    private static let missing = MissingSet()

    static func image(_ name: String?, in category: SRArtCategory) -> Image? {
        guard let name, !name.isEmpty else { return nil }
        let key = "\(category.rawValue)/\(name)" as NSString

        if let cached = cache.object(forKey: key) {
            return Image(platformImage: cached)
        }
        if missing.contains(key as String) { return nil }

        for ext in category.extensions {
            guard let url = bundle.url(forResource: name,
                                       withExtension: ext,
                                       subdirectory: "\(root)/\(category.rawValue)"),
                  let data = try? Data(contentsOf: url),
                  let loaded = PlatformImage(data: data)
            else { continue }

            cache.setObject(loaded, forKey: key)
            return Image(platformImage: loaded)
        }

        missing.insert(key as String)
        return nil
    }

    /// Frees the decoded images when the player leaves the game. The location
    /// art is the heaviest thing this app holds; there is no reason to keep it
    /// resident while somebody plays Wordle.
    static func flush() {
        cache.removeAllObjects()
    }
}

// MARK: - Missing-name memo

/// A tiny lock-guarded set. `NSCache` is already thread-safe; this is not, and
/// SwiftUI will read it from more than one place.
private final class MissingSet: @unchecked Sendable {
    private var names: Set<String> = []
    private let lock = NSLock()

    func contains(_ name: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        return names.contains(name)
    }

    func insert(_ name: String) {
        lock.lock(); defer { lock.unlock() }
        names.insert(name)
    }
}

// MARK: - Platform image

#if canImport(UIKit)
import UIKit
typealias PlatformImage = UIImage
#elseif canImport(AppKit)
import AppKit
typealias PlatformImage = NSImage
#endif

extension Image {
    init(platformImage: PlatformImage) {
        #if canImport(UIKit)
        self.init(uiImage: platformImage)
        #else
        self.init(nsImage: platformImage)
        #endif
    }
}
