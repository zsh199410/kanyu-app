import XCTest
@testable import Kanyu
import KanyuSiteDateEvidenceKit

/// Build 662 boundary coverage for the professional adapter layer:
/// date filters, site quality/orientation, narrative contract,
/// qimen subject markers, ziwei period limits, heading and
/// multi-owner date snapshots. Existing golden/integration tests
/// keep covering the happy paths against the real engines.
final class ProfessionalAdapterBoundaryTests: XCTestCase {

    // MARK: - ProfessionalDateFilter

    private func date(_ day: Int) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 28800)!
        return try XCTUnwrap(calendar.date(from: DateComponents(year: 2026, month: 12, day: day)))
    }

    func testDateFilterTogglesOffAndSecondaryRules() throws {
        let monday = try date(14) // 2026-12-12 is Saturday (see ProfessionalSiteDateFilterTests)
        // Every optional filter off: weekday, native-special and ji all ignored.
        XCTAssertTrue(ProfessionalDateFilter.matches(
            date: monday, nativeSpecial: false, yi: ["交易"], ji: ["交易"],
            event: "交易", secondary: "", weekend: false, special: false, avoidJi: false))
        // Secondary event is always enforced, even with avoidJi off.
        XCTAssertFalse(ProfessionalDateFilter.matches(
            date: monday, nativeSpecial: false, yi: ["交易", "开市"], ji: ["开市"],
            event: "交易", secondary: "开市", weekend: false, special: false, avoidJi: false))
        XCTAssertFalse(ProfessionalDateFilter.matches(
            date: monday, nativeSpecial: false, yi: ["开市"], ji: [],
            event: "交易", secondary: "", weekend: false, special: false, avoidJi: false))
    }

    func testDateFilterExplainNamesEveryExclusion() throws {
        let monday = try date(14)
        let lines = ProfessionalDateFilter.explain(
            date: monday, nativeSpecial: false, yi: ["交易"], ji: ["交易"],
            event: "交易", secondary: "开市", weekend: true, special: true, avoidJi: true)
        XCTAssertEqual(lines.count, 5)
        XCTAssertTrue(lines[0].contains("在当日宜"))
        XCTAssertTrue(lines[1].contains("主事项同时列入忌（排除）"))
        XCTAssertTrue(lines[2].contains("无（排除）"))
        XCTAssertTrue(lines[3].contains("未同日宜或列入忌（排除）"))
        XCTAssertTrue(lines[4].contains("非周末（排除）"))
        // All optional filters off and no secondary event: only the main line.
        let minimal = ProfessionalDateFilter.explain(
            date: monday, nativeSpecial: false, yi: ["交易"], ji: [],
            event: "交易", secondary: "", weekend: false, special: false, avoidJi: false)
        XCTAssertEqual(minimal.count, 1)
    }

    // MARK: - ProfessionalSiteQuality / ProfessionalFloorOrientation

    func testSiteQualityThresholdBoundaries() {
        XCTAssertTrue(ProfessionalSiteQuality.describe(accuracy: 20, spread: 0.9, tilt: 0)
            .contains("保留原测量质量"))
        XCTAssertTrue(ProfessionalSiteQuality.describe(accuracy: 20.1, spread: 0.9, tilt: 0)
            .contains("建议重测"))
        XCTAssertTrue(ProfessionalSiteQuality.describe(accuracy: 10, spread: 0.89, tilt: 0)
            .contains("建议重测"))
        let unknown = ProfessionalSiteQuality.describe(accuracy: .nan, spread: 1.1, tilt: -0.1)
        XCTAssertTrue(unknown.contains("精度未知"))
        XCTAssertTrue(unknown.contains("集中度未知"))
        XCTAssertTrue(unknown.contains("倾斜未知"))
        XCTAssertTrue(unknown.contains("建议重测"))
    }

    func testFloorOrientationOppositeForAllMountains() {
        XCTAssertEqual(CompassMath.mountains.count, 24)
        for (index, sit) in CompassMath.mountains.enumerated() {
            let orientation = ProfessionalFloorOrientation(sit: sit, period: 9, year: 2026, receipt: "手选")
            XCTAssertEqual(orientation.face, CompassMath.mountains[(index + 12) % 24], sit)
            let flipped = ProfessionalFloorOrientation(sit: orientation.face, period: 9, year: 2026, receipt: "手选")
            XCTAssertEqual(flipped.face, sit)
        }
        XCTAssertEqual(ProfessionalFloorOrientation(sit: "不存在", period: 9, year: 2026, receipt: "手选").face,
                       "未定位")
        XCTAssertEqual(ProfessionalFloorOrientation(sit: "子", period: 9, year: 2026, receipt: "手选").fullReceipt,
                       "手选 · 坐子向午 · 9运 · 流年2026 · 原生下卦")
    }

    // MARK: - ProfessionalNarrativeContract

    private func facts(_ count: Int) -> [LocalAIFact] {
        (1...count).map { .init(id: "f\($0)", title: "字段\($0)", value: "甲子年 2026") }
    }

    private func rawDraft(_ text: String, _ ids: [String]) throws -> String {
        let data = try JSONEncoder().encode(
            ProfessionalNarrativeContract.Draft(text: text, evidenceIDs: ids))
        return String(decoding: data, as: UTF8.self)
    }

    func testNarrativePrepareGuardsAndCaps() throws {
        XCTAssertThrowsError(try ProfessionalNarrativeContract.prepare(topic: "", facts: facts(1)))
        XCTAssertThrowsError(try ProfessionalNarrativeContract.prepare(
            topic: String(repeating: "a", count: 513), facts: facts(1)))
        XCTAssertThrowsError(try ProfessionalNarrativeContract.prepare(topic: "主题", facts: []))
        let duplicated = [LocalAIFact(id: "f1", title: "甲", value: "乙"),
                          LocalAIFact(id: "f1", title: "甲", value: "乙")]
        XCTAssertThrowsError(try ProfessionalNarrativeContract.prepare(topic: "主题", facts: duplicated))
        let prepared = try ProfessionalNarrativeContract.prepare(topic: "主题", facts: facts(20))
        XCTAssertEqual(prepared.facts.count, 12)
        XCTAssertTrue(prepared.prompt.contains("仅根据JSON"))
        XCTAssertTrue(prepared.prompt.contains("\"f12\""))
        XCTAssertFalse(prepared.prompt.contains("\"f13\""))
    }

    func testNarrativeValidateAcceptsCitedFactsOnly() throws {
        let source = facts(5)
        let accepted = ProfessionalNarrativeContract.validate(
            try rawDraft("甲子年见2026", ["f1"]), facts: source)
        XCTAssertEqual(accepted, .init(text: "甲子年见2026", evidenceIDs: ["f1"]))
        // Gan-zhi pair or digits absent from the cited facts are rejected.
        XCTAssertNil(ProfessionalNarrativeContract.validate(try rawDraft("乙丑年", ["f1"]), facts: source))
        XCTAssertNil(ProfessionalNarrativeContract.validate(try rawDraft("见2027", ["f1"]), facts: source))
        // Empty draft is valid only with no citations.
        XCTAssertEqual(ProfessionalNarrativeContract.validate(try rawDraft("", []), facts: source),
                       .init(text: "", evidenceIDs: []))
        XCTAssertNil(ProfessionalNarrativeContract.validate(try rawDraft("", ["f1"]), facts: source))
    }

    func testNarrativeValidateRejectsMalformedDrafts() throws {
        let source = facts(5)
        XCTAssertNil(ProfessionalNarrativeContract.validate(try rawDraft("甲子", ["unknown"]), facts: source))
        XCTAssertNil(ProfessionalNarrativeContract.validate(try rawDraft("甲子", ["f1", "f1"]), facts: source))
        XCTAssertNil(ProfessionalNarrativeContract.validate(
            try rawDraft("甲子", ["f1", "f2", "f3", "f4", "f5"]), facts: source))
        XCTAssertNil(ProfessionalNarrativeContract.validate(try rawDraft("甲子", []), facts: source))
        XCTAssertNil(ProfessionalNarrativeContract.validate(
            "{\"text\":\"甲子\",\"evidenceIDs\":[\"f1\"],\"extra\":1}", facts: source))
        XCTAssertNil(ProfessionalNarrativeContract.validate("not json", facts: source))
        XCTAssertNil(ProfessionalNarrativeContract.validate(
            try rawDraft(String(repeating: "甲", count: 161), ["f1"]), facts: source))
        XCTAssertNil(ProfessionalNarrativeContract.validate(
            try rawDraft("见 https://example.com", ["f1"]), facts: source))
        XCTAssertNil(ProfessionalNarrativeContract.validate(
            try rawDraft("甲\u{0001}子", ["f1"]), facts: source))
        let oversized = try rawDraft("甲子", ["f1"]) + String(repeating: " ", count: 4100)
        XCTAssertNil(ProfessionalNarrativeContract.validate(oversized, facts: source))
        let duplicatedFacts = [source[0], source[0]]
        XCTAssertNil(ProfessionalNarrativeContract.validate(
            try rawDraft("甲子", ["f1"]), facts: duplicatedFacts))
    }

    // MARK: - ProfessionalQimenSubjectEvidence markers

    func testQimenSubjectMarkerNamesForAllSubjects() {
        let expected: [ProfessionalQimenSubject: [String]] = [
            .wealth: ["生门", "戊 · 干层候选"],
            .marriage: ["乙 · 干层候选", "庚 · 干层候选", "六合"],
            .travel: ["值使", "九天"],
            .career: ["开门", "值符"],
            .lost: ["玄武", "值使"],
            .exam: ["景门", "丁 · 干层候选"],
            .dispute: ["惊门", "白虎"],
        ]
        XCTAssertEqual(Set(expected.keys), Set(ProfessionalQimenSubject.allCases))
        for (subject, names) in expected {
            XCTAssertEqual(ProfessionalQimenSubjectEvidence.markers(subject).map(\.name), names,
                           subject.rawValue)
        }
    }

    func testQimenChiefEnvoyAndGodDoorMarkers() throws {
        let chart = try XCTUnwrap(QimenEngine.chart(ju: 1, yang: true, hourStem: "甲", hourBranch: "子"))
        let chief = ProfessionalQimenSubjectEvidence.markers(.career)[1]
        let envoy = ProfessionalQimenSubjectEvidence.markers(.travel)[0]
        let dispute = ProfessionalQimenSubjectEvidence.markers(.dispute)
        for (number, palace) in chart.palaces {
            XCTAssertEqual(chief.matches(number, palace, chart), number == chart.zhiFuPalace)
            XCTAssertEqual(envoy.matches(number, palace, chart), number == chart.zhiShiPalace)
            XCTAssertEqual(dispute[0].matches(number, palace, chart), palace.door == "惊")
            XCTAssertEqual(dispute[1].matches(number, palace, chart), palace.god == "白虎")
        }
    }

    // MARK: - ProfessionalZiweiPeriodEvidence limits

    private func ziweiChart() throws -> ZiweiChart {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 28800)!
        let birth = try XCTUnwrap(calendar.date(from: DateComponents(year: 1990, month: 8, day: 15, hour: 12)))
        return ZiweiEngine.chart(clock: birth, gender: "M", longitude: nil)
    }

    func testZiweiPeriodYearAndMonthBoundaries() throws {
        let chart = try ziweiChart()
        XCTAssertThrowsError(try ProfessionalZiweiPeriodEvidence.facts(chart: chart, year: 1949, lunarMonth: 1))
        XCTAssertThrowsError(try ProfessionalZiweiPeriodEvidence.facts(chart: chart, year: 2026, lunarMonth: 0))
        let birthYear = try ProfessionalZiweiPeriodEvidence.facts(chart: chart, year: 1990, lunarMonth: 1)
        XCTAssertEqual(birthYear.filter { $0.id.hasPrefix("period_map_") }.count, 12)
        XCTAssertEqual(Set(birthYear.map(\.id)).count, birthYear.count)
        // Age 1 precedes every decadal range (first starts at the bureau age):
        // the missing decade must be stated, never inferred.
        let byID = Dictionary(uniqueKeysWithValues: birthYear.map { ($0.id, $0.value) })
        XCTAssertTrue(byID["period_decade"]?.contains("无唯一匹配") == true)
        XCTAssertTrue(byID["period_overlap"]?.contains("不推断") == true)
        XCTAssertTrue(birthYear.allSatisfy { !$0.id.hasPrefix("period_decade_") })
    }

    func testZiweiPeriodDecadeRowsAreConsistent() throws {
        let chart = try ziweiChart()
        for year in [1990, 2026, 2100] {
            let rows = try ProfessionalZiweiPeriodEvidence.facts(chart: chart, year: year, lunarMonth: 12)
            let byID = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0.value) })
            let decadeMutagens = rows.filter { $0.id.hasPrefix("period_decade_") }
            if byID["period_decade"]?.contains("无唯一匹配") == true {
                XCTAssertTrue(decadeMutagens.isEmpty, "\(year)")
                XCTAssertTrue(byID["period_overlap"]?.contains("不推断") == true, "\(year)")
            } else {
                XCTAssertEqual(decadeMutagens.count, 4, "\(year)")
                XCTAssertTrue(byID["period_overlap"]?.contains("大限宫") == true, "\(year)")
            }
        }
    }

    // MARK: - Heading adapter

    func testHeadingAdapterRejectsInvalidSamples() throws {
        for samples in [[Double](), [360], [-1], [.nan], [.infinity]] {
            XCTAssertThrowsError(try ProfessionalEvidenceAdapter.heading(samples), "\(samples)")
        }
        let south = try ProfessionalEvidenceAdapter.heading([180, 180, 180])
        XCTAssertEqual(south.maxDeviation, 0, accuracy: 0.00001)
        XCTAssertEqual(south.mountain, "午")
        XCTAssertEqual(south.opposingMountain, "子")
    }

    // MARK: - Date snapshot owner isolation and horizon range

    @MainActor
    func testDateSnapshotOwnerIsolationAndRange() throws {
        let start = try date(12)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 28800)!
        func item(_ offset: Int) throws -> ZejiView.ZejiItem {
            .init(id: "day\(offset)",
                  date: try XCTUnwrap(calendar.date(byAdding: .day, value: offset, to: start)),
                  monthNum: 12, dayNum: 12 + offset, weekInChinese: "周六",
                  lunarTitle: "初一", ganZhiZhiXing: "甲子",
                  yiLine: "宜：交易", jiLine: "忌：无", isSpecial: false)
        }
        let ownerA = UUID(), ownerB = UUID()
        let items = try (0...4).map(item)
        func snapshot(owner: UUID?, horizon: Int = 7, candidates: [ZejiView.ZejiItem]? = nil)
            -> DateEvidence.Snapshot {
            ProfessionalEvidenceAdapter.dates(candidates ?? items, event: "交易", owner: owner,
                                              receipt: "口径", start: start, horizon: horizon)
        }
        // Order of the requested ids is preserved.
        let selected = try DateEvidence.compare(snapshot(owner: ownerA), ids: ["day2", "day0"],
                                                event: "交易", owner: ownerA, receipt: "口径")
        XCTAssertEqual(selected.map(\.id), ["day2", "day0"])
        // Another owner, or no owner, cannot read owner A's snapshot (and vice versa).
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(owner: ownerA), ids: ["day0", "day1"],
                                                      event: "交易", owner: ownerB, receipt: "口径"))
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(owner: ownerA), ids: ["day0", "day1"],
                                                      event: "交易", owner: nil, receipt: "口径"))
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(owner: nil), ids: ["day0", "day1"],
                                                      event: "交易", owner: ownerA, receipt: "口径"))
        XCTAssertNoThrow(try DateEvidence.compare(snapshot(owner: nil), ids: ["day0", "day1"],
                                                  event: "交易", owner: nil, receipt: "口径"))
        // Context and selection-size guards.
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(owner: ownerA), ids: ["day0", "day1"],
                                                      event: "开市", owner: ownerA, receipt: "口径"))
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(owner: ownerA), ids: ["day0"],
                                                      event: "交易", owner: ownerA, receipt: "口径"))
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(owner: ownerA),
                                                      ids: items.map(\.id),
                                                      event: "交易", owner: ownerA, receipt: "口径"))
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(owner: ownerA), ids: ["day0", "day0"],
                                                      event: "交易", owner: ownerA, receipt: "口径"))
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(owner: ownerA), ids: ["day0", "missing"],
                                                      event: "交易", owner: ownerA, receipt: "口径"))
        // Horizon must be 7/30/90 and candidates must lie inside [start, start+horizon).
        XCTAssertThrowsError(try DateEvidence.compare(snapshot(owner: ownerA, horizon: 8),
                                                      ids: ["day0", "day1"],
                                                      event: "交易", owner: ownerA, receipt: "口径"))
        let atEnd = try snapshot(owner: ownerA, candidates: [item(0), item(7)])
        XCTAssertThrowsError(try DateEvidence.compare(atEnd, ids: ["day0", "day7"],
                                                      event: "交易", owner: ownerA, receipt: "口径"))
        let withinThirty = try snapshot(owner: ownerA, horizon: 30, candidates: [item(0), item(29)])
        XCTAssertNoThrow(try DateEvidence.compare(withinThirty, ids: ["day0", "day29"],
                                                  event: "交易", owner: ownerA, receipt: "口径"))
    }
}
