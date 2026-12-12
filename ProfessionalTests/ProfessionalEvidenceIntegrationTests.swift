import XCTest
@testable import Kanyu
import KanyuQimenEvidence
import KanyuSiteDateEvidenceKit

final class ProfessionalEvidenceIntegrationTests: XCTestCase {
    func testBaziGoldenInputs() throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "golden_charts", withExtension: "json"))
        let cases = try JSONDecoder().decode([GoldenChartsTests.Golden].self, from: Data(contentsOf: url))
        XCTAssertEqual(cases.count, 12)
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd HH:mm"; fmt.timeZone = TimeZone(secondsFromGMT: 28800)
        for g in cases {
            let chart = BaziEngine.paipan(clock: try XCTUnwrap(fmt.date(from: g.datetime)), gender: g.gender, longitude: g.lon)
            let evidence = try ProfessionalEvidenceAdapter.bazi(chart)
            XCTAssertEqual(evidence.pillars, chart.pillars, g.name)
            XCTAssertEqual(evidence.elementPercents, chart.wuxingPercents, g.name)
            XCTAssertEqual(evidence.totalOccurrences, 3 + chart.hideGan.reduce(0) { $0 + $1.count }, g.name)
            for pair in evidence.pairs {
                XCTAssertEqual(pair.relation, BaziTables.relationFull(chart.pillars[pair.first].last!, chart.pillars[pair.second].last!)?.0, g.name)
            }
        }
    }
    func testZiweiGoldenAllPalaces() throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "ziwei_golden", withExtension: "json"))
        let cases = try JSONDecoder().decode([ZiweiGoldenTests.Golden].self, from: Data(contentsOf: url))
        XCTAssertEqual(cases.count, 14)
        let dz = Array("子丑寅卯辰巳午未申酉戌亥")
        for g in cases {
            let chart = ZiweiCore.compute(yearStem: g.lunar.yearStem.first!, yearBranch: dz.firstIndex(of: g.yearBranch.first!)!,
                month: g.lunar.leap ? min(g.lunar.month + 1, 12) : g.lunar.month, day: g.lunar.day,
                hourBranch: g.ti, isMale: g.gender == "男")
            for focus in 0..<12 {
                let result = try ProfessionalEvidenceAdapter.ziwei(chart, focus: focus)
                XCTAssertEqual(result.focus.name, chart.palaces[focus].name)
                XCTAssertEqual(result.focus.decadal, chart.palaces[focus].decadal)
                XCTAssertEqual(result.opposite.branch, (focus + 6) % 12)
                XCTAssertEqual(result.trines.map(\.branch), [(focus + 4) % 12, (focus + 8) % 12])
                XCTAssertEqual(result.flights.map { $0.kind + $0.star + $0.target },
                    ZiweiCore.flyFrom(chart, branch: focus).map { $0.kind + $0.star + $0.target })
            }
        }
    }
    func testQimenRealEngine() throws {
        let a = try XCTUnwrap(QimenEngine.chart(ju: 1, yang: true, hourStem: "甲", hourBranch: "子"))
        let b = try XCTUnwrap(QimenEngine.chart(ju: 1, yang: true, hourStem: "乙", hourBranch: "丑"))
        let x = ProfessionalEvidenceAdapter.qimen(a, receipt: "拆补法·恒寄坤二·布暗干")
        let y = ProfessionalEvidenceAdapter.qimen(b, receipt: "拆补法·恒寄坤二·布暗干")
        XCTAssertNil(try QimenEvidence.selected(x, palace: 5).heaven)
        for n in 1...9 {
            let row = try QimenEvidence.selected(x, palace: n)
            XCTAssertEqual(row.hostedStar, a.palaces[n]?.hostedStar)
            XCTAssertEqual(row.hostedStem, a.palaces[n]?.hostedTianStem)
            XCTAssertEqual(row.door, a.palaces[n]?.door)
        }
        XCTAssertTrue(try QimenEvidence.compare(x, y).contains { !$0.fields.isEmpty })
        XCTAssertTrue(try QimenEvidence.compare(x, x).allSatisfy { $0.fields.isEmpty })
    }
    func testNativeCompassAndFlyingStars() throws {
        let heading = try ProfessionalEvidenceAdapter.heading([359, 1])
        XCTAssertEqual(heading.maxDeviation, 1, accuracy: 0.00001)
        XCTAssertEqual(heading.mountain, "子")
        XCTAssertEqual(heading.opposingMountain, "午")
        let chart = FengshuiEngine.chart(period: 9, sitMountain: "子", sitPalace: "坎", faceMountain: "午", facePalace: "离")
        let rows = try ProfessionalEvidenceAdapter.site(chart, annualYear: 2026)
        XCTAssertEqual(rows.count, 9)
        for row in rows {
            XCTAssertEqual(row.base, chart.base[row.name])
            XCTAssertEqual(row.mountain, chart.mtn[row.name])
            XCTAssertEqual(row.facing, chart.face[row.name])
        }
        XCTAssertEqual(rows.first { $0.name == "中" }?.annual, 1)
    }
    @MainActor
    func testDateAdapterNativeAlmanacFields() throws {
        let owner = UUID()
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(secondsFromGMT: 28800)!
        let start = try XCTUnwrap(cal.date(from: DateComponents(year: 2026, month: 12, day: 12)))
        let dates = (0..<2).compactMap { cal.date(byAdding: .day, value: $0, to: start) }
        let items = dates.enumerated().map { i, date -> ZejiView.ZejiItem in
            let info = AlmanacLunarCache.dayInfo(for: date)
            return .init(id: "day\(i)", date: date, monthNum: 12, dayNum: 12+i,
                weekInChinese: info.weekInChinese, lunarTitle: info.dayInChinese,
                ganZhiZhiXing: info.dayInGanZhi, yiLine: "宜：" + info.dayYi.joined(separator: " "),
                jiLine: "忌：" + info.dayJi.joined(separator: " "), isSpecial: false)
        }
        let snapshot = ProfessionalEvidenceAdapter.dates(items, event: "对照测试", owner: owner, receipt: "原始黄历字段",
            start: start, horizon: 7)
        let selected = try DateEvidence.compare(snapshot, ids: items.map(\.id), event: "对照测试", owner: owner, receipt: "原始黄历字段")
        XCTAssertEqual(selected.map(\.yi), items.map(\.yiLine))
        XCTAssertEqual(selected.map(\.ji), items.map(\.jiLine))
        XCTAssertThrowsError(try DateEvidence.compare(snapshot, ids: items.map(\.id), event: "对照测试", owner: UUID(), receipt: "原始黄历字段"))
    }
}
