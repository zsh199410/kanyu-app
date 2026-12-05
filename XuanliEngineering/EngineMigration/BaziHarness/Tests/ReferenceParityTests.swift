import XCTest
@testable import XLBaziHarness
@testable import XLBaziReference

final class ReferenceParityTests: XCTestCase {
    private func snapshot<T>(_ chart: T) -> [String:String] {
        Dictionary(uniqueKeysWithValues:Mirror(reflecting:chart).children.compactMap { child in
            guard let label=child.label else { return nil }
            return (label,String(reflecting:child.value))
        })
    }
    func testAllStoredFieldsAgainstFrozenReference() throws {
        let url=try XCTUnwrap(Bundle(for:Self.self).url(forResource:"golden_charts",withExtension:"json"))
        let fixtures=try JSONDecoder().decode([GoldenChartsTests.Golden].self,from:Data(contentsOf:url))
        XCTAssertEqual(fixtures.count,12)
        let formatter=DateFormatter()
        formatter.locale=Locale(identifier:"en_US_POSIX")
        formatter.dateFormat="yyyy-MM-dd HH:mm"
        formatter.timeZone=TimeZone(secondsFromGMT:8*3600)
        let defaults=UserDefaults.standard
        let old=defaults.object(forKey:"baziSect")
        defer { if let old { defaults.set(old,forKey:"baziSect") } else { defaults.removeObject(forKey:"baziSect") } }
        var compared=0
        for sect in [1,2] {
            defaults.set(sect,forKey:"baziSect")
            for item in fixtures {
                let date=try XCTUnwrap(formatter.date(from:item.datetime),item.name)
                let actual=XLBaziHarness.BaziEngine.paipan(clock:date,gender:item.gender,longitude:item.lon)
                let reference=XLBaziReference.BaziEngine.paipan(clock:date,gender:item.gender,longitude:item.lon)
                let a=snapshot(actual), b=snapshot(reference)
                let fields=Set(a.keys).union(b.keys).sorted()
                XCTAssertFalse(fields.isEmpty)
                for field in fields {
                    if a[field] != b[field] {
                        print("XL20_PARITY_DIFF case=\(item.name) sect=\(sect) field=\(field) migrated=\(String(describing:a[field])) reference=\(String(describing:b[field]))")
                    }
                    XCTAssertEqual(a[field],b[field],"\(item.name) sect=\(sect) field=\(field)")
                    compared += 1
                }
                XCTAssertEqual(actual.pillars,reference.pillars,item.name)
                XCTAssertEqual(actual.qiyunYear,reference.qiyunYear,item.name)
                for i in 0..<4 { XCTAssertEqual(actual.dayunStartYear(i),reference.dayunStartYear(i),item.name) }
                XCTAssertEqual(XLBaziHarness.BaziEngine.dayPillar(for:date),XLBaziReference.BaziEngine.dayPillar(for:date),item.name)
            }
        }
        print("XL20_PARITY_STORED_FIELD_COMPARISONS \(compared)")
    }
}
