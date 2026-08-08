//
//  PKSaveStore.swift
//  SwiftUI2048
//
//  Thalassa — the save file.
//
//  Writes atomically, so a crash mid-write leaves the previous save intact
//  rather than a truncated one. A run here is a couple of hours; losing it to a
//  half-written file is not acceptable.
//

import Foundation

struct PKSaveStore {

    private let directory: URL
    private let filename = "thalassa_save.json"

    init(directory: URL? = nil) {
        if let directory {
            self.directory = directory
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory,
                                                in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.directory = base.appendingPathComponent("Thalassa", isDirectory: true)
        }
    }

    private var url: URL { directory.appendingPathComponent(filename) }

    var hasSave: Bool { FileManager.default.fileExists(atPath: url.path) }

    func load() -> PKSaveState? {
        guard let data = try? Data(contentsOf: url),
              let state = try? JSONDecoder().decode(PKSaveState.self, from: data)
        else { return nil }

        // A save from an older shape is discarded rather than guessed at: a
        // half-migrated run is worse than starting again.
        guard state.version == PKSaveState.currentVersion else { return nil }
        return state
    }

    @discardableResult
    func save(_ state: PKSaveState) -> Bool {
        do {
            try FileManager.default.createDirectory(at: directory,
                                                    withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(state)
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    func clear() {
        try? FileManager.default.removeItem(at: url)
    }
}
