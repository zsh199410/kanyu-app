import XCTest
@testable import Kanyu

final class ProfessionalBuild687Tests: XCTestCase {
    // 687 UI 第十二批：表单与录入体验层
    // （kyFormField 统一文本框铬层、步进器/日期/菜单 tint 青黛、
    // 标签与错误提示对齐；期望手算，不改色值/口径/校验/导出图）
    func testFormFieldMetrics() {
        // 字段高 44 与最小触控目标一致，圆角 14 与 innerRadius
        // 一致，焦点描边 1.4 恰为 hairline 0.7 的两倍（手算）
        XCTAssertEqual(KanyuV6.Metric.fieldMinHeight, 44)
        XCTAssertEqual(KanyuV6.Metric.fieldMinHeight,
                       KanyuV6.Metric.minimumHitTarget)
        XCTAssertEqual(KanyuV6.Metric.fieldRadius, 14)
        XCTAssertEqual(KanyuV6.Metric.fieldRadius,
                       KanyuV6.Metric.innerRadius)
        XCTAssertEqual(KanyuV6.Metric.fieldFocusWidth, 1.4)
        XCTAssertEqual(KanyuV6.Metric.fieldFocusWidth,
                       KanyuV6.Metric.hairline * 2)
    }

    func testFormFieldAgainstButtonScale() {
        // 字段高 44 小于主按钮高 52，差 8 恰为 spaceS；
        // 字段圆角 14 小于卡片圆角 20、大于 spaceS 8（手算）
        XCTAssertLessThan(KanyuV6.Metric.fieldMinHeight,
                          KanyuV6.Metric.buttonHeight)
        XCTAssertEqual(KanyuV6.Metric.buttonHeight
                       - KanyuV6.Metric.fieldMinHeight,
                       KanyuV6.Metric.spaceS)
        XCTAssertLessThan(KanyuV6.Metric.fieldRadius,
                          KanyuV6.Metric.cardRadius)
        XCTAssertGreaterThan(KanyuV6.Metric.fieldRadius,
                             KanyuV6.Metric.spaceS)
    }

    func testReadingLadderUnchanged() {
        // 687 只加表单令牌，686 行距阶梯与间距阶梯原值未动
        XCTAssertEqual(KanyuV6.Typography.bodyLineSpacing, 5)
        XCTAssertEqual(KanyuV6.Typography.calloutLineSpacing, 3)
        XCTAssertEqual(KanyuV6.Typography.captionLineSpacing, 2.5)
        XCTAssertEqual(KanyuV6.Typography.noteLineSpacing, 2)
        XCTAssertEqual(KanyuV6.Metric.spacingScale,
                       [4, 8, 12, 16, 24, 32])
    }

    func testPaletteUnchanged() {
        // 687 零色值改动：宋纸底/墨/青黛/朱砂/金原值，
        // 紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
