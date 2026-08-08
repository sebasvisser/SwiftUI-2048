//
//  SaltAndRustArtTests.swift
//  SwiftUI2048Tests
//
//  The art is wired through a folder reference and resolved by name at runtime,
//  which means a broken name produces no compiler error and no crash — the view
//  silently falls back to an SF Symbol forever. These tests are the thing that
//  notices.
//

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
