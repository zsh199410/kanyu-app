import XCTest
@testable import Kanyu

/// Additive checks for the formal poster's shared D8 presentation only.
/// Never modifies a Golden fixture or the calculation engine.
final class V3PosterRemedyD8Tests: XCTestCase {
    func testMixedAndAvoidOnlyDecadesAreNotConfused() {
        let mixed = V3PosterConsistentCopy.decade(ganZhi: "乙亥", startYear: 2008,
                                                xi: [0, 1], ji: [3, 4])
        XCTAssertEqual(mixed.stemElement, "木")
        XCTAssertEqual(mixed.branchElement, "水")
        XCTAssertEqual(mixed.stemTone, "喜用")
        XCTAssertEqual(mixed.branchTone, "忌向")
        XCTAssertTrue(mixed.hasFavor && mixed.hasAvoid)
        let avoid = V3PosterConsistentCopy.decade(ganZhi: "癸酉", startYear: 2028,
                                                xi: [0, 1], ji: [3, 4])
        XCTAssertEqual(avoid.stemElement, "水")
        XCTAssertEqual(avoid.branchElement, "金")
        XCTAssertFalse(avoid.hasFavor)
        XCTAssertTrue(avoid.hasAvoid)
        let neutral = V3PosterConsistentCopy.decade(ganZhi: "戊辰", startYear: 2048,
                                                  xi: [0, 1], ji: [3, 4])
        XCTAssertFalse(neutral.hasFavor || neutral.hasAvoid)
        XCTAssertEqual(neutral.stemTone, "中性")
        XCTAssertEqual(neutral.branchTone, "中性")
    }

    func testFormalFixtureRemedyUsesActualDecadesAndSharedClassification() {
        let person = Person(name: "王小明", birthEpoch: 946684800)
        let chart = BaziEngine.cachedPaipan(clock: person.birthDate, gender: person.gender,
                                         longitude: person.useLongitude ? person.longitude : nil)
        let original = InterpretEngine.posterXiJi(chart: chart)
        let copy = V3PosterConsistentCopy(chart: chart)
        XCTAssertEqual(copy.xi, original.xi)
        XCTAssertEqual(copy.ji, original.ji)
        XCTAssertEqual(copy.neutral, original.neutral)
        XCTAssertEqual(copy.decadeRows.map(\.ganZhi), chart.dayunGanZhi)
        XCTAssertEqual(copy.decadeRows.map(\.startYear), chart.dayunGanZhi.indices.map { chart.dayunStartYear($0) })
        XCTAssertEqual(copy.display(title: "如何化解（破局调理）", original: "旧口径"), copy.remedy)
        XCTAssertEqual(copy.display(title: "修心建议", original: "旧口径"), copy.remedy)
        XCTAssertFalse(copy.remedy.contains("喜用火、金、水"))
        XCTAssertTrue(copy.remedy.contains("调候优先"))
        let windows = copy.remedy.components(separatedBy: "【时间表】").last?
            .components(separatedBy: "【逐运核对】").first ?? ""
        XCTAssertFalse(windows.isEmpty)
        for row in copy.decadeRows {
            XCTAssertTrue(copy.remedy.contains(row.line))
            XCTAssertEqual(windows.contains(row.label), row.hasFavor, row.label)
            if row.hasFavor && row.hasAvoid {
                XCTAssertTrue(windows.contains(row.label + "（喜忌并见）"))
            }
        }
        if copy.xi == [0, 1], copy.ji == [3, 4] {
            XCTAssertFalse(windows.contains("癸酉运"))
        }
    }
}
