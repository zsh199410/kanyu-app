import XCTest
@testable import KanyuBaziEvidenceKit

final class BaziEvidenceTests: XCTestCase {
    private func input(pillars: [String] = ["甲子", "丙寅", "戊午", "辛酉"],
                       stemGods: [String] = ["七杀", "偏印", "日主", "伤官"],
                       hidden: [[String]] = [["癸"], ["甲", "丙", "戊"], ["丁", "己"], ["辛"]],
                       hiddenGods: [[String]] = [["正财"], ["七杀", "偏印", "比肩"], ["正印", "劫财"], ["伤官"]],
                       percents: [Double] = [20, 30, 20, 20, 10]) -> BaziEvidence.Input {
        .init(pillars: pillars, stemGods: stemGods, hiddenStems: hidden, hiddenGods: hiddenGods, elementPercents: percents)
    }
    func testCountProvenanceAndZeroCategories() throws {
        let result = try BaziEvidence.analyze(input()) { _, _ in nil }
        XCTAssertEqual(result.dayStem, "戊")
        XCTAssertEqual(result.totalOccurrences, 10)
        XCTAssertEqual(result.counts.count, 10)
        let hit = try XCTUnwrap(result.counts.first { $0.god == "七杀" })
        XCTAssertEqual(hit.visible, 1); XCTAssertEqual(hit.hidden, 1)
        XCTAssertEqual(hit.occurrences.map(\.pillar), [0, 1])
        XCTAssertEqual(result.counts.first { $0.god == "正官" }?.total, 0)
        XCTAssertEqual(result.elementPercents, [20, 30, 20, 20, 10])
    }
    func testAllSixPairsAndNativeLookup() throws {
        var calls: [String] = []
        let result = try BaziEvidence.analyze(input()) { a, b in
            let pair = String(a) + String(b); calls.append(pair)
            return pair == "子午" ? "冲" : nil
        }
        XCTAssertEqual(calls, ["子寅", "子午", "子酉", "寅午", "寅酉", "午酉"])
        XCTAssertEqual(result.pairs.count, 6)
        XCTAssertEqual(result.pairs.compactMap(\.relation), ["冲"])
        XCTAssertEqual(result.pairs[1].first, 0); XCTAssertEqual(result.pairs[1].second, 2)
    }
    func testMalformedPillarsRejected() {
        for values in [["甲子"], ["甲丑", "丙寅", "戊午", "辛酉"], ["XX", "丙寅", "戊午", "辛酉"]] {
            XCTAssertThrowsError(try BaziEvidence.analyze(input(pillars: values)) { _, _ in nil })
        }
    }
    func testMalformedGodsRejected() {
        XCTAssertThrowsError(try BaziEvidence.analyze(input(stemGods: ["七杀", "偏印", "比肩", "伤官"])) { _, _ in nil })
        XCTAssertThrowsError(try BaziEvidence.analyze(input(hiddenGods: [["未知"], ["七杀", "偏印", "比肩"], ["正印", "劫财"], ["伤官"]])) { _, _ in nil })
    }
    func testMalformedHiddenArraysRejected() {
        XCTAssertThrowsError(try BaziEvidence.analyze(input(hidden: [["癸"], ["甲", "甲", "戊"], ["丁", "己"], ["辛"]])) { _, _ in nil })
        XCTAssertThrowsError(try BaziEvidence.analyze(input(hidden: [["坏"], ["甲", "丙", "戊"], ["丁", "己"], ["辛"]])) { _, _ in nil })
        XCTAssertThrowsError(try BaziEvidence.analyze(input(hiddenGods: [["正财"]])) { _, _ in nil })
    }
    func testInvalidPercentRejected() {
        for values in [[Double.nan, 0, 0, 0, 0], [-1, 0, 0, 0, 101], [0, 0]] {
            XCTAssertThrowsError(try BaziEvidence.analyze(input(percents: values)) { _, _ in nil })
        }
    }
}
