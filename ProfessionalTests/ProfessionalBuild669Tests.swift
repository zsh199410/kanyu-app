import XCTest
@testable import Kanyu

final class ProfessionalBuild669Tests: XCTestCase {
    // 669 玄理阁五图 UI 第一批：首页令牌（期望手算）
    func testXuanHomeTokens() {
        // 头图高 168、四宫格圆角 20、中央徽章 84、工具格 64
        XCTAssertEqual(KanyuV6.Xuan.heroHeight, 168)
        XCTAssertEqual(KanyuV6.Xuan.gridCardRadius, 20)
        XCTAssertEqual(KanyuV6.Xuan.medallionSize, 84)
        XCTAssertEqual(KanyuV6.Xuan.toolTileSize, 64)
        XCTAssertEqual(KanyuV6.Xuan.homeSectionGap, 18)
        // 参考图 01-home 版式计数：四宫格 4、三色卡 3、工具 7
        XCTAssertEqual(KanyuV6.Xuan.quadCount, 4)
        XCTAssertEqual(KanyuV6.Xuan.trioCount, 3)
        XCTAssertEqual(KanyuV6.Xuan.toolCount, 7)
        // 徽章不遮四宫格文字区：84 < 两卡最小高 104*2+12=220
        XCTAssertLessThan(KanyuV6.Xuan.medallionSize, 220)
    }
}
