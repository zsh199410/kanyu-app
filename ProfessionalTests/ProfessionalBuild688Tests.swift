import XCTest
@testable import Kanyu

final class ProfessionalBuild688Tests: XCTestCase {
    // 688 UI 第十三批：列表与行体验层
    // （原生 List/Form 分隔线与行高、分组眉题、右箭头令牌、
    // 行距对齐、筛选选中态统一；期望手算，不改色值/口径/导出图）
    func testListRowMinHeight() {
        // 行高 52 与主按钮高 52 一致，比最小触控目标 44 多 8
        // 恰为 spaceS；比图标底衬 44 多 rowGap 12 的三分之二
        // 不取整比，只验等式与差（手算）
        XCTAssertEqual(KanyuV6.Metric.listRowMinHeight, 52)
        XCTAssertEqual(KanyuV6.Metric.listRowMinHeight,
                       KanyuV6.Metric.buttonHeight)
        XCTAssertEqual(KanyuV6.Metric.listRowMinHeight
                       - KanyuV6.Metric.minimumHitTarget,
                       KanyuV6.Metric.spaceS)
        XCTAssertGreaterThan(KanyuV6.Metric.listRowMinHeight,
                             KanyuV6.Metric.iconTile)
    }

    func testRowGapScale() {
        // 标题/详情间距对齐 spaceXS 4，为 rowGap 12 的三分之一；
        // 行高 52 减图标底衬 44 等于 spaceS 8（手算）
        XCTAssertEqual(KanyuV6.Metric.spaceXS * 3,
                       KanyuV6.Metric.rowGap)
        XCTAssertEqual(KanyuV6.Metric.listRowMinHeight
                       - KanyuV6.Metric.iconTile,
                       KanyuV6.Metric.spaceS)
        XCTAssertEqual(KanyuV6.Metric.spacingScale,
                       [4, 8, 12, 16, 24, 32])
    }

    func testFormAndReadingTokensUnchanged() {
        // 688 只加列表令牌，687 表单与 686 行距原值未动
        XCTAssertEqual(KanyuV6.Metric.fieldMinHeight, 44)
        XCTAssertEqual(KanyuV6.Metric.fieldRadius, 14)
        XCTAssertEqual(KanyuV6.Metric.fieldFocusWidth, 1.4)
        XCTAssertEqual(KanyuV6.Typography.bodyLineSpacing, 5)
        XCTAssertEqual(KanyuV6.Typography.noteLineSpacing, 2)
    }

    func testPaletteUnchanged() {
        // 688 零色值改动：宋纸底/墨/青黛/朱砂/金原值，
        // 紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
