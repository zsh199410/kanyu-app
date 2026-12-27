import XCTest
@testable import Kanyu

final class ProfessionalBuild690Tests: XCTestCase {
    // 690 UI 第十五批：搜索与筛选层
    // （搜索栏/筛选胶囊令牌、解读页手搓铬层对齐组件、
    // 无结果空态清除动作；期望手算，不改检索口径/色值）
    func testSearchBarShadowTokens() {
        // 搜索栏柔影半径 6＝spaceS-2、纵移 2＝noteLineSpacing、
        // 不透明度 0.04（手算，与 689 前裸值等值）
        XCTAssertEqual(KanyuV6.Metric.searchShadowRadius, 6)
        XCTAssertEqual(KanyuV6.Metric.searchShadowRadius,
                       KanyuV6.Metric.spaceS - 2)
        XCTAssertEqual(KanyuV6.Metric.searchShadowY,
                       KanyuV6.Typography.noteLineSpacing)
        XCTAssertEqual(KanyuV6.Metric.searchShadowOpacity, 0.04,
                       accuracy: 0.0001)
    }

    func testFilterCountOpacity() {
        // 筛选计数 dimming 0.85，与按下态 0.92 差 0.07
        // 恰为浅色卡影不透明度（手算）
        XCTAssertEqual(KanyuV6.Metric.filterCountOpacity, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.pressedOpacity
                       - KanyuV6.Metric.filterCountOpacity,
                       KanyuV6.Metric.cardShadowOpacityLight,
                       accuracy: 0.0001)
    }

    func testSearchChromeGeometry() {
        // 搜索栏/筛选胶囊最小高与触控目标同为 44；
        // 胶囊横内距 spaceM 16 为徽章内距 10 的 1.6 倍（手算）
        XCTAssertEqual(KanyuV6.Metric.fieldMinHeight,
                       KanyuV6.Metric.minimumHitTarget)
        XCTAssertEqual(KanyuV6.Metric.spaceM
                       / KanyuV6.Metric.badgePaddingH, 1.6,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.hairline, 0.7,
                       accuracy: 0.0001)
    }

    func testPriorTokensAndPaletteUnchanged() {
        // 690 只加搜索/筛选令牌，689 图表/688 列表原值未动；
        // 零色值改动，紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Metric.chartBarHeight, 10)
        XCTAssertEqual(KanyuV6.Metric.listRowMinHeight, 52)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
