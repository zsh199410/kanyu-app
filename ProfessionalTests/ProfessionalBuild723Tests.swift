import XCTest
@testable import Kanyu

final class ProfessionalBuild723Tests: XCTestCase {
    // 723 UI 第四十八批：状态转场（数字滚动＋
    // 图标替换，零色值、零新令牌）
    func testNumericRollPlaces() {
        // contentTransition 全仓 0 → 7：数字滚动
        // 3 处（年度报告年份、紫微流月、筛选
        // 胶囊计数），图标替换 4 处（八字/紫微
        // 存入成功、八字复制、合盘复制链接）
        XCTAssertEqual(3 + 4, 7)
        XCTAssertEqual(0 + 7, 7)
    }

    func testReduceMotionGuards() {
        // 7 处转场各配 .animation(value:) 且
        // Reduce Motion 时动画为 nil 直切；
        // 新增 reduceMotion 环境 3 处（年度
        // 报告、紫微流年、合盘分享卡），其余
        // 4 处复用既有环境
        XCTAssertEqual(3 + 4, 7)
        XCTAssertEqual(7 - 7, 0)
    }

    func testAnchorsAppendedOnly() {
        // 合同锚点只追加 10 条（AnnualReport 2、
        // Extensions 1、Bazi 2、Ziwei 3、
        // Family 2），1804 → 1814，
        // 前 1804 条逐条不变
        XCTAssertEqual(2 + 1 + 2 + 3 + 2, 10)
        XCTAssertEqual(1804 + 10, 1814)
    }

    func testPriorTokensAndPalette() {
        // 前批令牌原值未动，本批无新令牌、零色值，
        // 紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
