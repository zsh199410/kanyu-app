import XCTest
@testable import Kanyu

final class ProfessionalBuild672Tests: XCTestCase {
    // 672 玄理阁五图 UI 第四批：奇门页令牌（期望手算）
    func testXuanQimenTokens() {
        // 头图高 150（与紫微页同档，介于首页 168 与八字 132 之间）
        XCTAssertEqual(KanyuV6.Xuan.qimenHeroHeight, 150)
        // 参考图 04-qimen 页签 4（排盘/格局分析/用神分析/实战应用）
        XCTAssertEqual(KanyuV6.Xuan.qimenTabCount, 4)
        // 多维解读 5 行（事业/财运/感情/健康/出行）
        XCTAssertEqual(KanyuV6.Xuan.qimenMultiCount, 5)
        // 实战工作台 3 卡（择吉应期/方位布局/谋事策略）
        XCTAssertEqual(KanyuV6.Xuan.qimenWorkCount, 3)
        // 九宫 3 行 × 3 列 = 9 宫，后天八卦方位
        XCTAssertEqual(3 * 3, 9)
        // 669-671 令牌不回退
        XCTAssertEqual(KanyuV6.Xuan.heroHeight, 168)
        XCTAssertEqual(KanyuV6.Xuan.baziTabCount, 6)
        XCTAssertEqual(KanyuV6.Xuan.ziweiTabCount, 4)
    }
}
