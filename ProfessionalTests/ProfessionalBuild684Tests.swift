import XCTest
@testable import Kanyu

final class ProfessionalBuild684Tests: XCTestCase {
    // 684 UI 第九批：手势与反馈层
    // （触觉分级 selection/warning、底栏与分段选择反馈、
    // 滑动删除朱砂/编辑青黛、长按触感、分享图标统一；
    // 期望手算，不新增令牌、不改色值/口径/导出图）
    func testHitTargetUnchanged() {
        // 滑动/长按热区下限 minimumHitTarget 44，
        // 与图标底衬 iconTile 同值，手算两倍 88
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.iconTile,
                       KanyuV6.Metric.minimumHitTarget)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget * 2, 88)
    }

    func testRadiusLadder() {
        // 圆角阶梯：卡 20、按钮 16、内嵌 14，
        // 手算卡比按钮多 4（spaceXS）、按钮比内嵌多 2
        XCTAssertEqual(KanyuV6.Metric.cardRadius, 20)
        XCTAssertEqual(KanyuV6.Metric.buttonRadius, 16)
        XCTAssertEqual(KanyuV6.Metric.innerRadius, 14)
        XCTAssertEqual(KanyuV6.Metric.cardRadius
                       - KanyuV6.Metric.buttonRadius,
                       KanyuV6.Metric.spaceXS)
        XCTAssertEqual(KanyuV6.Metric.buttonRadius
                       - KanyuV6.Metric.innerRadius, 2)
    }

    func testSpacingScale() {
        // 间距：cardInset/spaceM 16、rowGap 12、spaceS 8，
        // 手算 16-12=4（spaceXS）、12-8=4，阶梯等差
        XCTAssertEqual(KanyuV6.Metric.cardInset, 16)
        XCTAssertEqual(KanyuV6.Metric.spaceM,
                       KanyuV6.Metric.cardInset)
        XCTAssertEqual(KanyuV6.Metric.spaceM
                       - KanyuV6.Metric.rowGap,
                       KanyuV6.Metric.spaceXS)
        XCTAssertEqual(KanyuV6.Metric.rowGap
                       - KanyuV6.Metric.spaceS,
                       KanyuV6.Metric.spaceXS)
        XCTAssertEqual(KanyuV6.Metric.hairline, 0.7)
    }

    func testPaletteUnchanged() {
        // 684 零色值改动：滑动删除用既有朱砂 cinnabar
        // 0x9A2A22、编辑用既有青黛 indigo 0x1F4959，
        // 宋纸底/墨/金原值，紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
