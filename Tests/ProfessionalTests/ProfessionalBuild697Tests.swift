import XCTest
@testable import Kanyu

final class ProfessionalBuild697Tests: XCTestCase {
    // 697 UI 第二十二批：无障碍/键盘/滚动复扫
    // （无标签步进器补读屏名与值、裸转圈对读屏
    // 隐藏、姓名类输入关自动纠错、搜索列表滑动
    // 收键盘；期望手算，不改口径/入口/色值，
    // 本批无新令牌，守既有热区与字阶令牌）
    func testHitTargetTokens() {
        // 最小热区/图标圆盘/输入框最小高同为 44
        // （手算：三者两两差 0）；列表行高 52
        // 比热区高 8（52-44，手算），与按钮高
        // 52 同值
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.iconTile,
                       KanyuV6.Metric.minimumHitTarget)
        XCTAssertEqual(KanyuV6.Metric.fieldMinHeight,
                       KanyuV6.Metric.minimumHitTarget)
        XCTAssertEqual(KanyuV6.Metric.listRowMinHeight
                       - KanyuV6.Metric.minimumHitTarget, 8)
        XCTAssertEqual(KanyuV6.Metric.buttonHeight,
                       KanyuV6.Metric.listRowMinHeight)
    }

    func testSearchAndIconTokens() {
        // 搜索图标与分享图标同为 16（手算差 0）；
        // 导航圆盘 28 比热区 44 小 16（44-28，
        // 手算）；筛选计数不透明度 0.85 与单行
        // 缩放下限同值不同名
        XCTAssertEqual(KanyuV6.Metric.iconGlyphSize, 16)
        XCTAssertEqual(KanyuV6.Metric.shareIconSize,
                       KanyuV6.Metric.iconGlyphSize)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget
                       - KanyuV6.Metric.calendarNavSize, 16)
        XCTAssertEqual(KanyuV6.Metric.filterCountOpacity,
                       Double(KanyuV6.Metric.minimumScaleFactor),
                       accuracy: 0.0001)
    }

    func testSegmentedWidths() {
        // 性别分段宽 156、密度分段宽 116，
        // 差 40（156-116，手算）；术语列宽 52
        // 与列表行高同值；图表轨宽 160 比
        // 性别分段宽 4（160-156，手算）
        XCTAssertEqual(KanyuV6.Metric.segmentedGenderWidth
                       - KanyuV6.Metric.segmentedDensityWidth, 40)
        XCTAssertEqual(KanyuV6.Metric.glossaryTermWidth,
                       KanyuV6.Metric.listRowMinHeight)
        XCTAssertEqual(KanyuV6.Metric.chartTrackWidth
                       - KanyuV6.Metric.segmentedGenderWidth, 4)
    }

    func testPriorTokensAndPaletteUnchanged() {
        // 697 只补无障碍标签/纠错开关/收键盘，
        // 696/695/694 原值未动，零色值，
        // 紫微恒紫、奇门恒棕
        XCTAssertEqual(KanyuV6.Metric.paperSheenOpacityLight, 0.35,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.ghostPressedOpacity, 0.7,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.entranceRise, 10)
        XCTAssertEqual(KanyuV6.Metric.tintFillOpacity, 0.13,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
