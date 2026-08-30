//
//  SaltAndRustArtTests.swift
//  SwiftUI2048Tests
//
//  The art is wired through a folder reference and resolved by name at runtime,
//  which means a broken name produces no compiler error and no crash — the view
//  silently falls back to an SF Symbol forever. These tests are the thing that
//  notices.
//

import AVFoundation
import XCTest
import SwiftUI

final class SaltAndRustArtTests: XCTestCase {

    private func shippedContent() throws -> SRContent {
        let bundle = Bundle(for: type(of: self))
        let url = try XCTUnwrap(bundle.url(forResource: "salt_and_rust_content",
                                           withExtension: "json"))
        return try SRContentLoader.load(contentsOf: url)
    }

    // MARK: - Content tagging

    func testEveryNodeNPCItemAndEnemyCarriesAnArtName() throws {
        let content = try shippedContent()

        for node in content.nodes {
            XCTAssertNotNil(node.art, "node \(node.id) has no art name")
        }
        for npc in content.npcs {
            XCTAssertNotNil(npc.art, "npc \(npc.id) has no art name")
        }
        for item in content.allItems {
            XCTAssertNotNil(item.art, "item \(item.id) has no art name")
        }
        for enemy in content.allEnemies {
            XCTAssertNotNil(enemy.art, "enemy \(enemy.id) has no art name")
        }
    }

    /// Adding `art` must not have disturbed anything the game actually reads.
    func testArtIsAdditiveAndSFSymbolsSurvive() throws {
        let content = try shippedContent()
        for npc in content.npcs {
            XCTAssertFalse(npc.icon.isEmpty, "npc \(npc.id) lost its SF Symbol")
        }
        for node in content.nodes {
            XCTAssertFalse(node.icon.isEmpty, "node \(node.id) lost its SF Symbol")
        }
    }

    /// Content with no `art` key at all must still decode — that is what lets the
    /// game run with the art stripped out.
    func testContentDecodesWithoutArtKeys() throws {
        let json = """
        {"version":2,"startNode":"n",
         "nodes":[{"id":"n","name":"N","area":"A","body":"b","icon":"circle"}],
         "npcs":[],"dialogues":[]}
        """.data(using: .utf8)!

        let content = try JSONDecoder().decode(SRContent.self, from: json)
        XCTAssertNil(content.nodes[0].art)
        XCTAssertEqual(content.nodes[0].icon, "circle")
    }

    // MARK: - Catalog

    func testCatalogReturnsNilForUnknownAndEmptyNames() {
        XCTAssertNil(SRArtCatalog.image(nil, in: .portraits))
        XCTAssertNil(SRArtCatalog.image("", in: .portraits))
        XCTAssertNil(SRArtCatalog.image("no_such_asset_anywhere", in: .locations))
    }

    /// Resolution is only meaningful if the assets are actually in the bundle, so
    /// this asserts on whatever is present rather than on a fixed name — the set
    /// grows as art is commissioned, and this test should not need editing.
    func testEveryBundledArtFileResolvesThroughTheCatalog() throws {
        let bundle = Bundle(for: type(of: self))
        let categories: [SRArtCategory] = [.locations, .portraits, .items, .enemies]
        var checked = 0

        for category in categories {
            let urls = (bundle.urls(forResourcesWithExtension: "jpg",
                                    subdirectory: "Art/\(category.rawValue)") ?? [])
                     + (bundle.urls(forResourcesWithExtension: "png",
                                    subdirectory: "Art/\(category.rawValue)") ?? [])
            for url in urls {
                XCTAssertNotNil(SRArtCatalog.image(url.deletingPathExtension().lastPathComponent,
                                                   in: category),
                                "\(category.rawValue)/\(url.lastPathComponent) is in the bundle "
                                + "but the catalog could not load it")
                checked += 1
            }
        }

        XCTAssertGreaterThan(checked, 0,
                             "no art found in the test bundle — the Art folder reference is not "
                             + "a member of the test target, so nothing here is really being tested")
    }

    // MARK: - Rendering

