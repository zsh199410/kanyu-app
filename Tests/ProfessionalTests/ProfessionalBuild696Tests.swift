import XCTest
@testable import Kanyu

final class ProfessionalBuild696Tests: XCTestCase {
    // 696 UI 第二十一批：动效/深色/大字号复扫
    // （深色阴影与纸光裸值令牌化、stagger/入场裸值
    // 令牌化、语义字单行补缩放下限；期望手算，
    // 不改口径/入口/色值）
    func testDarkSurfaceOpacities() {
        // 纸光浅 0.35/深 0.05（差 0.30，手算），接触影
        // 浅 0.04/深 0.18（差 0.14），次按钮影浅 0.05/
        // 深 0.20（差 0.15）；工具行第二影 0.06 介于
        // 接触影浅 0.04 与卡影浅 0.07 之间（各差
        // 0.02/0.01，手算）
        XCTAssertEqual(KanyuV6.Metric.paperSheenOpacityLight
                       - KanyuV6.Metric.paperSheenOpacityDark,
                       0.30, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.contactShadowOpacityDark
                       - KanyuV6.Metric.contactShadowOpacityLight,
                       0.14, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.secondaryShadowOpacityDark
                       - KanyuV6.Metric.secondaryShadowOpacityLight,
                       0.15, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.toolRowShadowOpacity
                       - KanyuV6.Metric.contactShadowOpacityLight,
                       0.02, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.cardShadowOpacityLight
                       - KanyuV6.Metric.toolRowShadowOpacity,
                       0.01, accuracy: 0.0001)
    }

    func testPrimaryAndGhostFeedback() {
        // 主按钮描边光 0.18 与接触影深同值不同名，
        // 主按钮影 0.22 比描边光深 0.04（手算）；
        // 影半径 10 与图表条高同值；幽灵按压 0.7
        // 比通用按压 0.92 淡 0.22（手算）
        XCTAssertEqual(KanyuV6.Metric.primarySheenStrokeOpacity,
                       KanyuV6.Metric.contactShadowOpacityDark,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.primaryShadowOpacity
                       - KanyuV6.Metric.primarySheenStrokeOpacity,
                       0.04, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.primaryShadowRadius,
                       KanyuV6.Metric.chartBarHeight)
        XCTAssertEqual(KanyuV6.Metric.pressedOpacity
                       - KanyuV6.Metric.ghostPressedOpacity,
                       0.22, accuracy: 0.0001)
    }

    func testStaggerAndEntrance() {
        // stagger 步 0.04、封顶 0.24 = 六步（手算：
        // 0.04*6=0.24）；第 3 张延迟 0.12、第 9 张
        // 封顶 0.24、Reduce Motion 与首张为 0；
        // 入场上浮 10 与行距 12 差 2（手算）
        XCTAssertEqual(KanyuV6.Motion.staggerStep * 6,
                       KanyuV6.Motion.staggerCap, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 3,
                                                  reduceMotion: false),
                       0.12, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 9,
                                                  reduceMotion: false),
                       0.24, accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 3,
                                                  reduceMotion: true), 0)
        XCTAssertEqual(KanyuV6.Motion.staggerDelay(index: 0,
                                                  reduceMotion: false), 0)
        XCTAssertEqual(KanyuV6.Metric.rowGap
                       - KanyuV6.Metric.entranceRise, 2)
    }

    func testPriorTokensAndPaletteUnchanged() {
        // 696 只加深色/动效令牌并给四处语义字单行补
        // 695 的缩放下限 0.85；695/694/693 原值未动，
        // 零色值，紫微恒紫、奇门恒棕
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.tintFillOpacity, 0.13,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.glossaryTermWidth, 52)
        XCTAssertEqual(KanyuV6.Metric.iconGlyphSize, 16)
        XCTAssertEqual(KanyuV6.Metric.segmentedGenderWidth, 156)
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
