import XCTest
import UIKit
import CryptoKit
@testable import Kanyu

final class V3ExportIsolationAndRefinementTests: XCTestCase {
    func testAllTwelveRefinementsAreBundledAndOnlyEightAreActive() throws {
        XCTAssertTrue(V5ArtworkRegistry.usesCompleteCandidateSet)
        XCTAssertTrue(V5ArtworkRegistry.usesCompleteRefinementSet)
        XCTAssertEqual(V5ArtworkRegistry.refinedNames.count, 12)
        var active = Set<String>()
        for theme in V5Theme.allCases {
            for role in V5ArtworkRole.allCases {
                let name = role.name(for: theme)
                let url = try XCTUnwrap(V5ArtworkRegistry.url(role, theme: theme))
                if V5ArtworkRegistry.refinedNames.contains(name) {
                    let candidate = try XCTUnwrap(Bundle.main.url(forResource: name, withExtension: "png",
                        subdirectory: "V3ThemeArtwork/Refined/V3ThemeArtwork"))
                    let image = try XCTUnwrap(V5ArtworkStore.shared.image(at: candidate, maximumPixelSize: role.displayPixelSize))
                    XCTAssertNotNil(image.cgImage)
                    if role != .texture {
                        XCTAssertEqual(url, candidate)
                        XCTAssertTrue(V5ArtworkRegistry.isRefinedActive(role, theme: theme))
                        active.insert(name)
                    } else {
                        XCTAssertNotEqual(url, candidate, "Texture seams are not approved yet")
                    }
                } else {
                    XCTAssertFalse(V5ArtworkRegistry.isRefinedActive(role, theme: theme))
                }
            }
        }
        XCTAssertEqual(active.count, 8)
    }

    @MainActor func testSameSecondSameContentDifferentOwnersAndThemesCannotOverwrite() throws {
        let store = V5ThemeStore.shared
        let original = store.theme
        let saved = UserDefaults.standard.object(forKey: "v5.theme")
        let fm = FileManager.default
        var staged: [URL] = []
        var archives = Set<URL>()
        defer {
            store.select(original)
            if let saved { UserDefaults.standard.set(saved, forKey: "v5.theme") }
            else { UserDefaults.standard.removeObject(forKey: "v5.theme") }
            for url in staged {
                if url.deletingLastPathComponent().lastPathComponent.hasPrefix("KanyuPDF-") {
                    try? fm.removeItem(at: url.deletingLastPathComponent())
                } else { try? fm.removeItem(at: url) }
            }
            for archive in archives {
                try? fm.removeItem(at: archive)
                if (try? fm.contentsOfDirectory(atPath: archive.deletingLastPathComponent().path).isEmpty) == true {
                    try? fm.removeItem(at: archive.deletingLastPathComponent())
                }
            }
        }
        var first = Person(name: "同秒隔离-" + UUID().uuidString.prefix(8), relation: "本人", birthEpoch: 946684800, useLongitude: false)
        first.id = UUID()
        var second = first
        second.id = UUID()
        let instant = Date(timeIntervalSince1970: 1_780_000_000)
        XCTAssertEqual(ReportBuilder.lines(for: first, tier: .concise), ReportBuilder.lines(for: second, tier: .concise))
        func export(_ person: Person, theme: V5Theme) throws -> (URL, Data) {
            store.select(theme)
            let url = try XCTUnwrap(ReportBuilder.makePDF(for: person, tier: .concise, generatedAt: instant))
            staged.append(url)
            let data = try Data(contentsOf: url)
            XCTAssertEqual(ReportHistory.pdfPersonID(for: url), person.id)
            let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
            let archive = try ReportExportArchive.rootDirectory().appendingPathComponent(digest).appendingPathComponent(url.lastPathComponent)
            archives.insert(archive)
            XCTAssertEqual(try Data(contentsOf: archive), data)
            XCTAssertEqual(ReportHistory.pdfPersonID(for: archive), person.id)
            return (url, data)
        }
        let (a, firstBytes) = try export(first, theme: .song)
        let (b, secondBytes) = try export(second, theme: .night)
        let (c, repeatedBytes) = try export(first, theme: .celadon)
        // Equal filenames are the deterministic old collision; directory identity fixes it.
        XCTAssertEqual(a.lastPathComponent, b.lastPathComponent)
        XCTAssertEqual(a.lastPathComponent, c.lastPathComponent)
        XCTAssertEqual(Set([a,b,c]).count, 3)
        XCTAssertNotEqual(firstBytes, secondBytes)
        XCTAssertEqual(try Data(contentsOf: a), firstBytes)
        XCTAssertEqual(try Data(contentsOf: b), secondBytes)
        XCTAssertEqual(try Data(contentsOf: c), repeatedBytes)
        XCTAssertEqual(ReportHistory.pdfPersonID(for: a), first.id)
        XCTAssertEqual(ReportHistory.pdfPersonID(for: b), second.id)
        XCTAssertEqual(ReportHistory.pdfPersonID(for: c), first.id)
    }
}
