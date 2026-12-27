import XCTest
@testable import Kanyu

final class ProfessionalBuild691Tests: XCTestCase {
    // 691 UI 第十六批：分享与导出层
    // （分享图标/按钮内距令牌、海报六页分享主按钮与保存
    // 次按钮层级统一、复制反馈；期望手算，不改导出几何/色值）
    func testShareIconSizeToken() {
        // 行内/工具栏分享图标 16，与行尾箭头同档；
        // 为图标底衬 44 的 4/11（手算）
        XCTAssertEqual(KanyuV6.Metric.shareIconSize, 16)
        XCTAssertEqual(KanyuV6.Metric.shareIconSize
                       / KanyuV6.Metric.iconTile, 4.0 / 11.0,
                       accuracy: 0.0001)
    }

    func testShareButtonPaddingToken() {
        // 分享按钮纵内距 12＝rowGap；上下内距合计 24
        // 恰为 sectionGap（手算）
        XCTAssertEqual(KanyuV6.Metric.shareButtonPaddingV,
                       KanyuV6.Metric.rowGap)
        XCTAssertEqual(KanyuV6.Metric.shareButtonPaddingV * 2,
                       KanyuV6.Metric.sectionGap)
    }

    func testShareHitTargetGeometry() {
        // 保存/分享次按钮与复制钮最小高 44＝触控目标；
        // 分享图标 16 上下留白各 (44-16)/2＝14（手算）
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual((KanyuV6.Metric.minimumHitTarget
                        - KanyuV6.Metric.shareIconSize) / 2, 14)
        XCTAssertEqual(KanyuV6.Typography.noteLineSpacing, 2)
    }

    func testPriorTokensAndPaletteUnchanged() {
        // 691 只加分享/导出令牌，690 搜索/689 图表原值未动；
        // 零色值改动，紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Metric.searchShadowRadius, 6)
        XCTAssertEqual(KanyuV6.Metric.chartBarHeight, 10)
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Metric.posterScale, 2)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
