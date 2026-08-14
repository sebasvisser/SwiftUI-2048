//
//  TMAtlas.swift
//  SwiftUI2048
//
//  Tile and sprite images, sliced once and held as CGImages.
//
//  Two different things, deliberately kept apart:
//
//  - A **tileset** is a regular grid. Tile 7 is at a position you can compute,
//    so it needs no manifest at all — which means adding a tile to the sheet
//    never means regenerating a JSON file.
//  - A **sprite atlas** is packed and irregular, so it carries the frame
//    manifest that Tools/art_postprocess.py --pack writes alongside it.
//
//  Both slice up front rather than clipping at draw time: a Canvas redraw is on
//  the hot path and cropping sixty times a second is not.
//

import Foundation
import CoreGraphics
import SwiftUI

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// MARK: - Tileset

/// A grid of same-sized tiles, addressed by index. Index 0 is reserved for
/// "empty", so tile 1 is the first image on the sheet.
final class TMTileset {

    let tileSize: Int
    let columns: Int
    private var tiles: [CGImage?]

    /// A material that interlocks with what lies under it.
    ///
    /// Two materials meeting at a straight line is the loudest sign a tileset
    /// was assembled rather than drawn. So a material with an edge set is
    /// drawn in two passes: the tile beneath it first, then this material cut
    /// to the arrangement of its eight neighbours. There are 256 such
    /// arrangements and the forge draws all of them, which is why no map
    /// carries any edge data.
    struct EdgeSet {
        let tiles: [CGImage?]        // indexed by the neighbour mask, 0...255
        let beneath: Int
    }
    private var edges: [Int: EdgeSet] = [:]

    func edgeSet(for index: Int) -> EdgeSet? { edges[index] }

    /// Interchangeable twins of a ground tile, keyed by the base index.
    ///
    /// Golden Sun's ground provably does not repeat at any tile pitch: it
    /// scatters several near-identical variants of each surface. Stamping one
    /// grass tile everywhere is the classic homage failure, and the grid it
    /// produces is the thing the eye picks out first. Scattering is done here,
    /// from the tile's own coordinates, so no map changes and the same tile is
    /// the same every time it is drawn.
    private var variants: [Int: [Int]] = [:]

    /// Which image to use for a base tile at a given place on the map.
    func variant(of index: Int, x: Int, y: Int) -> Int {
        guard let twins = variants[index], !twins.isEmpty else { return index }
        // A cheap spatial hash. Deterministic, and uncorrelated enough between
        // neighbours that the scatter reads as natural rather than striped.
        var hash = UInt32(bitPattern: Int32(truncatingIfNeeded: x &* 73856093))
        hash ^= UInt32(bitPattern: Int32(truncatingIfNeeded: y &* 19349663))
        hash = hash &* 2654435761
        let choice = Int(hash >> 16) % (twins.count + 1)
        return choice == 0 ? index : twins[choice - 1]
    }

    /// Slices the sheet immediately; `nil` if the image is missing or unusable.
    init?(name: String, tileSize: Int = 32, bundle: Bundle = TMBundle.current) {
        guard let sheet = TMImageLoader.cgImage(named: name,
                                                subdirectory: "Art/tiles",
                                                bundle: bundle) else { return nil }
        guard tileSize > 0, sheet.width >= tileSize, sheet.height >= tileSize else { return nil }

        self.tileSize = tileSize
        self.columns = sheet.width / tileSize
        let rows = sheet.height / tileSize

        var sliced: [CGImage?] = [nil]      // index 0 is empty
        sliced.reserveCapacity(columns * rows + 1)
        for row in 0..<rows {
            for column in 0..<columns {
                let rect = CGRect(x: column * tileSize, y: row * tileSize,
                                  width: tileSize, height: tileSize)
                sliced.append(sheet.cropping(to: rect))
            }
        }
        self.tiles = sliced

        // The variant manifest sits beside the sheet and is optional: a
        // tileset without one simply never scatters.
        if let url = bundle.url(forResource: name, withExtension: "json",
                                subdirectory: "Art/tiles"),
           let data = try? Data(contentsOf: url),
           let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {

            if let table = root["variants"] as? [String: [Int]] {
                for (key, twins) in table {
                    if let base = Int(key) { variants[base] = twins }
                }
            }

            if let edgeTable = root["edges"] as? [String: [String: Any]] {
                for (key, entry) in edgeTable {
                    guard let base = Int(key),
                          let sheetName = entry["sheet"] as? String,
                          let beneath = entry["beneath"] as? Int,
                          let sheet = TMImageLoader.cgImage(named: sheetName,
                                                            subdirectory: "Art/tiles",
                                                            bundle: bundle)
                    else { continue }
                    // Sixteen by sixteen, addressed arithmetically by the mask.
                    var cut: [CGImage?] = []
                    cut.reserveCapacity(256)
                    for mask in 0..<256 {
                        let rect = CGRect(x: (mask % 16) * tileSize,
                                          y: (mask / 16) * tileSize,
                                          width: tileSize, height: tileSize)
                        cut.append(sheet.cropping(to: rect))
                    }
                    edges[base] = EdgeSet(tiles: cut, beneath: beneath)
                }
            }
        }
    }

