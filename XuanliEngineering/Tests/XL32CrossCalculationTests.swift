import XCTest
@testable import XuanliEngineering

final class XL32CrossCalculationTests:XCTestCase {
    @MainActor func testTwoOwnersAndNumericRuleFeatures()throws {
        let a=XLProfile(id:UUID(),name:"Cross fixture"),b=XLProfile(id:UUID(),name:"Cross fixture")
        let d=try XCTUnwrap(XL22Model.parseClock("1990-01-01 12:00"))
        let e=try XCTUnwrap(XL22Model.parseClock("1993-06-15 08:00"))
        let x=XL22Birth(owner:a.id,clock:d,gender:"M",longitude:nil)
        let y=XL22Birth(owner:b.id,clock:e,gender:"F",longitude:107.8)
        XCTAssertThrowsError(try XL32CrossCalculation.calculate(profile:a,birth:y))
        let first=try XL32CrossCalculation.calculate(profile:a,birth:x)
        let second=try XL32CrossCalculation.calculate(profile:b,birth:y)
        XCTAssertEqual(first.owner,a.id);XCTAssertEqual(second.owner,b.id)
        XCTAssertNotEqual(first.pillars,second.pillars)
        XCTAssertEqual(first,try XL32CrossCalculation.calculate(profile:a,birth:x))
        for (receipt,input) in [(first,x),(second,y)] {
            let bz=BaziEngine.paipan(clock:input.clock,gender:input.gender,longitude:input.longitude)
            let zw=ZiweiEngine.chart(clock:input.clock,gender:input.gender,longitude:input.longitude)
            XCTAssertEqual(receipt.pillars,bz.pillars)
            let ten=bz.stemShiShen+bz.hideShiShen.flatMap{$0}
            for (key,names) in [("guan",["正官","七杀"]),("yin",["正印","偏印"]),("shi",["食神","伤官"]),("cai",["正财","偏财"])] {
                XCTAssertEqual(receipt.counts[key],ten.filter{names.contains($0)}.count)
            }
            let palace=try XCTUnwrap(zw.palaces.first{$0.name=="官禄"})
            XCTAssertEqual(receipt.stars["guan"],palace.majors.map(\.star))
            XCTAssertEqual(receipt.stars["quan"],(palace.majors+palace.minors).filter{$0.mutagen=="权"}.map(\.star))
            XCTAssertEqual(receipt.weakestElementPercent,bz.wuxingPercents.min())
            XCTAssertEqual(Set(receipt.kinds.keys),Set(["career","wealth","love","health"]))
            XCTAssertTrue(receipt.kinds.values.allSatisfy{["tongPin","huBu","fenQi"].contains($0)})
        }
    }
    @MainActor func testRejectInvalidInputAndMalformedChart()throws {
        let p=XLProfile(id:UUID(),name:"Cross fixture")
        let d=try XCTUnwrap(XL22Model.parseClock("1990-01-01 12:00"))
        XCTAssertThrowsError(try XL32CrossCalculation.calculate(profile:p,birth:XL22Birth(owner:p.id,clock:d,gender:"invalid",longitude:nil)))
        XCTAssertThrowsError(try XL32CrossCalculation.calculate(profile:p,birth:XL22Birth(owner:p.id,clock:d,gender:"M",longitude:181)))
        var bz=BaziEngine.paipan(clock:d,gender:"M",longitude:nil)
        let zw=ZiweiEngine.chart(clock:d,gender:"M",longitude:nil)
        bz.wuxingPercents=[]
        XCTAssertThrowsError(try XL32CrossCalculation.features(owner:p.id,bz:bz,zw:zw))
    }
}
