import XCTest
@testable import XLZiweiHarness
@testable import XLZiweiReference

final class ReferenceParityTests:XCTestCase {
    func testReferenceParity() throws {
        let p=XLParity()
        let url=try XCTUnwrap(Bundle(for:Self.self).url(forResource:"ziwei_golden",withExtension:"json"))
        let rows=try JSONDecoder().decode([ZiweiGoldenTests.Golden].self,from:Data(contentsOf:url))
        XCTAssertEqual(rows.count,14)
        let dz=Array("子丑寅卯辰巳午未申酉戌亥")
        for row in rows {
            let month=row.lunar.leap ? min(row.lunar.month+1,12):row.lunar.month
            let branch=try XCTUnwrap(dz.firstIndex(of:row.yearBranch.first!))
            let a=XLZiweiHarness.ZiweiCore.compute(yearStem:row.lunar.yearStem.first!,yearBranch:branch,month:month,day:row.lunar.day,hourBranch:row.ti,isMale:row.gender=="男")
            let b=XLZiweiReference.ZiweiCore.compute(yearStem:row.lunar.yearStem.first!,yearBranch:branch,month:month,day:row.lunar.day,hourBranch:row.ti,isMale:row.gender=="男")
            p.compare(a,b,label:row.name)
            p.compare(XLZiweiHarness.ZiweiReading.cards(chart:a),XLZiweiReference.ZiweiReading.cards(chart:b),label:row.name+".reading")
            p.compare(XLZiweiHarness.ZiweiCore.selfTransforms(a),XLZiweiReference.ZiweiCore.selfTransforms(b),label:row.name+".self")
            for i in 0..<12 { p.compare(XLZiweiHarness.ZiweiCore.flyFrom(a,branch:i),XLZiweiReference.ZiweiCore.flyFrom(b,branch:i),label:row.name+".fly.\(i)") }
        }
        let d=UserDefaults.standard
        let keys=["ziweiLeapNext","ziweiLateZiNext"]
        let previous=keys.map{d.object(forKey:$0)}
        defer { for (i,k) in keys.enumerated(){if let v=previous[i]{d.set(v,forKey:k)}else{d.removeObject(forKey:k)}} }
        let fmt=DateFormatter();fmt.locale=Locale(identifier:"en_US_POSIX");fmt.dateFormat="yyyy-MM-dd HH:mm";fmt.timeZone=TimeZone(secondsFromGMT:28800)
        for leap in [false,true] { for late in [false,true] {
            d.set(leap,forKey:keys[0]);d.set(late,forKey:keys[1])
            for text in ["2023-03-22 23:30","2000-01-01 12:00","2024-02-10 00:30"] {
                let date=try XCTUnwrap(fmt.date(from:text))
                for lon:Double? in [nil,107.77] {
                    let a=XLZiweiHarness.ZiweiEngine.chart(clock:date,gender:"M",longitude:lon)
                    let b=XLZiweiReference.ZiweiEngine.chart(clock:date,gender:"M",longitude:lon)
                    p.compare(a,b,label:"clock.\(text).\(leap).\(late).\(String(describing:lon))")
                }
            }
        } }
        p.finish()
    }
}
