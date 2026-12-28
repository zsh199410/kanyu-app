import XCTest
@testable import Kanyu

final class ProfessionalBuild706Tests: XCTestCase {
    // 706 UI 第三十一批：深色/大字号/横屏分屏/
    // 搜索键盘滚动/分享导出真残余复扫
    // sheet 呈现底色对齐宋纸、盘面单行缩放下限、
    // 搜索提交键与滑动收键盘、分享/清除热区 44
    // （零色值、零新令牌，数据原文不转）
    func testShareHitTarget() {
        // 分享行上下垫 12×2=24（手算），caption
        // 字高约 16，合计约 40 小于 44 热区，
        // 故本批给 caption 分享行补 minHeight 44
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.shareButtonPaddingV * 2, 24)
        XCTAssertLessThan(KanyuV6.Metric.shareButtonPaddingV * 2 + 16,
                          KanyuV6.Metric.minimumHitTarget)
    }

    func testSingleLineScaleFloor() {
        // 单行缩放下限 0.85：9pt 神煞行最缩至
        // 7.65pt（手算 9×0.85），不截断成省略号；
        // 下限小于 1 且大于禁用变暗 0.55
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(9 * KanyuV6.Metric.minimumScaleFactor, 7.65,
                       accuracy: 0.0001)
        XCTAssertGreaterThan(KanyuV6.Metric.minimumScaleFactor,
                             KanyuV6.Metric.disabledOpacity)
    }

    func testPriorBatchTokens() {
        // 前批令牌原值未动：705 紧凑圆角 10 与
        // 描边 0.28、702 海报宽 540、691 分享
        // 图标 16，本批无新令牌
        XCTAssertEqual(KanyuV6.Metric.compactRadius, 10)
        XCTAssertEqual(KanyuV6.Metric.cardStrokeOpacity, 0.28,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Metric.shareIconSize, 16)
    }

    func testPaletteUnchanged() {
        // 706 只补呈现底色/热区/键盘与缩放下限，
        // 零色值，紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
