import XCTest
@testable import Kanyu

final class ProfessionalBuild699Tests: XCTestCase {
    // 699 UI 第二十四批：状态与反馈二期/手势二期/
    // 工作台繁简转换整面（禁用变暗令牌、校验提示、
    // 四柱长按读屏动作、工作台界面文案转换；
    // 期望手算，不改口径/入口/色值，新令牌
    // disabledOpacity 一枚）
    func testDisabledOpacityToken() {
        // 禁用变暗 0.55 与雷达零计数原裸值同值；
        // 比按压 0.92 低 0.37（0.92-0.55，手算），
        // 比幽灵按压 0.7 低 0.15（0.7-0.55，手算）
        XCTAssertEqual(KanyuV6.Metric.disabledOpacity, 0.55,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.pressedOpacity
                       - KanyuV6.Metric.disabledOpacity, 0.37,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.ghostPressedOpacity
                       - KanyuV6.Metric.disabledOpacity, 0.15,
                       accuracy: 0.0001)
    }

    func testStateFeedbackRelations() {
        // 禁用 0.55 高于图表轨 0.45 共 0.10
        // （0.55-0.45，手算）；低于筛选计数
        // 0.85 共 0.30（0.85-0.55，手算）；
        // 热区 44 与图标砖同值
        XCTAssertEqual(KanyuV6.Metric.disabledOpacity
                       - KanyuV6.Metric.chartTrackOpacity, 0.10,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.filterCountOpacity
                       - KanyuV6.Metric.disabledOpacity, 0.30,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget,
                       KanyuV6.Metric.iconTile)
    }

    func testWorkbenchSurfaceTokens() {
        // 工作台卡片内距与空间 M 档、行距与
        // 分享纵向内距关系未动；字段最小高
        // 44 与热区同值，字段圆角与内圆角同值
        XCTAssertEqual(KanyuV6.Metric.fieldMinHeight,
                       KanyuV6.Metric.minimumHitTarget)
        XCTAssertEqual(KanyuV6.Metric.fieldRadius,
                       KanyuV6.Metric.innerRadius)
        XCTAssertEqual(KanyuV6.Metric.shareButtonPaddingV,
                       KanyuV6.Metric.rowGap)
    }

    func testPriorTokensAndPaletteUnchanged() {
        // 699 只补禁用变暗/校验提示/读屏动作/
        // 工作台转换，698/696/695 原值未动，
        // 零色值，紫微恒紫、奇门恒棕
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Metric.paperSheenOpacityLight, 0.35,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.tintFillOpacity, 0.13,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
