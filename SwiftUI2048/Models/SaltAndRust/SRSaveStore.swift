//
//  SRSaveStore.swift
//  SwiftUI2048
//
//  Salt and Rust — persistence. A long run is the player's investment, so
//  writes are atomic and a save whose schema we no longer understand is
//  refused rather than partially trusted.
//

import Foundation

struct SRSaveStore {

    /// `empty` rather than `none`, so it can never be confused with
    /// `Optional.none` at a call site.
    enum LoadResult: Equatable {
        case empty
        case loaded(SRSaveState)
        case incompatible
        case corrupt
    }

    private let fileURL: URL
    private let fileManager: FileManager

    /// Defaults to Application Support; tests inject a temporary directory.
    init(directory: URL? = nil, fileManager: FileManager = .default) {
        self.fileManager = fileManager
        let base: URL
        if let directory = directory {
            base = directory
        } else {
            let support = (try? fileManager.url(for: .applicationSupportDirectory,
                                                in: .userDomainMask,
                                                appropriateFor: nil,
                                                create: true))
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            base = support.appendingPathComponent("SaltAndRust", isDirectory: true)
        }
        self.fileURL = base.appendingPathComponent("save.json")
    }

    var hasSave: Bool {
        fileManager.fileExists(atPath: fileURL.path)
    }

    func save(_ state: SRSaveState) {
        let directory = fileURL.deletingLastPathComponent()
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(state) else { return }

        // Atomic: a crash mid-write must not leave a half-written save.
        try? data.write(to: fileURL, options: .atomic)
    }

    func load() -> LoadResult {
        guard fileManager.fileExists(atPath: fileURL.path) else { return .empty }
        guard let data = try? Data(contentsOf: fileURL) else { return .corrupt }
        guard let state = try? JSONDecoder().decode(SRSaveState.self, from: data) else {
            return .corrupt
        }
        guard state.version == SRSaveState.currentVersion else { return .incompatible }
        return .loaded(state)
    }

    func delete() {
        try? fileManager.removeItem(at: fileURL)
    }
}