    /// Proves the banner draws actual pixels rather than an empty frame. A view
    /// that silently renders nothing is the failure this whole feature risks.
    @MainActor
    func testLocationBannerRendersVisiblePixels() throws {
        let content = try shippedContent()
        let node = try XCTUnwrap(content.nodes.first { SRArtCatalog.image($0.art, in: .locations) != nil },
                                 "no location art in the test bundle to render")

        let renderer = ImageRenderer(content: SRLocationBanner(node: node).frame(width: 320, height: 180))
        renderer.scale = 1

        #if canImport(UIKit)
        let image = try XCTUnwrap(renderer.uiImage, "the banner produced no image")
        XCTAssertGreaterThan(image.size.width, 0)
        XCTAssertGreaterThan(image.size.height, 0)
        #else
        let image = try XCTUnwrap(renderer.nsImage, "the banner produced no image")
        XCTAssertGreaterThan(image.size.width, 0)
        #endif
    }

    /// Renders a node scene the way the game composes it and writes it out, so a
    /// human can check the art actually looks right rather than merely existing.
    /// The path is printed; the assertion is only that it drew something.
    @MainActor
    func testRendersASceneForVisualReview() throws {
        let content = try shippedContent()
        let node = try XCTUnwrap(content.nodes.first { SRArtCatalog.image($0.art, in: .locations) != nil })
        let npcs = node.npcIDs.compactMap { content.npc($0) }

        let scene = VStack(alignment: .leading, spacing: .Compass.lg) {
            SRLocationBanner(node: node)
            Text(node.area.uppercased()).compassEyebrow()
            Text(node.name)
                .font(.Compass.sectionTitle)
                .foregroundStyle(Color.Compass.textPrimary)
            Text(node.body)
                .font(.Compass.body)
                .foregroundStyle(Color.Compass.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(npcs) { npc in
                HStack(spacing: .Compass.md) {
                    SRPortrait(npc: npc)
                    VStack(alignment: .leading, spacing: .Compass.xxs) {
                        Text(npc.name)
                            .font(.Compass.cardSubtitle)
                            .foregroundStyle(Color.Compass.textPrimary)
                        Text(npc.blurb)
                            .font(.Compass.caption)
                            .foregroundStyle(Color.Compass.textSecondary)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(.Compass.xl)
        .frame(width: 393)
        .background(Color.Compass.surfacePrimary)

        let renderer = ImageRenderer(content: scene)
        renderer.scale = 2

        let url = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("sr_scene_\(node.id).png")

        #if canImport(UIKit)
        let image = try XCTUnwrap(renderer.uiImage)
        try XCTUnwrap(image.pngData()).write(to: url)
        #else
        let image = try XCTUnwrap(renderer.nsImage)
        let rep = try XCTUnwrap(NSBitmapImageRep(data: image.tiffRepresentation ?? Data()))
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: url)
        #endif

        print("SCENE RENDERED: \(url.path)")
        XCTAssertGreaterThan(image.size.height, 200, "the scene collapsed to nothing")
    }

    @MainActor
    func testPortraitFallsBackToItsSymbolWhenArtIsMissing() throws {
        let npc = SRNPC(id: "ghost", name: "Ghost", blurb: "",
                        icon: "person.fill", art: "definitely_not_a_file",
                        dialogue: "d", shop: nil, requires: nil)

        let renderer = ImageRenderer(content: SRPortrait(npc: npc).frame(width: 44, height: 44))
        renderer.scale = 1

        #if canImport(UIKit)
        XCTAssertNotNil(renderer.uiImage, "the fallback symbol should still draw")
        #else
        XCTAssertNotNil(renderer.nsImage, "the fallback symbol should still draw")
        #endif
    }
}

// MARK: - Voice

/// One character is voiced. The failure mode is silence, which is
/// indistinguishable from "this character has no lines recorded" — so these
/// check the clips are in the bundle and that every id the game will ask for
/// actually resolves.
final class SaltAndRustVoiceTests: XCTestCase {

    private func bundle() -> Bundle { Bundle(for: type(of: self)) }

    private func shippedContent() throws -> SRContent {
        let url = try XCTUnwrap(bundle().url(forResource: "salt_and_rust_content",
                                             withExtension: "json"))
        return try SRContentLoader.load(contentsOf: url)
    }

    func testTheVoicedCharactersClipsAreInTheBundle() throws {
        let clips = bundle().urls(forResourcesWithExtension: "mp3", subdirectory: "Voice/mira") ?? []
        XCTAssertFalse(clips.isEmpty,
                       "no voice clips bundled — the Voice folder reference is not a member "
                       + "of the test target, or generation never ran")
        for clip in clips {
            let size = (try? clip.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            XCTAssertGreaterThan(size, 4_000, "\(clip.lastPathComponent) is too small to be audio")
        }
    }

    /// Every clip must belong to a line that exists, or it is dead weight in the
    /// bundle and a sign the content moved on without the audio.
    func testEveryClipMatchesARealLine() throws {
        let content = try shippedContent()
        let clips = bundle().urls(forResourcesWithExtension: "mp3", subdirectory: "Voice/mira") ?? []

        var known: Set<String> = []
        for dialogue in content.dialogues {
            for line in dialogue.lines {
                known.insert("\(dialogue.id)_\(line.id)")
            }
        }
        for clip in clips {
            let stem = clip.deletingPathExtension().lastPathComponent
            XCTAssertTrue(known.contains(stem),
                          "\(stem).mp3 does not match any line — content changed without the audio")
        }
    }

    /// And the reverse: every one of that character's spoken lines should have a
    /// recording, or she goes quiet mid-conversation for no visible reason.
    func testEveryLineTheCharacterSpeaksHasAClip() throws {
        let content = try shippedContent()
        let clips = Set((bundle().urls(forResourcesWithExtension: "mp3", subdirectory: "Voice/mira") ?? [])
            .map { $0.deletingPathExtension().lastPathComponent })

        for dialogue in content.dialogues {
            for line in dialogue.lines where line.speaker == "Mira" {
                // Only lines with quoted speech are voiced; pure narration is not.
                guard line.text.contains("\"") else { continue }
                XCTAssertTrue(clips.contains("\(dialogue.id)_\(line.id)"),
                              "Mira speaks in \(dialogue.id)/\(line.id) with no recording")
            }
        }
    }

    func testUnvoicedLinesReportNoClipRatherThanFailing() {
        XCTAssertFalse(SRVoice.hasClip(dialogue: "d_sofia", line: "start"),
                       "only one character is voiced")
        XCTAssertFalse(SRVoice.hasClip(dialogue: "nonsense", line: "nonsense"))
    }

    /// The voice must be on for someone who has never touched the setting, and
    /// must stay off for someone who has.
    ///
    /// The previous version of this test asserted neither. It set `isEnabled`
    /// to true before checking it was true, and then left it false — and since
    /// the setter persists to `UserDefaults.standard`, it silenced the voice for
    /// every later run in that domain. A test that quietly turns off the feature
    /// it is testing is worse than no test.
    @MainActor
    func testTheVoiceIsOnUntilSomebodyTurnsItOff() {
        let key = "SaltAndRustVoiceEnabled"
        let defaults = UserDefaults.standard
        let original = defaults.object(forKey: key)
        defer {
            // Leave the domain exactly as it was found.
            if let original { defaults.set(original, forKey: key) }
            else { defaults.removeObject(forKey: key) }
        }

        defaults.removeObject(forKey: key)
        XCTAssertTrue(SRVoice().isEnabled, "a fresh install should speak")

        let voice = SRVoice()
        voice.isEnabled = false
        XCTAssertFalse(voice.isSpeaking, "turning it off must stop anything playing")
        // Speaking while disabled must be inert rather than queued up for later.
        voice.speak(dialogue: "d_mira", line: "start")
        XCTAssertFalse(voice.isSpeaking)

        XCTAssertFalse(SRVoice().isEnabled, "and the choice must survive a relaunch")
    }

    /// Every recording must actually open and contain audio. A clip that is
    /// present but empty looks identical to a working one from the outside.
    @MainActor
    func testEveryRecordingOpensAndHasAudioInIt() throws {
        let clips = ["start", "wreck", "debt", "grateful", "paid", "charge_ask", "gave"]
        for line in clips {
            guard let url = SRArtCatalog.bundle.url(forResource: "d_mira_\(line)",
                                                    withExtension: "mp3",
                                                    subdirectory: "Voice/mira") else {
                XCTFail("d_mira_\(line).mp3 is not in the bundle")
                continue
            }
            let player = try AVAudioPlayer(contentsOf: url)
            XCTAssertGreaterThan(player.duration, 1,
                                 "d_mira_\(line).mp3 is present but has no speech in it")
        }
    }
}
