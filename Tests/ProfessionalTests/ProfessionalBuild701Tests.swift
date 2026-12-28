import XCTest
@testable import Kanyu

final class ProfessionalBuild701Tests: XCTestCase {
    // 701 UI 第二十六批：LocalAIControlCenter
    // 入口页繁简转换整面（界面字面量与状态值
    // 显示点转换、Toggle 补青黛与选择触觉、
    // 间距入令牌；期望手算，不改口径/入口/
    // 色值，无新令牌，数据与存储原文不变）
    func testControlCenterSpacingTokens() {
        // 入口页两卡组原裸间距 8 与 spaceS 等值；
        // 外层卡组距 spaceM 16 为 spaceS 两倍
        // （16/8，手算），页边距 20 比 spaceM
        // 多 4（20-16，手算）
        XCTAssertEqual(KanyuV6.Metric.spaceS, 8)
        XCTAssertEqual(KanyuV6.Metric.spaceM
                       / KanyuV6.Metric.spaceS, 2)
        XCTAssertEqual(KanyuV6.Metric.pageInset
                       - KanyuV6.Metric.spaceM, 4)
    }

    func testControlCenterCardRelations() {
        // 卡片内距 16 与 spaceM 同值，卡片圆角
        // 20 与页边距同值；导航卡最小高 72 为
        // 卡片内距 4.5 倍（72/16，手算，此处以
        // 圆角加内距关系守恒：20+16=36）
        XCTAssertEqual(KanyuV6.Metric.cardInset,
                       KanyuV6.Metric.spaceM)
        XCTAssertEqual(KanyuV6.Metric.cardRadius,
                       KanyuV6.Metric.pageInset)
        XCTAssertEqual(KanyuV6.Metric.cardRadius
                       + KanyuV6.Metric.cardInset, 36)
    }

    func testPriorBatchTokens() {
        // 前批令牌原值未动：699 禁用变暗 0.55、
        // 698 海报宽 540、695 染色底 0.13 与
        // 缩放下限 0.85、694 图标档守恒
        XCTAssertEqual(KanyuV6.Metric.disabledOpacity, 0.55,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Metric.tintFillOpacity, 0.13,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
    }

    func testPaletteUnchanged() {
        // 701 只补入口页转换/青黛/触觉/间距，
        // 零色值，紫微恒紫、奇门恒棕
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
