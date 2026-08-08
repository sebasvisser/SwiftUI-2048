//
//  ISOProjection.swift
//  SwiftUI2048
//
//  The isometric projection, lifted exactly from the Vesper and Nocturne
//  prototypes so the SwiftUI port lands on the same pixels rather than
//  something that merely looks similar.
//
//      px = (x - y) · 27          · scale + originX
//      py = ((x + y) · 13.5 - z · 21) · scale + originY + bob
//
//  The offsets are added *after* the scale multiply: they are screen-space and
//  do not zoom. `bob` is the slow breathing of the whole scene.
//

import CoreGraphics
import Foundation

struct ISOProjection: Equatable, Sendable {

    /// Half-width and half-height of a tile diamond, and the height of one
    /// elevation step. A unit top face is therefore 54 × 27 points at scale 1 —
    /// a true 2:1 isometric — and one storey is 21.
    static let tileW: Double = 27
    static let tileH: Double = 13.5
    static let zH: Double = 21

    var scale: Double = 1
    var origin: CGPoint = .zero
    var bob: Double = 0

    func point(_ x: Double, _ y: Double, _ z: Double) -> CGPoint {
        CGPoint(
            x: (x - y) * ISOProjection.tileW * scale + origin.x,
            y: ((x + y) * ISOProjection.tileH - z * ISOProjection.zH) * scale + origin.y + bob
        )
    }

    /// The four corners of a tile's top face, in the order the prototypes use:
    /// north, east, south, west — clockwise on screen.
    func corners(_ x: Int, _ y: Int, _ z: Double) -> (n: CGPoint, e: CGPoint, s: CGPoint, w: CGPoint) {
        let fx = Double(x), fy = Double(y)
        return (point(fx, fy, z),
                point(fx + 1, fy, z),
                point(fx + 1, fy + 1, z),
                point(fx, fy + 1, z))
    }

    // MARK: - Fitting

    /// Frames the whole map, the way Vesper frames a chapter.
    ///
    /// Deliberately not a following camera: showing the entire map at once is
    /// what makes it read as a single composed object rather than as a surface
    /// being scrolled over, and that reading is the whole point of this style.
    static func fitting(width: Int, height: Int, plinth: Double,
                        in size: CGSize, padFraction: Double = 0.12,
                        maxScale: Double = 2.4) -> ISOProjection {
        guard size.width > 0, size.height > 0, width > 0, height > 0 else {
            return ISOProjection()
        }

        // Measure the bounding box at scale 1. Unlike the prototype, the east
        // and west tips are sampled, so nothing is clipped on a wide map.
        let w = Double(width), h = Double(height)
        let top = -ISOProjection.zH * ISOScene.blockHeight
        let candidates: [(Double, Double, Double)] = [
            (0, 0, 0), (w, 0, 0), (w, h, 0), (0, h, 0),          // the four tips
            (0, 0, -plinth), (w, h, -plinth),                     // the plinth base
            (0, 0, top / ISOProjection.zH), (w, h, top / ISOProjection.zH),
        ]

        var minX = Double.greatestFiniteMagnitude, maxX = -Double.greatestFiniteMagnitude
        var minY = Double.greatestFiniteMagnitude, maxY = -Double.greatestFiniteMagnitude
        for (x, y, z) in candidates {
            let sx = (x - y) * tileW
            let sy = (x + y) * tileH - z * zH
            minX = min(minX, sx); maxX = max(maxX, sx)
            minY = min(minY, sy); maxY = max(maxY, sy)
        }

        let pad = min(size.width, size.height) * padFraction
        let spanX = max(1, maxX - minX), spanY = max(1, maxY - minY)
        let scale = min((size.width - pad * 2) / spanX,
                        (size.height - pad * 2) / spanY,
                        maxScale)

        return ISOProjection(
            scale: scale,
            origin: CGPoint(x: size.width / 2 - (minX + maxX) / 2 * scale,
                            y: size.height / 2 - (minY + maxY) / 2 * scale),
            bob: 0
        )
    }
}
