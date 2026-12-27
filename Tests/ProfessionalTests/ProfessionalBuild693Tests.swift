import XCTest
@testable import Kanyu

final class ProfessionalBuild693Tests: XCTestCase {
    // 693 UI 第十八批：控件与反馈残余层
    // （分段选择器/菜单/徽章/进度/工具栏铬层一致；
    // 期望手算，不改口径/入口/色值）
    func testSegmentedWidths() {
        // 性别分段宽 156、密度分段宽 116（原裸值等值）；
        // 性别宽比密度宽多 40（手算：156-116=40），
        // 两者均宽于 44 图标底衬三倍（132）
        XCTAssertEqual(KanyuV6.Metric.segmentedGenderWidth, 156)
        XCTAssertEqual(KanyuV6.Metric.segmentedDensityWidth, 116)
        XCTAssertEqual(KanyuV6.Metric.segmentedGenderWidth
                       - KanyuV6.Metric.segmentedDensityWidth, 40)
        XCTAssertGreaterThan(KanyuV6.Metric.segmentedDensityWidth,
                             KanyuV6.Metric.iconTile * 2)
    }

    func testBadgeOpacities() {
        // KyBadge 底 0.13、描边 0.42（原裸值等值）；
        // 描边比底深 0.29（手算：0.42-0.13=0.29），
        // 内距仍横 10 纵 5
        XCTAssertEqual(KanyuV6.Metric.badgeFillOpacity, 0.13,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.badgeStrokeOpacity, 0.42,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.badgeStrokeOpacity
                       - KanyuV6.Metric.badgeFillOpacity, 0.29,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingH, 10)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingV, 5)
    }

    func testToolbarGroupGap() {
        // 工具栏图标组间距 14（原裸值等值），介于
        // rowGap 12 与 spaceM 16 之间（手算各差 2）；
        // 工具栏图标沿用分享图标 16
        XCTAssertEqual(KanyuV6.Metric.toolbarGroupGap, 14)
        XCTAssertEqual(KanyuV6.Metric.toolbarGroupGap
                       - KanyuV6.Metric.rowGap, 2)
        XCTAssertEqual(KanyuV6.Metric.spaceM
                       - KanyuV6.Metric.toolbarGroupGap, 2)
        XCTAssertEqual(KanyuV6.Metric.shareIconSize, 16)
    }

    func testPriorTokensAndPaletteUnchanged() {
        // 693 只加控件令牌，692 日历/691 分享/688 行高
        // 原值未动；零色值改动，紫微恒紫、奇门恒棕
        XCTAssertEqual(KanyuV6.Metric.calendarCellHeight, 38)
        XCTAssertEqual(KanyuV6.Metric.shareButtonPaddingV, 12)
        XCTAssertEqual(KanyuV6.Metric.listRowMinHeight, 52)
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
