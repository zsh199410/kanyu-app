import XCTest
@testable import Kanyu

final class V3IntegratedArtworkTests: XCTestCase {
    func testActualIntegratedArtworkRegistrationAndDecode() async throws {
        XCTAssertEqual(V3AssetIndex.allowed.count, 124)
        XCTAssertEqual(V3RefinementAsset.allCases.count, 30)
        for role in V3RefinementAsset.allCases {
            XCTAssertTrue(V3AssetIndex.allowed.contains(role.rawValue), role.rawValue)
            let image = await V3ArtCache.shared.image(named: role.rawValue)
            XCTAssertNotNil(image?.cgImage, role.rawValue)
        }
        XCTAssertTrue(V5ArtworkRegistry.usesCompleteCandidateSet)
        var filenames = Set<String>()
        for theme in V5Theme.allCases {
            for role in V5ArtworkRole.allCases {
                let url = try XCTUnwrap(V5ArtworkRegistry.url(role, theme: theme))
                XCTAssertEqual(url.deletingLastPathComponent().lastPathComponent, "V3ThemeArtwork")
                XCTAssertTrue(filenames.insert(url.lastPathComponent).inserted)
                XCTAssertNotNil(V5ArtworkRegistry.image(role, theme: theme)?.cgImage)
            }
        }
        XCTAssertEqual(filenames.count, 60)
    }
}
