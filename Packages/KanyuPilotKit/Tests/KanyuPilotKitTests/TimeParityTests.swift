import Foundation
import XCTest
@testable import KanyuPilotKit

final class TimeParityTests: XCTestCase {
    private func baselineEOT(_ date: Date, calendar: Calendar) -> Double {
        let n = Double(calendar.ordinality(of: .day, in: .year, for: date) ?? 1)
        let b = (360.0 / 365.0 * (n - 81.0)) * Double.pi / 180.0
        return 9.87 * sin(2 * b) - 7.53 * cos(b) - 1.5 * sin(b)
    }
    func testFrozenFormulaParity() throws {
        var samples = 0
        for zone in ["Asia/Shanghai", "America/Los_Angeles", "UTC"] {
            var cal = Calendar(identifier: .gregorian)
            cal.timeZone = try XCTUnwrap(TimeZone(identifier: zone))
            for year in [1900, 1994, 2000, 2024, 2026, 2100] {
                for month in 1...12 {
                    for day in [1, 15, 28] {
                        let date = try XCTUnwrap(cal.date(from: DateComponents(year: year, month: month, day: day, hour: 23, minute: 59)))
                        let eot = baselineEOT(date, calendar: cal)
                        XCTAssertEqual(TrueSolarTime.equationOfTimeMinutes(date, calendar: cal).bitPattern, eot.bitPattern)
                        for longitude in [-180.0, 0.0, 107.8, 120.0, 180.0] {
                            for meridian in [0.0, 120.0] {
                                let corr = (longitude - meridian) * 4.0 + eot
                                XCTAssertEqual(TrueSolarTime.correctionMinutes(clock: date, longitude: longitude, standardMeridian: meridian, calendar: cal).bitPattern, corr.bitPattern)
                                XCTAssertEqual(TrueSolarTime.corrected(clock: date, longitude: longitude, standardMeridian: meridian, calendar: cal), date.addingTimeInterval(corr * 60.0))
                                samples += 1
                            }
                        }
                    }
                }
            }
        }
        XCTAssertEqual(samples, 6480)
        print("PARITY: \(samples) date/longitude/meridian combinations")
    }
    func testFixedBeijingDisplay() throws {
        let f = ISO8601DateFormatter()
        let d = try XCTUnwrap(f.date(from: "2026-12-31T16:30:00Z"))
        XCTAssertEqual(DisplayTimeReceipt.beijing(d), "2027-01-01 00:30（北京时间 UTC+8）")
        XCTAssertEqual(d, f.date(from: "2026-12-31T16:30:00Z"))
    }
}
