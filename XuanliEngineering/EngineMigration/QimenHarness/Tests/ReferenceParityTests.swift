import XCTest
@testable import XLQimenHarness
@testable import XLQimenReference

final class ReferenceParityTests:XCTestCase {
    func testReferenceParity() throws {
        let p=XLParity()
        let modes=XLQimenHarness.QimenJigong.allCases
        let stems=XLQimenHarness.QimenEngine.stems, branches=XLQimenHarness.QimenEngine.branches
        for ju in 1...9 { for yang in [false,true] { for mode in modes { for i in 0..<60 {
            let refMode=try XCTUnwrap(XLQimenReference.QimenJigong(rawValue:mode.rawValue))
            let before=Date()
            let a=try XCTUnwrap(XLQimenHarness.QimenEngine.chart(ju:ju,yang:yang,hourStem:stems[i%10],hourBranch:branches[i%12],jigong:mode))
            let b=try XCTUnwrap(XLQimenReference.QimenEngine.chart(ju:ju,yang:yang,hourStem:stems[i%10],hourBranch:branches[i%12],jigong:refMode))
            let after=Date()
            XCTAssertTrue((before...after).contains(a.date));XCTAssertTrue((before...after).contains(b.date))
            p.compare(a,b,label:"direct.\(ju).\(yang).\(mode.rawValue).\(i)",ignore:["root.date"])
            p.compare(a.receiptText(),b.receiptText(),label:"receipt.\(ju).\(yang).\(mode.rawValue).\(i)")
        } } } }
        let fmt=DateFormatter();fmt.locale=Locale(identifier:"en_US_POSIX");fmt.dateFormat="yyyy-MM-dd HH:mm";fmt.timeZone=TimeZone(secondsFromGMT:28800)
        for text in ["2026-10-17 08:00","2026-11-07 08:00","2024-12-26 23:30","2026-06-18 08:00"] {
            let date=try XCTUnwrap(fmt.date(from:text))
            for lon:Double? in [nil,107.8] {
                for mode in modes {
                    let refMode=try XCTUnwrap(XLQimenReference.QimenJigong(rawValue:mode.rawValue))
                    for angan in [true,false] {
                        p.compare(XLQimenHarness.QimenEngine.chart(for:date,longitude:lon,jigong:mode,angan:angan),XLQimenReference.QimenEngine.chart(for:date,longitude:lon,jigong:refMode,angan:angan),label:"clock.\(text).\(mode).\(angan).\(String(describing:lon))")
                        p.compare(XLQimenHarness.QimenEngine.zhiyunChart(for:date,jigong:mode,angan:angan,longitude:lon),XLQimenReference.QimenEngine.zhiyunChart(for:date,jigong:refMode,angan:angan,longitude:lon),label:"zhiyun.\(text).\(mode).\(angan).\(String(describing:lon))")
                    }
                }
                p.compare(XLQimenHarness.QimenEngine.rijiaChart(for:date,longitude:lon),XLQimenReference.QimenEngine.rijiaChart(for:date,longitude:lon),label:"rijia.\(text).\(String(describing:lon))")
            }
        }
        p.compare(XLQimenHarness.QimenCases.all,XLQimenReference.QimenCases.all,label:"frozen-cases")
        p.compare(XLQimenHarness.QimenGlossary.doors,XLQimenReference.QimenGlossary.doors,label:"glossary-doors")
        p.finish()
    }
}
