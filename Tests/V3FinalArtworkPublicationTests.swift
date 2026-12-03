import XCTest
import UIKit
import PDFKit
import CryptoKit
@testable import Kanyu

/// Independent additional checks; historical acceptance tests remain unchanged.
final class V3FinalArtworkPublicationTests: XCTestCase {
    func testEveryNativeAssetActuallyDecodes() async {
        XCTAssertEqual(V3AssetIndex.allowed.count, 124)
        for name in V3AssetIndex.allowed.sorted() {
            let image = await V3ArtCache.shared.image(named: name)
            XCTAssertNotNil(image?.cgImage, name)
        }
    }

    func testCandidateArtworkRetainsAuthoredPixelDimensions() throws {
        XCTAssertTrue(V5ArtworkRegistry.usesCompleteCandidateSet)
        for theme in V5Theme.allCases {
            for role in V5ArtworkRole.allCases {
                let expected: (Int, Int)
                switch role {
                case .landscape: expected = (1600, 800)
                case .emblem, .texture: expected = (512, 512)
                case .personObject: expected = (900, 1000)
                case .bookCoverArt: expected = (900, 1200)
                case .flourish: expected = (1200, 360)
                case .bazi, .ziwei, .palm, .face, .survey: expected = (256, 256)
                case .navHome, .navMeasure, .navReports, .navProfiles: expected = (192, 192)
                }
                let image = try XCTUnwrap(V5ArtworkRegistry.image(role, theme: theme)?.cgImage)
                XCTAssertEqual(image.width, expected.0, role.name(for: theme))
                XCTAssertEqual(image.height, expected.1, role.name(for: theme))
                XCTAssertLessThanOrEqual(V5ArtworkStore.shared.cachedBytes, 32 * 1024 * 1024)
            }
        }
    }

    @MainActor func testFourThemePublicationArchiveAndPageEvidence() throws {
        let store = V5ThemeStore.shared
        let original = store.theme
        let saved = UserDefaults.standard.object(forKey: "v5.theme")
        defer {
            store.select(original)
            if let saved { UserDefaults.standard.set(saved, forKey: "v5.theme") }
            else { UserDefaults.standard.removeObject(forKey: "v5.theme") }
        }
        for theme in V5Theme.allCases {
            store.select(theme)
            var person = Person(name: "出版归档验证", relation: "本人", birthEpoch: 946684800, useLongitude: false)
            person.id = UUID(uuidString: "00000000-0000-4000-8000-000000005001")!
            let url = try XCTUnwrap(ReportBuilder.makePDF(for: person, tier: .concise))
            let bytes = try Data(contentsOf: url)
            let digest = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
            let archive = try ReportExportArchive.rootDirectory().appendingPathComponent(digest).appendingPathComponent(url.lastPathComponent)
            defer {
                try? FileManager.default.removeItem(at: url)
                try? FileManager.default.removeItem(at: archive)
                if (try? FileManager.default.contentsOfDirectory(atPath: archive.deletingLastPathComponent().path).isEmpty) == true {
                    try? FileManager.default.removeItem(at: archive.deletingLastPathComponent())
                }
            }
            XCTAssertEqual(try Data(contentsOf: archive), bytes, theme.rawValue)
            XCTAssertEqual(ReportHistory.pdfPersonID(for: archive), person.id)
            XCTAssertEqual(ReportHistory.pdfPersonID(for: url), person.id)
            let doc = try XCTUnwrap(PDFDocument(data: bytes))
            XCTAssertGreaterThanOrEqual(doc.pageCount, 3)
            let toc = try XCTUnwrap(doc.page(at: 1)?.string)
            XCTAssertTrue(toc.components(separatedBy: .whitespacesAndNewlines).joined().contains("目录"))
            for (label, index) in [("cover", 0), ("toc", 1), ("body-first", 2), ("body-last", doc.pageCount - 1)] {
                let page = try XCTUnwrap(doc.page(at: index))
                XCTAssertEqual(page.bounds(for: .mediaBox), V5PublicationStyle.a4)
                XCTAssertFalse((page.string ?? "").isEmpty)
                let thumbnail = page.thumbnail(of: CGSize(width: 1190, height: 1684), for: .mediaBox)
                let png = try XCTUnwrap(thumbnail.pngData())
                let attachment = XCTAttachment(data: png, uniformTypeIdentifier: "public.png")
                attachment.name = "integrated-publication-\(theme.rawValue)-\(label)"
                attachment.lifetime = .keepAlways
                add(attachment)
            }
            let pdf = XCTAttachment(data: bytes, uniformTypeIdentifier: "com.adobe.pdf")
            pdf.name = "integrated-publication-\(theme.rawValue)-concise"
            pdf.lifetime = .keepAlways
            add(pdf)
            let receipt = XCTAttachment(string: "theme=\(theme.rawValue) owner=\(person.id.uuidString) sha256=\(digest) pages=\(doc.pageCount) archiveBytesMatch=true visualApproval=false")
            receipt.name = "integrated-publication-\(theme.rawValue)-receipt"
            receipt.lifetime = .keepAlways
            add(receipt)
        }
    }
}
