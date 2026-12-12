import XCTest
import LunarSwift
@testable import Kanyu

final class ProfessionalZiweiPeriodTests: XCTestCase {
    private func chart() throws -> ZiweiChart {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 28800)!
        let date = try XCTUnwrap(calendar.date(from: DateComponents(year: 1990, month: 8, day: 15, hour: 12)))
        return ZiweiEngine.chart(clock: date, gender: "M", longitude: nil)
    }
    func testNativeYearAndAllMonths() throws {
        let c = try chart()
        let solar = Solar.fromYmdHms(year: 2026, month: 7, day: 1, hour: 12, minute: 0)
        let gan = solar.lunar.yearGanIndex
        let branch = solar.lunar.yearZhiIndex % 12
        let age = 2026 - c.birthYear + 1
        let xiao = ZiweiCore.xiaoxian(birthYearBranch: c.birthYearBranch, age: age, isMale: c.isMale)
        for m in 1...12 {
            let rows = try ProfessionalZiweiPeriodEvidence.facts(chart: c, year: 2026, lunarMonth: m)
            let byID = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0.value) })
            XCTAssertEqual(byID["period_year"], c.palaces[branch].name)
            XCTAssertEqual(byID["period_xiao"], c.palaces[xiao].name)
            XCTAssertEqual(byID["period_month"], "农历\(m)月 · " + c.palaces[ZiweiCore.monthPalace(c, year: 2026, lunarMonth: m)].name)
            let monthStem = String(ZiweiCore.TG[((gan % 5) * 2 + 2 + m - 1) % 10])
            for mutation in ZiweiCore.mutagens(ofStem: monthStem) {
                let target = ZiweiCore.palaceOf(c, star: mutation.star)?.name ?? "原引擎未定位"
                XCTAssertEqual(byID["period_monthly_" + mutation.kind], mutation.star + " → " + target)
            }
            XCTAssertEqual(rows.filter { $0.id.hasPrefix("period_map_") }.count, 12)
        }
    }
    func testInvalidPeriods() throws {
        let c = try chart()
        XCTAssertThrowsError(try ProfessionalZiweiPeriodEvidence.facts(chart: c, year: 1989, lunarMonth: 1))
        XCTAssertThrowsError(try ProfessionalZiweiPeriodEvidence.facts(chart: c, year: 2026, lunarMonth: 13))
        XCTAssertThrowsError(try ProfessionalZiweiPeriodEvidence.facts(chart: c, year: 2101, lunarMonth: 1))
    }
}
