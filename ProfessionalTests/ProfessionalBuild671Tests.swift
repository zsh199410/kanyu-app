import XCTest
@testable import Kanyu

final class ProfessionalBuild671Tests: XCTestCase {
    // 671 玄理阁五图 UI 第三批：紫微页令牌（期望手算）
    func testXuanZiweiTokens() {
        // 头图高 150（介于首页 168 与八字 132 之间）
        XCTAssertEqual(KanyuV6.Xuan.ziweiHeroHeight, 150)
        // 圆盘直径 336：屏宽约 390 - 页边距 20*2 = 350，336 < 350
        XCTAssertEqual(KanyuV6.Xuan.ziweiWheelSize, 336)
        XCTAssertLessThan(KanyuV6.Xuan.ziweiWheelSize, 390 - 40)
        // 参考图 03-ziwei 页签 4（命盘/盘面解析/流年运势/三术合参）
        XCTAssertEqual(KanyuV6.Xuan.ziweiTabCount, 4)
        // 盘式 4（本命盘/大限/流年/流月），每宫扇区 360/12=30 度
        XCTAssertEqual(KanyuV6.Xuan.ziweiModeCount, 4)
        XCTAssertEqual(360 / 12, 30)
        // 669/670 令牌不回退
        XCTAssertEqual(KanyuV6.Xuan.heroHeight, 168)
        XCTAssertEqual(KanyuV6.Xuan.baziTabCount, 6)
    }
}
