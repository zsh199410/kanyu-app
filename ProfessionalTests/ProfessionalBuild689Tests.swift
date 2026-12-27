import XCTest
@testable import Kanyu

final class ProfessionalBuild689Tests: XCTestCase {
    // 689 UI 第十四批：图表与数据层
    // （横条/雷达/图例/注脚令牌统一、数值等宽、空占位；
    // 期望手算，不改几何计算口径/色值/导出图）
    func testChartBarGeometry() {
        // 条高 10、圆角恰为半高（胶囊端），最小填充 4＝spaceXS；
        // 轨道 160 为名称块 24 的 6 倍余 16（手算）
        XCTAssertEqual(KanyuV6.Metric.chartBarHeight, 10)
        XCTAssertEqual(KanyuV6.Metric.chartBarRadius * 2,
                       KanyuV6.Metric.chartBarHeight)
        XCTAssertEqual(KanyuV6.Metric.chartBarMinFill,
                       KanyuV6.Metric.spaceXS)
        XCTAssertEqual(KanyuV6.Metric.chartTrackWidth, 160)
        XCTAssertEqual(KanyuV6.Metric.chartTrackWidth
                       - KanyuV6.Metric.chartNameTile * 6,
                       KanyuV6.Metric.spaceM)
        XCTAssertEqual(KanyuV6.Metric.chartTrackOpacity, 0.45,
                       accuracy: 0.0001)
    }

    func testChartColumnsAndGaps() {
        // 五行行布局：名称 24＋数值 38＋标签 36＋3×列距 10
        // ＝128，与 WuxingBarsView 轨道预留 128 一致（手算）；
        // 行距 9、轴标距 3、图例点 7
        XCTAssertEqual(KanyuV6.Metric.chartNameTile
                       + KanyuV6.Metric.chartValueWidth
                       + KanyuV6.Metric.chartStateWidth
                       + KanyuV6.Metric.chartColumnGap * 3, 128)
        XCTAssertEqual(KanyuV6.Metric.chartRowGap, 9)
        XCTAssertEqual(KanyuV6.Metric.chartAxisGap, 3)
        XCTAssertEqual(KanyuV6.Metric.legendDotSize, 7)
        XCTAssertEqual(KanyuV6.Metric.chartNameRadius, 6)
        XCTAssertEqual(KanyuV6.Metric.chartStatePaddingH, 6)
        XCTAssertEqual(KanyuV6.Metric.chartStatePaddingV, 2)
    }

    func testRadarStrokes() {
        // 数据描边 1.2 为网格线 0.5 的 2.4 倍；紧凑顶点 40
        // 比最小触控目标 44 小 spaceXS（十轴防挤，手算）
        XCTAssertEqual(KanyuV6.Metric.radarGridWidth, 0.5,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.radarDataWidth, 1.2,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.radarFillOpacity, 0.18,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget
                       - KanyuV6.Metric.radarVertexCompact,
                       KanyuV6.Metric.spaceXS)
    }

    func testPriorTokensAndPaletteUnchanged() {
        // 689 只加图表令牌，688 列表/687 表单/686 行距原值未动；
        // 零色值改动，紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Metric.listRowMinHeight, 52)
        XCTAssertEqual(KanyuV6.Metric.fieldMinHeight, 44)
        XCTAssertEqual(KanyuV6.Typography.noteLineSpacing, 2)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
