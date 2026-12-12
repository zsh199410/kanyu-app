import XCTest
import KanyuSiteDateEvidenceKit
final class EvidenceTests: XCTestCase {
    func testHeadingWrap() throws {
        let result = try SiteEvidence.heading([359, 1], circular: { _ in (0, 0.999) }, mountain: { $0 == 0 ? "子" : "午" })
        XCTAssertEqual(result.maxDeviation, 1); XCTAssertEqual(result.mountain, "子"); XCTAssertEqual(result.opposingMountain, "午")
    }
    func testInvalidHeading() {
        for samples in [[], [Double.nan], [360], [-1]] { XCTAssertThrowsError(try SiteEvidence.heading(samples, circular: { _ in (0, 1) }, mountain: { _ in "子" })) }
        XCTAssertThrowsError(try SiteEvidence.heading([0, 180], circular: { _ in (90, 0) }, mountain: { _ in "卯" }))
    }
    func testChartLayers() throws {
        let layer = Dictionary(uniqueKeysWithValues: zip(["巽", "离", "坤", "震", "中", "兑", "艮", "坎", "乾"], 1...9))
        let rows = try SiteEvidence.rows(base: layer, mountain: layer, facing: layer, annual: layer)
        XCTAssertEqual(rows.count, 9); XCTAssertEqual(rows[4].name, "中"); XCTAssertEqual(rows[4].annual, 5)
        XCTAssertThrowsError(try SiteEvidence.rows(base: [:], mountain: layer, facing: layer, annual: layer))
        var wrong = layer; wrong["中"] = 1
        XCTAssertThrowsError(try SiteEvidence.rows(base: wrong, mountain: layer, facing: layer, annual: layer))
    }
    private let owner = UUID()
    private func snapshot(extra: Bool = false) -> DateEvidence.Snapshot {
        let start = Date(timeIntervalSince1970: 0)
        let a = DateEvidence.Candidate(id: "a", date: start, yi: "宜：交易", ji: "忌：动土", nativeSpecial: false)
        let b = DateEvidence.Candidate(id: "b", date: start.addingTimeInterval(86400), yi: "宜：交易", ji: "忌：入宅", nativeSpecial: true)
        return .init(event: "交易", owner: owner, receipt: "原规则", start: start, horizon: 7, candidates: extra ? [a,b,a] : [a,b])
    }
    func testComparePreservesOrderAndNativeFlag() throws {
        let rows = try DateEvidence.compare(snapshot(), ids: ["b","a"], event: "交易", owner: owner, receipt: "原规则")
        XCTAssertEqual(rows.map(\.id), ["b","a"]); XCTAssertTrue(rows[0].nativeSpecial); XCTAssertEqual(rows[1].ji, "忌：动土")
    }
    func testContextIsolation() {
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(), ids: ["a","b"], event: "入宅", owner: owner, receipt: "原规则"))
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(), ids: ["a","b"], event: "交易", owner: UUID(), receipt: "原规则"))
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(), ids: ["a","b"], event: "交易", owner: owner, receipt: "其他"))
    }
    func testInvalidSelection() {
        for ids in [["a"], ["a","a"], ["a","missing"]] { XCTAssertThrowsError(try DateEvidence.compare(snapshot(), ids: ids, event: "交易", owner: owner, receipt: "原规则")) }
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(extra: true), ids: ["a","b"], event: "交易", owner: owner, receipt: "原规则"))
    }
}
