import XCTest
@testable import Kanyu

final class ProfessionalBuild698Tests: XCTestCase {
    // 698 UI 第二十三批：文案数字格式/导航标题/
    // 图片海报复扫（全家海报导出钉浅色与标准字号、
    // 海报宽与导出倍率入既有令牌、分享预览标题
    // 繁简转换、经度补度号；期望手算，不改口径/
    // 入口/色值，本批无新令牌，守海报令牌）
    func testPosterExportTokens() {
        // 海报宽 540 点、导出倍率 2，导出像素宽
        // 1080（540×2，手算）；海报文字边距 32，
        // 正文可用宽 476（540-32×2，手算）
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Metric.posterScale, 2)
        XCTAssertEqual(KanyuV6.Metric.posterWidth
                       * KanyuV6.Metric.posterScale, 1080)
        XCTAssertEqual(KanyuV6.Metric.posterWidth
                       - KanyuV6.Metric.posterTextInset * 2, 476)
    }

    func testPosterInsetRelations() {
        // 海报文字边距 32 与空间 XL 档同值；
        // 海报宽比图表轨宽 160 的三倍多 60
        // （540-160×3，手算）；导出倍率与
        // 焦点描边/发丝线比 2 同值不同名
        XCTAssertEqual(KanyuV6.Metric.posterTextInset,
                       KanyuV6.Metric.spaceXL)
        XCTAssertEqual(KanyuV6.Metric.posterWidth
                       - KanyuV6.Metric.chartTrackWidth * 3, 60)
        XCTAssertEqual(KanyuV6.Metric.fieldFocusWidth
                       / KanyuV6.Metric.hairline,
                       KanyuV6.Metric.posterScale,
                       accuracy: 0.0001)
    }

    func testShareSurfaceTokens() {
        // 分享图标 16 与图标字号同值（手算差 0）；
        // 分享按钮纵向内距 12 与行距同值；
        // 热区 44 比分享图标大 28（44-16，手算）
        XCTAssertEqual(KanyuV6.Metric.shareIconSize,
                       KanyuV6.Metric.iconGlyphSize)
        XCTAssertEqual(KanyuV6.Metric.shareButtonPaddingV,
                       KanyuV6.Metric.rowGap)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget
                       - KanyuV6.Metric.shareIconSize, 28)
    }

    func testPriorTokensAndPaletteUnchanged() {
        // 698 只钉导出环境/入令牌/补转换与度号，
        // 696/695/694 原值未动，零色值，
        // 紫微恒紫、奇门恒棕
        XCTAssertEqual(KanyuV6.Metric.paperSheenOpacityLight, 0.35,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.ghostPressedOpacity, 0.7,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.tintFillOpacity, 0.13,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
