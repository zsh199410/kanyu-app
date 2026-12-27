import XCTest
@testable import Kanyu

final class ProfessionalBuild692Tests: XCTestCase {
    // 692 UI 第十七批：日期时间层
    // （日历格/时辰格/日期选择令牌、DatePicker locale 与
    // 繁简一致；期望手算，不改历法口径/真太阳时/色值）
    func testCalendarCellTokens() {
        // 日历格高 38、圆角 8；格高加上下各 3 留白恰为
        // 44 触控目标（手算：38+3+3=44）
        XCTAssertEqual(KanyuV6.Metric.calendarCellHeight, 38)
        XCTAssertEqual(KanyuV6.Metric.calendarCellRadius, 8)
        XCTAssertEqual(KanyuV6.Metric.calendarCellHeight + 6,
                       KanyuV6.Metric.minimumHitTarget)
        XCTAssertEqual(KanyuV6.Metric.calendarNavSize, 28)
        XCTAssertEqual(KanyuV6.Metric.calendarTodayWidth, 1.2)
        XCTAssertEqual(KanyuV6.Metric.calendarLunarSize, 9)
    }

    func testTimeCellTokens() {
        // 时辰/反查格间距与纵内距同为 6；两格间距合计
        // 12 恰为 rowGap（手算）
        XCTAssertEqual(KanyuV6.Metric.timeCellGap, 6)
        XCTAssertEqual(KanyuV6.Metric.timeCellPaddingV, 6)
        XCTAssertEqual(KanyuV6.Metric.timeCellGap * 2,
                       KanyuV6.Metric.rowGap)
        XCTAssertEqual(KanyuV6.Metric.calendarStackGap, 10)
        XCTAssertEqual(KanyuV6.Metric.datePickerTitleGap, 6)
    }

    func testDateChipTokens() {
        // 回今天胶囊横内距 9、底色不透明度 0.12；
        // 本盘时辰格底 0.14 略深于胶囊（手算差 0.02）
        XCTAssertEqual(KanyuV6.Metric.dateChipPaddingH, 9)
        XCTAssertEqual(KanyuV6.Metric.dateChipOpacity, 0.12,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.timeCurrentOpacity
                       - KanyuV6.Metric.dateChipOpacity, 0.02,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Typography.noteLineSpacing, 2)
    }

    func testPriorTokensAndPaletteUnchanged() {
        // 692 只加日期时间令牌，691 分享/690 搜索/689
        // 图表原值未动；零色值改动，紫微恒紫、奇门恒棕
        XCTAssertEqual(KanyuV6.Metric.shareIconSize, 16)
        XCTAssertEqual(KanyuV6.Metric.searchShadowRadius, 6)
        XCTAssertEqual(KanyuV6.Metric.chartBarHeight, 10)
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
