//
//  DataWarsSaveStore.swift
//  SwiftUI2048
//
//  Data Wars — the save file.
//
//  A run is thirty in-game days, which is a long sitting to lose because you
//  answered the door. The game held all of it in memory and wrote only a high
//  score at the end, so navigating back to the library — which throws away the
//  view's `@State` — threw away the run with it.
//
//  Written atomically, so being killed mid-write leaves the previous save whole
//  rather than a truncated one. Salt and Rust and Thalassa both do this; Data
//  Wars was the outlier.
//

import Foundation

/// One run, as it is written to disk. Only what a run actually needs: the
/// transient states — a market event on screen, an auditor mid-encounter — are
/// deliberately not kept, and a restored run resumes on the same day with the
/// board clear.
struct DataWarsSave: Codable, Equatable {
    /// Bumped when the shape changes, so an old save is discarded rather than
    /// decoded into something that only half fits.
    static let currentVersion = 1

    var version: Int = DataWarsSave.currentVersion
    var day: Int
    var cash: Int
    var debt: Int
    var bank: Int
    var health: Int
    var storageCapacity: Int
    var encryptionLevel: Int
    var currentLocation: Location
    var inventory: [DataAsset: Int]
    var currentPrices: [DataAsset: Int]
}

struct DataWarsSaveStore {

    private let directory: URL
    private let filename = "data_wars_save.json"

    init(directory: URL? = nil) {
        if let directory {
            self.directory = directory
        } else {
            let base = FileManager.default.urls(for: .applicationSupportDirectory,
                                                in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            self.directory = base.appendingPathComponent("DataWars", isDirectory: true)
        }
    }

    private var url: URL { directory.appendingPathComponent(filename) }

    var hasSave: Bool { FileManager.default.fileExists(atPath: url.path) }

    func load() -> DataWarsSave? {
        guard let data = try? Data(contentsOf: url),
              let save = try? JSONDecoder().decode(DataWarsSave.self, from: data)
        else { return nil }
        // A save from an older shape is dropped rather than guessed at.
        guard save.version == DataWarsSave.currentVersion else { return nil }
        return save
    }

    func write(_ save: DataWarsSave) {
        do {
            try FileManager.default.createDirectory(at: directory,
                                                    withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(save)
            // `.atomic` so a kill mid-write cannot leave half a run behind.
            try data.write(to: url, options: .atomic)
        } catch {
            // A run that cannot be written is a disappointment, never a crash.
            assertionFailure("Data Wars save failed: \(error)")
        }
    }

    func clear() {
        try? FileManager.default.removeItem(at: url)
    }
}
