//
//  ISOPalette.swift
//  SwiftUI2048
//
//  The scene palettes, lifted verbatim from docs/art-bible.md §2, which in turn
//  lifted them from the Vesper and Nocturne prototype source.
//
//  A scene is a complete set and the sets are never mixed: a map picks one and
//  stays inside it. That is rule 2 of the art bible and it is the thing that
//  makes independently-built maps look like one game.
//
//  These are artwork colours, not UI colours. Compass still governs every
//  control, label and surface outside the game canvas; this governs what is
//  drawn inside it. Where they meet, Compass wins for chrome and the scene wins
//  inside the frame.
//

import SwiftUI

struct ISOPalette: Equatable, Sendable, Identifiable {

    let id: String
    let name: String

    /// The only gradient in the whole scene. Every surface is flat.
    let skyTop: Color
    let skyBottom: Color

    /// Ground top faces. `surfaceAlt` is the second tone of the floor checker.
    let surfaceTop: Color
    let surfaceAlt: Color

    /// The two vertical faces of every solid. Left catches more light.
    let leftFace: Color
    let rightFace: Color

    /// Shadow mass: cypresses, deep sides, anything that reads as absence.
    let deep: Color

    /// Used for exactly one thing per scene — the goal, the door, the thing the
    /// eye should go to. Never for decoration.
    let accent: Color

    /// The protagonist never changes colour; the world does. That is what keeps
    /// them findable against six different grounds.
    static let figure = Color(hex: "#FAF5EA")

    /// Enemies are a near-black mass in the scene's own hue, with two small warm
    /// eyes. Shapes of absence, not creatures with detail.
    let enemyMass: Color
    static let enemyEye = Color(hex: "#F7D9A0")

    /// Only the night sets draw stars.
    let starColour: Color?

    /// Water, where a scene has any.
    let waterNear: Color?
    let waterFar: Color?

    var hasStars: Bool { starColour != nil }
    var hasWater: Bool { waterNear != nil }
}

// MARK: - The sets

extension ISOPalette {

    static let dawn = ISOPalette(
        id: "dawn", name: "Dawn",
        skyTop: Color(hex: "#F6D8C3"), skyBottom: Color(hex: "#C39AC0"),
        surfaceTop: Color(hex: "#F2E0CD"), surfaceAlt: Color(hex: "#EED6BD"),
        leftFace: Color(hex: "#D98F74"), rightFace: Color(hex: "#B06A72"),
        deep: Color(hex: "#8D5570"), accent: Color(hex: "#4FB8A8"),
        enemyMass: Color(hex: "#5C4066"), starColour: nil,
        waterNear: nil, waterFar: nil)

    static let rose = ISOPalette(
        id: "rose", name: "Rose",
        skyTop: Color(hex: "#EFB7C0"), skyBottom: Color(hex: "#7D6B9E"),
        surfaceTop: Color(hex: "#F4DBD6"), surfaceAlt: Color(hex: "#EECCC9"),
        leftFace: Color(hex: "#D38BA0"), rightFace: Color(hex: "#A06A94"),
        deep: Color(hex: "#7B5484"), accent: Color(hex: "#F2C879"),
        enemyMass: Color(hex: "#5C4066"), starColour: nil,
        waterNear: nil, waterFar: nil)

    static let waterGarden = ISOPalette(
        id: "water_garden", name: "Water Garden",
        skyTop: Color(hex: "#9AD7CE"), skyBottom: Color(hex: "#31606E"),
        surfaceTop: Color(hex: "#E9F0E2"), surfaceAlt: Color(hex: "#DBE8D6"),
        leftFace: Color(hex: "#5F9E95"), rightFace: Color(hex: "#3F7A7C"),
        deep: Color(hex: "#2E5C63"), accent: Color(hex: "#F0A35E"),
        enemyMass: Color(hex: "#274B52"), starColour: nil,
        waterNear: Color(hex: "#3D8A86"), waterFar: Color(hex: "#2F6F74"))

    static let night = ISOPalette(
        id: "night", name: "Night",
        skyTop: Color(hex: "#2B2D5C"), skyBottom: Color(hex: "#0E1030"),
        surfaceTop: Color(hex: "#8B8FC4"), surfaceAlt: Color(hex: "#7D81B8"),
        leftFace: Color(hex: "#4A4E8C"), rightFace: Color(hex: "#343768"),
        deep: Color(hex: "#232451"), accent: Color(hex: "#F2C879"),
        enemyMass: Color(hex: "#1D1E44"), starColour: Color(hex: "#E8E6F5"),
        waterNear: nil, waterFar: nil)

    static let deepNight = ISOPalette(
        id: "deep_night", name: "Deep Night",
        skyTop: Color(hex: "#1B1638"), skyBottom: Color(hex: "#070613"),
        surfaceTop: Color(hex: "#6F6AA8"), surfaceAlt: Color(hex: "#635E9C"),
        leftFace: Color(hex: "#3A3670"), rightFace: Color(hex: "#2A2757"),
        deep: Color(hex: "#232451"), accent: Color(hex: "#C96FAE"),
        enemyMass: Color(hex: "#141031"), starColour: Color(hex: "#E8E6F5"),
        waterNear: nil, waterFar: nil)

    static let wardensHall = ISOPalette(
        id: "wardens_hall", name: "The Warden's Hall",
        skyTop: Color(hex: "#241233"), skyBottom: Color(hex: "#0A0512"),
        surfaceTop: Color(hex: "#7A6198"), surfaceAlt: Color(hex: "#6D568C"),
        leftFace: Color(hex: "#453061"), rightFace: Color(hex: "#33234C"),
        deep: Color(hex: "#232451"), accent: Color(hex: "#E2698A"),
        enemyMass: Color(hex: "#170C26"), starColour: Color(hex: "#E8E6F5"),
        waterNear: nil, waterFar: nil)

    static let all: [ISOPalette] = [dawn, rose, waterGarden, night, deepNight, wardensHall]

    /// Maps are art-directed by name in their JSON. An unknown name falls back
    /// to Dawn rather than failing — a wrong palette is a blemish, a crash is not.
    static func named(_ id: String?) -> ISOPalette {
        all.first { $0.id == id } ?? .dawn
    }
}
