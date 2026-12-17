import XCTest
@testable import Kanyu

final class ProfessionalBuild670Tests: XCTestCase {
    // 670 玄理阁五图 UI 第二批：八字页令牌（期望手算）
    func testXuanBaziTokens() {
        // 头图高 132（矮于首页 168，八字页信息密度高）、大运卡宽 92
        XCTAssertEqual(KanyuV6.Xuan.baziHeroHeight, 132)
        XCTAssertEqual(KanyuV6.Xuan.dayunCardWidth, 92)
        // 参考图 02-bazi 页签：排盘/命局/大运/十神/五行/综合共 6
        XCTAssertEqual(KanyuV6.Xuan.baziTabCount, 6)
        // 大运横滑一屏约露 3 张半：92*3+10*2=296 < 屏宽约 390
        XCTAssertLessThan(KanyuV6.Xuan.dayunCardWidth * 3 + 20, 390)
        // 669 首页令牌不回退
        XCTAssertEqual(KanyuV6.Xuan.heroHeight, 168)
        XCTAssertEqual(KanyuV6.Xuan.quadCount, 4)
    }
}
