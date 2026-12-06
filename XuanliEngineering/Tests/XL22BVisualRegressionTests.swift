import XCTest
import UIKit
@testable import XuanliEngineering

final class XL22BVisualRegressionTests:XCTestCase {
    @MainActor func testHomeEntranceArtworkIsPresentAndDistinct() throws {
        let names=["XL22HomeCardBazi","XL22HomeCardOverview","XL22HomeCardAnnual","XL22HomeCardReading","XL22HomeCardCrane"]
        var unique=Set<Data>()
        for name in names {
            let image=try XCTUnwrap(UIImage(named:name),name)
            XCTAssertGreaterThan(image.size.width,0)
            XCTAssertGreaterThan(image.size.height,0)
            let bytes=try XCTUnwrap(image.pngData(),name)
            XCTAssertTrue(unique.insert(bytes).inserted,name)
        }
    }
    // Preserve the historical asset regression above; independently check
    // the actual asset names used by the current seven home entrance cards.
    @MainActor func testCurrentHomeArtworkIsPresentAndDistinct() throws {
        let names=["XL22HomeCoreWaterfall","XL22HomeCoreMountains","XL22HomeCardOverview","XL22HomeCardAnnual",
                   "XL22HomeCardCrane","XL22HomeRedPlum","XL22HomeGeneral",
                   "XL22HomeWellness","XL22HomePersonalChart","XL22HomeTaijiMedallion"]
        var unique=Set<Data>()
        for name in names {
            let image=try XCTUnwrap(UIImage(named:name),name)
            XCTAssertGreaterThan(image.size.width,0,name)
            XCTAssertGreaterThan(image.size.height,0,name)
            let bytes=try XCTUnwrap(image.pngData(),name)
            XCTAssertTrue(unique.insert(bytes).inserted,name)
        }
        XCTAssertEqual(unique.count,names.count)
    }
    @MainActor func testLandscapePreviewIsIndependentWideArtwork() throws {
        let preview=try XCTUnwrap(UIImage(named:"XL22HomeLandscapePreview"))
        XCTAssertGreaterThan(preview.size.height,0)
        XCTAssertGreaterThan(preview.size.width / preview.size.height,1.6)
        let night=try XCTUnwrap(UIImage(named:"XL22HomeArt"))
        XCTAssertNotEqual(try XCTUnwrap(preview.pngData()),try XCTUnwrap(night.pngData()))
    }
    @MainActor func testOriginalSunriseHeaderIsPresentAndIndependent() throws {
        let image=try XCTUnwrap(UIImage(named:"XL22HomeSunriseHeader"))
        let pixels=try XCTUnwrap(image.cgImage)
        XCTAssertEqual(pixels.width,2172)
        XCTAssertEqual(pixels.height,724)
        let preview=try XCTUnwrap(UIImage(named:"XL22HomeLandscapePreview"))
        XCTAssertNotEqual(try XCTUnwrap(image.pngData()),try XCTUnwrap(preview.pngData()))
    }
    @MainActor func testReportedHourUsesActualEarthPalace() throws {
        let date=try XCTUnwrap(XL22Model.parseClock("2026-12-06 07:43"))
        let row=XL22QimenInput(owner:UUID(),clock:date,longitude:nil,method:"chaibu",jigong:"kun2",angan:true)
        let result=try XCTUnwrap(XL22QimenResult.compute(row))
        guard case .hour(let c)=result else {XCTFail("Expected time chart");return}
        XCTAssertEqual(c.pillars,["丙午","己亥","甲寅","戊辰"])
        XCTAssertFalse(c.yang)
        XCTAssertEqual(c.ju,8)
        let leader=try XCTUnwrap(QimenEngine.xunShou(hourPillar:c.pillars[3]))
        XCTAssertEqual(leader.xun,"甲子")
        XCTAssertEqual(leader.dun,"戊")
        XCTAssertEqual(c.xunShou,leader.xun)
        XCTAssertEqual(c.palaces[8]?.diStem,"戊")
        XCTAssertEqual(c.kongWang,"戌亥")
        XCTAssertEqual(c.zhiFuStar,QimenEngine.baseStar[8])
        XCTAssertEqual(c.zhiShiDoor,QimenEngine.baseDoor[8])
        XCTAssertEqual(c.zhiFuStar,"任")
        XCTAssertEqual(c.zhiShiDoor,"生")
        let header=XL22QimenHeader(chart:c)
        XCTAssertEqual(header.summary,"值符 任 · 值使 生 · 旬空 戌亥")
        XCTAssertEqual(header.origin,"旬首 甲子 · 遁干 戊 · 地盘 艮8宫")
    }
    func testSameXunDifferentJuDoesNotImplySameStarDoor() throws {
        let a=try XCTUnwrap(QimenEngine.chart(ju:1,yang:false,hourStem:"戊",hourBranch:"辰"))
        let b=try XCTUnwrap(QimenEngine.chart(ju:8,yang:false,hourStem:"戊",hourBranch:"辰"))
        XCTAssertEqual(a.xunShou,b.xunShou)
        XCTAssertEqual(a.kongWang,b.kongWang)
        XCTAssertEqual(a.zhiFuStar,"蓬")
        XCTAssertEqual(a.zhiShiDoor,"休")
        XCTAssertEqual(b.zhiFuStar,"任")
        XCTAssertEqual(b.zhiShiDoor,"生")
    }
}
