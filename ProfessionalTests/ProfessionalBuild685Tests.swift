import XCTest
@testable import Kanyu

final class ProfessionalBuild685Tests: XCTestCase {
    // 685 UI 第十批：收官一致性审计
    // （间距/内距等值令牌化、旧 0.8 描边对齐 hairline、
    // 导航标题繁简转换补齐、图标 15→16 对齐；
    // 期望手算，不新增令牌、不改色值/口径/导出图）
    func testSpacingScaleAudit() {
        // 间距阶梯 spaceXS 4、spaceS 8、rowGap 12、spaceM 16，
        // 手算相邻差均为 4，spaceM 为 spaceXS 四倍
        XCTAssertEqual(KanyuV6.Metric.spaceXS, 4)
        XCTAssertEqual(KanyuV6.Metric.spaceS, 8)
        XCTAssertEqual(KanyuV6.Metric.rowGap, 12)
        XCTAssertEqual(KanyuV6.Metric.spaceM, 16)
        XCTAssertEqual(KanyuV6.Metric.spaceM,
                       KanyuV6.Metric.spaceXS * 4)
        XCTAssertEqual(KanyuV6.Metric.spacingScale,
                       [4, 8, 12, 16, 24, 32])
    }

    func testHairlineAudit() {
        // 描边统一 hairline 0.7：细于 1pt 实线，
        // 手算两倍 1.4 仍小于 spaceXS 4 的一半
        XCTAssertEqual(KanyuV6.Metric.hairline, 0.7)
        XCTAssertLessThan(KanyuV6.Metric.hairline, 1)
        XCTAssertEqual(KanyuV6.Metric.hairline * 2, 1.4,
                       accuracy: 0.0001)
        XCTAssertLessThan(KanyuV6.Metric.hairline * 2,
                          KanyuV6.Metric.spaceXS / 2)
    }

    func testInsetAndBadgeAudit() {
        // 页边距 pageInset 20、卡内距 cardInset 16，手算差 4；
        // 徽章内距横 10 纵 5，横为纵两倍
        XCTAssertEqual(KanyuV6.Metric.pageInset, 20)
        XCTAssertEqual(KanyuV6.Metric.pageInset
                       - KanyuV6.Metric.cardInset,
                       KanyuV6.Metric.spaceXS)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingH, 10)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingV, 5)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingH,
                       KanyuV6.Metric.badgePaddingV * 2)
    }

    func testPaletteUnchanged() {
        // 685 零色值改动：宋纸底/墨/青黛/朱砂/金原值，
        // 紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
