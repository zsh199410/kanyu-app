import XCTest
@testable import Kanyu
final class ProfessionalSiteDateFilterTests: XCTestCase {
    func testDateFilters() throws {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(secondsFromGMT: 28800)!
        let sat = try XCTUnwrap(c.date(from: DateComponents(year: 2026, month: 12, day: 12)))
        let mon = try XCTUnwrap(c.date(byAdding: .day, value: 2, to: sat))
        func match(_ d: Date, _ special: Bool, _ yi: [String], _ ji: [String]) -> Bool {
            ProfessionalDateFilter.matches(date: d, nativeSpecial: special, yi: yi, ji: ji,
                event: "交易", secondary: "开市", weekend: true, special: true, avoidJi: true)
        }
        XCTAssertTrue(match(sat, true, ["交易","开市"], []))
        XCTAssertFalse(match(mon, true, ["交易","开市"], []))
        XCTAssertFalse(match(sat, false, ["交易","开市"], []))
        XCTAssertFalse(match(sat, true, ["交易"], []))
        XCTAssertFalse(match(sat, true, ["交易","开市"], ["开市"]))
        XCTAssertFalse(match(sat, true, ["交易","开市"], ["交易"]))
    }
    func testQualityAndOpposite() {
        XCTAssertTrue(ProfessionalSiteQuality.describe(accuracy: 35, spread: 0.8, tilt: 2).contains("建议重测"))
        XCTAssertTrue(ProfessionalSiteQuality.describe(accuracy: -1, spread: -1, tilt: -1).contains("未知"))
        XCTAssertEqual(ProfessionalFloorOrientation(sit: "子", period: 9, year: 2026, receipt: "手选").face, "午")
    }
}
