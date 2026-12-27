import XCTest
@testable import Kanyu

final class ProfessionalBuild700Tests: XCTestCase {
    // 700 UI 第二十五批里程碑：本地问答/Ask 面
    // 繁简转换整面（AskView＋内嵌 Qwen 面板界面
    // 文案转换、Qwen 按钮/进度补青黛、间距入
    // 令牌；期望手算，不改口径/入口/色值，
    // 无新令牌，数据原文与导出不变）
    func testAskSurfaceSpacingTokens() {
        // Qwen 面板原裸间距 8/4/12 与令牌等值：
        // spaceS 8、spaceXS 4、rowGap 12；
        // spaceS 为 spaceXS 两倍（8/4，手算），
        // rowGap 比 spaceS 多 4（12-8，手算）
        XCTAssertEqual(KanyuV6.Metric.spaceS, 8)
        XCTAssertEqual(KanyuV6.Metric.spaceXS, 4)
        XCTAssertEqual(KanyuV6.Metric.rowGap, 12)
        XCTAssertEqual(KanyuV6.Metric.spaceS
                       / KanyuV6.Metric.spaceXS, 2)
        XCTAssertEqual(KanyuV6.Metric.rowGap
                       - KanyuV6.Metric.spaceS, 4)
    }

    func testAskCardRelations() {
        // Ask 卡片内距 16 与 spaceM 同值，页边距
        // 20 比卡片内距多 4（20-16，手算）；
        // 卡片圆角 20 与页边距同值
        XCTAssertEqual(KanyuV6.Metric.cardInset,
                       KanyuV6.Metric.spaceM)
        XCTAssertEqual(KanyuV6.Metric.pageInset
                       - KanyuV6.Metric.cardInset, 4)
        XCTAssertEqual(KanyuV6.Metric.cardRadius,
                       KanyuV6.Metric.pageInset)
    }

    func testMilestonePriorTokens() {
        // 里程碑复扫：699 禁用变暗 0.55、698
        // 海报宽 540、696 纸光 0.35、695 染色底
        // 0.13 与缩放下限 0.85 原值未动
        XCTAssertEqual(KanyuV6.Metric.disabledOpacity, 0.55,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Metric.paperSheenOpacityLight, 0.35,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.tintFillOpacity, 0.13,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
    }

    func testPaletteUnchanged() {
        // 700 只补 Ask 面转换/青黛/间距令牌，
        // 零色值，紫微恒紫、奇门恒棕
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
