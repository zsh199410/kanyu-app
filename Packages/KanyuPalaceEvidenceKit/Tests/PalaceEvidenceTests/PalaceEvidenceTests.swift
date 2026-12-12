import XCTest
import KanyuZiweiEvidence
import KanyuQimenEvidence

final class PalaceEvidenceTests: XCTestCase {
    private var z: [ZiweiEvidence.Palace] { (0..<12).map { .init(branch: $0, name: "宫\($0)", stem: "甲", stars: [], decadal: [2, 11]) } }
    func testZiweiWrap() throws {
        let r = try ZiweiEvidence.analyze(palaces: z, focus: 11) { _ in [] }
        XCTAssertEqual(r.opposite.branch, 5); XCTAssertEqual(r.trines.map(\.branch), [3, 7])
    }
    func testZiweiFlights() throws {
        let r = try ZiweiEvidence.analyze(palaces: z, focus: 0) { _ in [.init(kind: "禄", star: "甲星", target: "宫0"), .init(kind: "忌", star: "乙星", target: "—")] }
        XCTAssertEqual(r.selfFlights.count, 1); XCTAssertEqual(r.unresolved.count, 1)
    }
    func testZiweiInvalid() {
        XCTAssertThrowsError(try ZiweiEvidence.analyze(palaces: z, focus: 12) { _ in [] })
        XCTAssertThrowsError(try ZiweiEvidence.analyze(palaces: Array(z.reversed()), focus: 0) { _ in [] })
        XCTAssertThrowsError(try ZiweiEvidence.analyze(palaces: z, focus: 0) { _ in [.init(kind: "禄", star: "甲星", target: "未知")] })
    }
    private func q(receipt: String = "规则A", changed: Bool = false, invalid: Bool = false) -> QimenEvidence.Snapshot {
        .init(receipt: receipt, ju: 1, yang: true, chief: 1, envoy: 2, palaces: (1...9).map { p in
            .init(number: p, ground: "戊", heaven: p == 5 && !invalid ? nil : "己", star: p == 5 ? nil : "蓬", door: p == 5 ? nil : (changed && p == 1 ? "开" : "休"), god: p == 5 ? nil : "符", hostedStar: nil, hostedStem: nil, flags: changed && p == 2 ? ["空"] : [])
        })
    }
    func testQimenCenter() throws {
        XCTAssertNil(try QimenEvidence.selected(q(), palace: 5).heaven)
        XCTAssertThrowsError(try QimenEvidence.selected(q(invalid: true), palace: 5))
        XCTAssertThrowsError(try QimenEvidence.selected(q(), palace: 0))
    }
    func testQimenDeltas() throws {
        let deltas = try QimenEvidence.compare(q(), q(changed: true))
        XCTAssertEqual(deltas.count, 9); XCTAssertEqual(deltas[0].fields, ["八门"]); XCTAssertEqual(deltas[1].fields, ["原生标记"])
        XCTAssertTrue(deltas.dropFirst(2).allSatisfy { $0.fields.isEmpty })
    }
    func testQimenRules() {
        XCTAssertThrowsError(try QimenEvidence.compare(q(), q(receipt: "规则B")))
    }
}
