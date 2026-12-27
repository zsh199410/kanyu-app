import XCTest
@testable import Kanyu

final class ProfessionalBuild686Tests: XCTestCase {
    // 686 UI 第十一批：阅读体验层
    // （行距阶梯入 Typography 令牌、长文面补齐/对齐、
    // 日期干支等宽防拆行；期望手算，不改色值/口径/导出图）
    func testReadingLineSpacingLadder() {
        // 行距阶梯 body 5、callout 3、caption 2.5、note 2，
        // 手算严格递减，body 为 note 的 2.5 倍
        XCTAssertEqual(KanyuV6.Typography.bodyLineSpacing, 5)
        XCTAssertEqual(KanyuV6.Typography.calloutLineSpacing, 3)
        XCTAssertEqual(KanyuV6.Typography.captionLineSpacing, 2.5)
        XCTAssertEqual(KanyuV6.Typography.noteLineSpacing, 2)
        XCTAssertGreaterThan(KanyuV6.Typography.bodyLineSpacing,
                             KanyuV6.Typography.calloutLineSpacing)
        XCTAssertGreaterThan(KanyuV6.Typography.calloutLineSpacing,
                             KanyuV6.Typography.captionLineSpacing)
        XCTAssertGreaterThan(KanyuV6.Typography.captionLineSpacing,
                             KanyuV6.Typography.noteLineSpacing)
        XCTAssertEqual(KanyuV6.Typography.bodyLineSpacing,
                       KanyuV6.Typography.noteLineSpacing * 2.5)
    }

    func testLineSpacingAgainstSpacingScale() {
        // body 行距 5 介于 spaceXS 4 与 spaceS 8 之间；
        // callout 3 与 note 2 均小于 spaceXS，手算差 1
        XCTAssertGreaterThan(KanyuV6.Typography.bodyLineSpacing,
                             KanyuV6.Metric.spaceXS)
        XCTAssertLessThan(KanyuV6.Typography.bodyLineSpacing,
                          KanyuV6.Metric.spaceS)
        XCTAssertEqual(KanyuV6.Typography.calloutLineSpacing
                       - KanyuV6.Typography.noteLineSpacing, 1)
        XCTAssertEqual(KanyuV6.Typography.captionLineSpacing * 2,
                       KanyuV6.Typography.bodyLineSpacing)
    }

    func testTypographyLadderUnchanged() {
        // 686 只加行距令牌，字阶令牌值未动：
        // 间距阶梯与 hairline 原值
        XCTAssertEqual(KanyuV6.Metric.spacingScale,
                       [4, 8, 12, 16, 24, 32])
        XCTAssertEqual(KanyuV6.Metric.hairline, 0.7)
        XCTAssertEqual(KanyuV6.Metric.pageInset, 20)
        XCTAssertEqual(KanyuV6.Metric.cardInset, 16)
    }

    func testPaletteUnchanged() {
        // 686 零色值改动：宋纸底/墨/青黛/朱砂/金原值，
        // 紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
