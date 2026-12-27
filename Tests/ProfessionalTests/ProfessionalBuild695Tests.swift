import XCTest
@testable import Kanyu

final class ProfessionalBuild695Tests: XCTestCase {
    // 695 UI 第二十批：里程碑收官审计
    // （梅花旧页对齐、裸行距/缩放下限/染色底令牌化、
    // 释义列宽；期望手算，不改口径/入口/色值）
    func testTintFillOpacity() {
        // 染色底 0.13（十六处图标/芯片底原裸值等值），
        // 与徽章底同值不同名；比日期胶囊底 0.12
        // 深 0.01（手算：0.13-0.12=0.01）
        XCTAssertEqual(KanyuV6.Metric.tintFillOpacity, 0.13,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.tintFillOpacity,
                       KanyuV6.Metric.badgeFillOpacity,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.tintFillOpacity
                       - KanyuV6.Metric.dateChipOpacity, 0.01,
                       accuracy: 0.0001)
    }

    func testMinimumScaleFactor() {
        // 单行缩放下限 0.85（十九处原裸值等值），
        // 介于 0.8 与 0.9 正中（各差 0.05，手算）
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor - 0.8,
                       0.05, accuracy: 0.0001)
        XCTAssertEqual(0.9 - KanyuV6.Metric.minimumScaleFactor,
                       0.05, accuracy: 0.0001)
    }

    func testGlossaryTermWidth() {
        // 释义术语列 52（三组原裸值等值），与按钮高/
        // 列表行高同值，比最小热区 44 宽 8（手算）
        XCTAssertEqual(KanyuV6.Metric.glossaryTermWidth, 52)
        XCTAssertEqual(KanyuV6.Metric.glossaryTermWidth,
                       KanyuV6.Metric.buttonHeight)
        XCTAssertEqual(KanyuV6.Metric.glossaryTermWidth
                       - KanyuV6.Metric.minimumHitTarget, 8)
    }

    func testPriorTokensAndPaletteUnchanged() {
        // 695 只加收官令牌，694 图标/693 控件/692 日历/
        // 691 分享原值未动；零色值，紫微恒紫、奇门恒棕
        XCTAssertEqual(KanyuV6.Metric.iconGlyphSize, 16)
        XCTAssertEqual(KanyuV6.Metric.segmentedGenderWidth, 156)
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