    var count: Int { tiles.count }

    func tile(_ index: Int) -> CGImage? {
        guard index > 0, index < tiles.count else { return nil }
        return tiles[index]
    }
}

// MARK: - Sprite atlas

/// Named frames packed into one image, described by the manifest that
/// `art_postprocess.py --pack` emits.
final class TMSpriteAtlas {

    struct Manifest: Codable {
        struct Frame: Codable {
            let x: Int
            let y: Int
            let w: Int
            let h: Int
        }
        struct Cell: Codable {
            let w: Int
            let h: Int
        }
        let image: String
        let cell: Cell
        let frames: [String: Frame]
    }

    let cellSize: CGSize
    private var frames: [String: CGImage] = [:]

    init?(name: String, bundle: Bundle = TMBundle.current) {
        guard let manifestURL = bundle.url(forResource: name, withExtension: "json",
                                           subdirectory: "Art/atlases"),
              let data = try? Data(contentsOf: manifestURL),
              let manifest = try? JSONDecoder().decode(Manifest.self, from: data),
              let sheet = TMImageLoader.cgImage(named: name,
                                                subdirectory: "Art/atlases",
                                                bundle: bundle)
        else { return nil }

        self.cellSize = CGSize(width: manifest.cell.w, height: manifest.cell.h)
        for (frameName, frame) in manifest.frames {
            let rect = CGRect(x: frame.x, y: frame.y, width: frame.w, height: frame.h)
            if let cropped = sheet.cropping(to: rect) {
                frames[frameName] = cropped
            }
        }
        guard !frames.isEmpty else { return nil }
    }

    var names: [String] { Array(frames.keys) }

    func frame(_ name: String) -> CGImage? { frames[name] }

    /// A walk-cycle frame from a character sheet, whose frames are named
    /// `<who>_<direction>_<index>` — for example `player_down_1`.
    func walkFrame(_ who: String, facing: GridDirection, step: Int) -> CGImage? {
        let direction: String
        switch facing {
        case .down:  direction = "down"
        case .up:    direction = "up"
        case .left:  direction = "left"
        case .right: direction = "right"
        }
        return frames["\(who)_\(direction)_\(step)"] ?? frames["\(who)_\(direction)_0"]
    }
}

// MARK: - Image loading

enum TMImageLoader {

    static func cgImage(named name: String,
                        subdirectory: String,
                        bundle: Bundle = TMBundle.current) -> CGImage? {
        for ext in ["png", "jpg"] {
            guard let url = bundle.url(forResource: name, withExtension: ext,
                                       subdirectory: subdirectory),
                  let data = try? Data(contentsOf: url)
            else { continue }

            #if canImport(UIKit)
            if let image = UIImage(data: data)?.cgImage { return image }
            #elseif canImport(AppKit)
            if let image = NSImage(data: data)?
                .cgImage(forProposedRect: nil, context: nil, hints: nil) { return image }
            #endif
        }
        return nil
    }
}
