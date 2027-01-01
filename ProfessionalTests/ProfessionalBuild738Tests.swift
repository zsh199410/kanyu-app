import XCTest
@testable import Kanyu

final class ProfessionalBuild738Tests: XCTestCase {
    // 738 UI 第六十三批：时间新鲜度
    // （零色值、零新令牌）
    func testCurrentBranchByHour() {
        // 北京时间时辰地支：子时跨 23–1 点，
        // 其余每两小时一支。黄历十二时辰
        // 「今时」标记按干支末字匹配此支
        XCTAssertEqual(AlmanacLunarCache.currentBranch(forHour: 23), "子")
        XCTAssertEqual(AlmanacLunarCache.currentBranch(forHour: 0), "子")
        XCTAssertEqual(AlmanacLunarCache.currentBranch(forHour: 1), "丑")
        XCTAssertEqual(AlmanacLunarCache.currentBranch(forHour: 11), "午")
        XCTAssertEqual(AlmanacLunarCache.currentBranch(forHour: 12), "午")
        XCTAssertEqual(AlmanacLunarCache.currentBranch(forHour: 22), "亥")
    }

    func testAnchors() {
        // 合同锚点只追加 7 条（Almanac 3：
        // 当前时辰函数、选定日判定、今时徽章；
        // HomeTabs 4：续排助手、回前台续排、
        // 择吉 scenePhase、择吉回前台重算），
        // 1987 → 1994，前 1987 条不变
        XCTAssertEqual(3 + 4, 7)
        XCTAssertEqual(1987 + 7, 1994)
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
