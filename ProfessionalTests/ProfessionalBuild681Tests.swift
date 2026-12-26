import XCTest
@testable import Kanyu

final class ProfessionalBuild681Tests: XCTestCase {
    // 681 UI 第六批：状态与细节层统一
    // （sheet 圆角/拖拽指示、List/Form 纸底、分隔线、开关与
    // 加载 tint、大字号截断保护；期望手算，不新增令牌、
    // 不改色值/口径/文案/导出图）
    func testSheetCornerAndHitTarget() {
        // 全部 sheet 圆角统一 cardRadius 20，与主卡同档；
        // 手算比内嵌卡 innerRadius 14 大 6、比按钮
        // buttonRadius 16 大 4
        XCTAssertEqual(KanyuV6.Metric.cardRadius, 20)
        XCTAssertEqual(KanyuV6.Metric.cardRadius
                       - KanyuV6.Metric.innerRadius, 6)
        XCTAssertEqual(KanyuV6.Metric.cardRadius
                       - KanyuV6.Metric.buttonRadius, 4)
        // 空状态按钮与搜索清除钮命中区 minimumHitTarget 44，
        // 手算为 iconTile 44 同值、chipHeight 32 加 rowGap 12
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget,
                       KanyuV6.Metric.iconTile)
        XCTAssertEqual(KanyuV6.Metric.chipHeight
                       + KanyuV6.Metric.rowGap, 44)
    }

    func testSeparatorAndPressTokens() {
        // 分隔线统一 Ky.line overlay，描边档 hairline 0.7，
        // 手算小于 1pt 且为 sectionTickWidth 4 的 0.175 倍
        XCTAssertEqual(KanyuV6.Metric.hairline, 0.7, accuracy: 0.0001)
        XCTAssertLessThan(KanyuV6.Metric.hairline, 1)
        XCTAssertEqual(KanyuV6.Metric.hairline
                       / KanyuV6.Metric.sectionTickWidth,
                       0.175, accuracy: 0.0001)
        // 按压态 pressScale 0.97 / pressedOpacity 0.92，
        // 手算缩放让出 0.03、不透明度让出 0.08
        XCTAssertEqual(KanyuV6.Metric.pressScale, 0.97, accuracy: 0.0001)
        XCTAssertEqual(1 - KanyuV6.Metric.pressScale, 0.03, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.pressedOpacity, 0.92, accuracy: 0.0001)
        XCTAssertEqual(1 - KanyuV6.Metric.pressedOpacity, 0.08, accuracy: 0.0001)
    }

    func testStateSpacingScale() {
        // 空状态纵内距 sectionGap 24、加载态纵内距 spaceM 16，
        // 手算差 8 即 spaceS；页边距 pageInset 20 居中
        XCTAssertEqual(KanyuV6.Metric.sectionGap, 24)
        XCTAssertEqual(KanyuV6.Metric.spaceM, 16)
        XCTAssertEqual(KanyuV6.Metric.sectionGap
                       - KanyuV6.Metric.spaceM,
                       KanyuV6.Metric.spaceS)
        XCTAssertEqual(KanyuV6.Metric.pageInset, 20)
        XCTAssertEqual(KanyuV6.Metric.spacingScale,
                       [4, 8, 12, 16, 24, 32])
    }

    func testPaletteUnchanged() {
        // 681 零色值改动：List/Form 纸底、分隔线、开关与
        // 加载 tint 均复用既有 Ky.bg/Ky.line/Ky.qingdai，
        // 宋纸底/墨/青黛/朱砂/金原值，紫微恒紫、奇门恒棕
        // 页内配色未动，662 深色对比度实测继续成立
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
