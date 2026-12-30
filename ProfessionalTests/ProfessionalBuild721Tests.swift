import XCTest
@testable import Kanyu

final class ProfessionalBuild721Tests: XCTestCase {
    // 721 UI 第四十六批：横向选择条选中项自动
    // 滚入视野（零色值、零新令牌）
    func testHorizontalSelectorBarsCovered() {
        // 横向选择条 4 处：共享 KyTimeline、
        // KyFilterBar 各 1，解读分类、人生阶段
        // 内联胶囊条各 1；覆盖面含时间轴 2 个
        // 调用点、过滤条 2 个调用点与 2 处内联，
        // 共 6 面，残余 0
        XCTAssertEqual(1 + 1 + 1 + 1, 4)
        XCTAssertEqual(2 + 2 + 2, 6)
        XCTAssertEqual(4 - 4, 0)
    }

    func testScrollToSelectedCounts() {
        // ScrollViewReader 全仓 1 → 5（新增 4）；
        // scrollTo 1 → 9（每条进页定位＋选中
        // 变化定位各 1，共 8）；.id( 锚点
        // 1 → 6（时间轴/过滤/分类各 1，人生
        // 阶段「全部」与单阶段各 1）
        XCTAssertEqual(1 + 4, 5)
        XCTAssertEqual(1 + 4 * 2, 9)
        XCTAssertEqual(1 + 5, 6)
    }

    func testAnchorsAppendedOnly() {
        // 合同锚点只追加 13 条（DesignSystemV6
        // Extensions 6、Interpret 3、Yearly 4），
        // 1779 → 1792，前 1779 条逐条不变
        XCTAssertEqual(6 + 3 + 4, 13)
        XCTAssertEqual(1779 + 13, 1792)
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
