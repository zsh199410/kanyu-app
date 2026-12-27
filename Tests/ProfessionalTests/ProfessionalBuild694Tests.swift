import XCTest
@testable import Kanyu

final class ProfessionalBuild694Tests: XCTestCase {
    // 694 UI 第十九批：图标与符号层
    // （字号档/图标底衬/图标文字间距/导航圆盘一致，
    // 装饰图标无障碍隐藏、状态图标补选中 trait；
    // 期望手算，不改口径/入口/色值）
    func testIconGlyphAndTiles() {
        // 图标字形 16（原裸值等值），与分享图标同档；
        // 紧凑底衬 34 比标准底衬 44 小 10（手算），
        // 图标列宽 28 与日历导航圆盘同径
        XCTAssertEqual(KanyuV6.Metric.iconGlyphSize, 16)
        XCTAssertEqual(KanyuV6.Metric.iconGlyphSize,
                       KanyuV6.Metric.shareIconSize)
        XCTAssertEqual(KanyuV6.Metric.iconTileCompact, 34)
        XCTAssertEqual(KanyuV6.Metric.iconTile
                       - KanyuV6.Metric.iconTileCompact, 10)
        XCTAssertEqual(KanyuV6.Metric.iconLeadWidth, 28)
        XCTAssertEqual(KanyuV6.Metric.iconLeadWidth,
                       KanyuV6.Metric.calendarNavSize)
    }

    func testIconTextGaps() {
        // 图标文字间距 6、紧凑 3（原裸值等值），
        // 相差 3（手算：6-3=3）；图标行距 10 介于
        // spaceS 8 与 rowGap 12 之间（各差 2）
        XCTAssertEqual(KanyuV6.Metric.iconTextGap, 6)
        XCTAssertEqual(KanyuV6.Metric.iconTextGapTight, 3)
        XCTAssertEqual(KanyuV6.Metric.iconTextGap
                       - KanyuV6.Metric.iconTextGapTight, 3)
        XCTAssertEqual(KanyuV6.Metric.iconRowGap, 10)
        XCTAssertEqual(KanyuV6.Metric.iconRowGap
                       - KanyuV6.Metric.spaceS, 2)
        XCTAssertEqual(KanyuV6.Metric.rowGap
                       - KanyuV6.Metric.iconRowGap, 2)
    }

    func testNavDiscAlignment() {
        // 三页导航圆盘统一 28（黄历原值，首页年盘
        // 原 30、紫微年盘原 26 对齐），热区仍 44，
        // 圆盘比热区小 16（手算：44-28=16）
        XCTAssertEqual(KanyuV6.Metric.calendarNavSize, 28)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget
                       - KanyuV6.Metric.calendarNavSize, 16)
        XCTAssertGreaterThan(KanyuV6.Metric.iconTile,
                             KanyuV6.Metric.calendarNavSize)
    }

    func testPriorTokensAndPaletteUnchanged() {
        // 694 只加图标令牌，693 控件/692 日历/691 分享
        // 原值未动；零色值改动，紫微恒紫、奇门恒棕
        XCTAssertEqual(KanyuV6.Metric.segmentedGenderWidth, 156)
        XCTAssertEqual(KanyuV6.Metric.badgeFillOpacity, 0.13,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.calendarCellHeight, 38)
        XCTAssertEqual(KanyuV6.Metric.shareIconSize, 16)
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
