import XCTest
import SwiftUI
import PDFKit
import CryptoKit
@testable import Kanyu

final class V3PosterPresentationD1D7Tests: XCTestCase {
    func testSharedPosterCopyUsesOneExistingClassification() {
        let person = Person(name: "海报文案验收", birthEpoch: 946684800)
        let chart = BaziEngine.paipan(clock: person.birthDate, gender: person.gender,
                                      longitude: person.useLongitude ? person.longitude : nil)
        let original = InterpretEngine.posterXiJi(chart: chart)
        let copy = V3PosterConsistentCopy(chart: chart)
        XCTAssertEqual(copy.xi, original.xi)
        XCTAssertEqual(copy.ji, original.ji)
        XCTAssertEqual(copy.neutral, original.neutral)
        XCTAssertTrue(Set(copy.xi).isDisjoint(with: copy.ji))
        XCTAssertEqual(copy.display(title: "幸运颜色与数字", original: "旧冲突文案"), copy.colorsAndNumbers)
        XCTAssertEqual(copy.display(title: "适合方位", original: "旧冲突文案"), copy.directions)
        XCTAssertFalse(copy.colorsAndNumbers.contains("。；"))
        for i in 0..<5 {
            let title = copy.supplementTitle(i)
            XCTAssertFalse(title.contains("大吉"))
            if copy.ji.contains(i) {
                XCTAssertTrue(title.contains("忌向 ×"))
                XCTAssertEqual(copy.supplementBody(i, original: "旧推荐"), "不作为本盘补益建议。")
            } else if copy.neutral.contains(i) {
                XCTAssertTrue(title.contains("中性"))
                XCTAssertFalse(title.contains("✓"))
            } else {
                XCTAssertTrue(title.contains("喜用 ✓"))
            }
        }
    }

    func testPalmRecordedValuesAndMissingStateAreNotInvented() {
        let empty = PalmRecord(personName: "夹具", kind: "手相", summary: "测试摘要", linesFlat: [])
        let missing = V3PalmPosterData(record: empty)
        XCTAssertFalse(missing.hasMeasurements)
        XCTAssertTrue(missing.lines.allSatisfy(\.isEmpty))
        XCTAssertEqual(missing.rows[1].1, "未记录")

        // Synthetic numeric fixture to check formatting/geometry only; no real photo claim.
        let record = PalmRecord(personName: "几何验证夹具", kind: "手相",
            summary: "方掌；掌宽/掌长 0.81；食指/无名指 0.95",
            linesFlat: Array(repeating: [0.1,0.2,0.3,0.4,0.5,0.6,0.7,0.8], count: 3).flatMap { $0 })
        let data = V3PalmPosterData(record: record)
        XCTAssertTrue(data.hasMeasurements)
        XCTAssertEqual(data.widthRatio, 0.81)
        XCTAssertEqual(data.fingerRatio, 0.95)
        XCTAssertEqual(data.lines.map(\.count), [4,4,4])
        XCTAssertEqual(data.rows[3].0, "感情线控制点")
        XCTAssertEqual(data.rows[4].0, "智慧线控制点")
        XCTAssertEqual(data.rows[5].0, "生命线控制点")
        XCTAssertTrue(data.rows[3].1.contains("(0.10, 0.20)"))
    }

    @MainActor func testConciseSongPDFEvidence() throws {
        let theme = V5ThemeStore.shared
        let original = theme.theme
        defer { theme.select(original) }
        theme.select(.song)
        var person = Person(name: "简洁PDF验证", birthEpoch: 946684800)
        person.id = UUID(uuidString: "00000000-0000-4000-8000-000000005001")!
        let url = try XCTUnwrap(ReportBuilder.makePDF(for: person, tier: .concise))
        let bytes = try Data(contentsOf: url)
        let doc = try XCTUnwrap(PDFDocument(data: bytes))
        XCTAssertGreaterThanOrEqual(doc.pageCount, 3)
        let attachment = XCTAttachment(data: bytes, uniformTypeIdentifier: "com.adobe.pdf")
        attachment.name = "v3-poster-d1d7-song-concise"
        attachment.lifetime = .keepAlways; add(attachment)
        let digest = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
        let note = XCTAttachment(string: "bytes=\(bytes.count) sha256=\(digest) pages=\(doc.pageCount) visualApproval=false")
        note.name = "concise-song-receipt"; note.lifetime = .keepAlways; add(note)
    }
}
