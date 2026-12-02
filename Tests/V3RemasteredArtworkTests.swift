import XCTest
import UIKit
@testable import Kanyu

final class V3RemasteredArtworkTests: XCTestCase {
    func testNewGenerationUsesExactSixteenResourcesAndPreservesLegacyEight() throws {
        XCTAssertTrue(V5ArtworkRegistry.usesCompleteCandidateSet)
        XCTAssertTrue(V5ArtworkRegistry.usesCompleteRefinementSet)
        XCTAssertTrue(V5ArtworkRegistry.usesCompleteRemasterSet)
        let expected: Set<String> = [
            "v5-celadon-flourish",
            "v5-celadon-landscape",
            "v5-celadon-texture",
            "v5-collection-book-cover-art",
            "v5-collection-flourish",
            "v5-collection-landscape",
            "v5-collection-person-object",
            "v5-collection-texture",
            "v5-night-flourish",
            "v5-night-landscape",
            "v5-night-person-object",
            "v5-night-texture",
            "v5-song-book-cover-art",
            "v5-song-landscape",
            "v5-song-person-object",
            "v5-song-texture",
        ]
        XCTAssertEqual(V5ArtworkRegistry.remasteredNames, expected)
        var selected = Set<String>()
        var retained = Set<String>()
        for theme in V5Theme.allCases {
            for role in V5ArtworkRole.allCases {
                let name = role.name(for: theme)
                let url = try XCTUnwrap(V5ArtworkRegistry.url(role, theme: theme))
                if expected.contains(name) {
                    let actual = try XCTUnwrap(Bundle.main.url(forResource: name, withExtension: "png",
                        subdirectory: "V3ThemeArtwork/Remastered/V3ThemeArtwork"))
                    XCTAssertEqual(url, actual, name)
                    XCTAssertTrue(V5ArtworkRegistry.isRemasteredActive(role, theme: theme), name)
                    let decoded = try XCTUnwrap(V5ArtworkStore.shared.image(at: url, maximumPixelSize: role.displayPixelSize))
                    XCTAssertNotNil(decoded.cgImage, name)
                    selected.insert(name)
                } else {
                    XCTAssertFalse(V5ArtworkRegistry.isRemasteredActive(role, theme: theme), name)
                    if V5ArtworkRegistry.isRefinedActive(role, theme: theme) {
                        let old = try XCTUnwrap(Bundle.main.url(forResource: name, withExtension: "png",
                            subdirectory: "V3ThemeArtwork/Refined/V3ThemeArtwork"))
                        XCTAssertEqual(url, old, name)
                        retained.insert(name)
                    }
                }
            }
        }
        XCTAssertEqual(selected, expected)
        XCTAssertEqual(retained.count, 8)
    }
}
