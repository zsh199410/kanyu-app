import XCTest
@testable import Kanyu

final class ProfessionalBuild702Tests: XCTestCase {
    // 702 UI 第二十七批：繁简最后一面海报画布
    // 界面标签 scriptConverted（四面画布节题/
    // 眉题/柱标/落款/编辑器与导出 chrome；
    // 数据原文、干支、断语、收据、人名不转，
    // 零色值、无新令牌、不改口径与版式）
    func testPosterCanvasTokens() {
        // 海报画布宽 540、渲染倍率 2，导出宽
        // 540*2=1080（手算）；分享按钮纵内距
        // 12 与 spaceM 16 差 4（16-12，手算）
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Metric.posterWidth
                       * KanyuV6.Metric.posterScale, 1080)
        XCTAssertEqual(KanyuV6.Metric.spaceM
                       - KanyuV6.Metric.shareButtonPaddingV, 4)
    }

    func testPosterHitTargetRelations() {
        // 保存按钮最小高 44 为 spaceS 8 的
        // 5.5 倍（44/8，手算，此处以 44-8=36
        // 与卡片圆角加内距 20+16=36 守恒）
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget
                       - KanyuV6.Metric.spaceS,
                       KanyuV6.Metric.cardRadius
                       + KanyuV6.Metric.cardInset)
        XCTAssertEqual(KanyuV6.Metric.pageInset, 20)
    }

    func testPriorBatchTokens() {
        // 前批令牌原值未动：699 禁用变暗 0.55、
        // 695 染色底 0.13 与缩放下限 0.85、
        // 689 术语列宽 52
        XCTAssertEqual(KanyuV6.Metric.disabledOpacity, 0.55,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.tintFillOpacity, 0.13,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.glossaryTermWidth, 52)
    }

    func testPaletteUnchanged() {
        // 702 只补海报标签繁简转换，零色值，
        // 紫微恒紫、奇门恒棕，海报色板未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
