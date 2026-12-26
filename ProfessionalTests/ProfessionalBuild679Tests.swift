import XCTest
@testable import Kanyu

final class ProfessionalBuild679Tests: XCTestCase {
    // 679 UI 第四批：其余功能页内部卡片层对齐 676 令牌
    // （期望手算，不新增令牌、不改色值/口径/文案/导出图）
    func testInnerCardLadder() {
        // 盲测/年报/逐年卡内距统一 cardInset 16，
        // 内嵌圆角 innerRadius 14、主卡圆角 cardRadius 20
        XCTAssertEqual(KanyuV6.Metric.cardInset, 16)
        XCTAssertEqual(KanyuV6.Metric.innerRadius, 14)
        XCTAssertEqual(KanyuV6.Metric.cardRadius, 20)
        // 阶梯差手算：16-14=2，20-16=4
        XCTAssertEqual(KanyuV6.Metric.cardInset
                       - KanyuV6.Metric.innerRadius, 2)
        XCTAssertEqual(KanyuV6.Metric.cardRadius
                       - KanyuV6.Metric.cardInset, 4)
        // 手相海报入口行圆角对齐 buttonRadius 16，
        // 介于内嵌 14 与主卡 20 之间
        XCTAssertEqual(KanyuV6.Metric.buttonRadius, 16)
        XCTAssertLessThan(KanyuV6.Metric.innerRadius,
                          KanyuV6.Metric.buttonRadius)
        XCTAssertLessThan(KanyuV6.Metric.buttonRadius,
                          KanyuV6.Metric.cardRadius)
    }

    func testRowAndTileChrome() {
        // 手相记录缩略图/开运色卡/年报档案图标统一 iconTile 44，
        // 与最小触控区同值；行距 rowGap 12、描边发丝线 0.7
        XCTAssertEqual(KanyuV6.Metric.iconTile, 44)
        XCTAssertEqual(KanyuV6.Metric.iconTile,
                       KanyuV6.Metric.minimumHitTarget)
        XCTAssertEqual(KanyuV6.Metric.rowGap, 12)
        XCTAssertEqual(KanyuV6.Metric.hairline, 0.7, accuracy: 0.0001)
        // 胶囊内边距横 10 纵 5（badge 令牌，手算 10 = 5×2）
        XCTAssertEqual(KanyuV6.Metric.badgePaddingH, 10)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingV, 5)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingH,
                       KanyuV6.Metric.badgePaddingV * 2)
    }

    func testSpacingScaleAlignment() {
        // 第四批间距全部落 8pt 阶梯：spaceXS 4 / spaceS 8 /
        // rowGap 12 / spaceM 16 / cardGap 16 / sectionGap 24
        XCTAssertEqual(KanyuV6.Metric.spaceXS, 4)
        XCTAssertEqual(KanyuV6.Metric.spaceS, 8)
        XCTAssertEqual(KanyuV6.Metric.spaceM, 16)
        XCTAssertEqual(KanyuV6.Metric.cardGap, 16)
        XCTAssertEqual(KanyuV6.Metric.sectionGap, 24)
        // 相邻差手算：8-4=4，12-8=4，16-12=4，24-16=8
        XCTAssertEqual(KanyuV6.Metric.spaceS
                       - KanyuV6.Metric.spaceXS, 4)
        XCTAssertEqual(KanyuV6.Metric.rowGap
                       - KanyuV6.Metric.spaceS, 4)
        XCTAssertEqual(KanyuV6.Metric.spaceM
                       - KanyuV6.Metric.rowGap, 4)
        XCTAssertEqual(KanyuV6.Metric.sectionGap
                       - KanyuV6.Metric.spaceM, 8)
        XCTAssertEqual(KanyuV6.Metric.spacingScale,
                       [4, 8, 12, 16, 24, 32])
    }

    func testPaletteUnchanged() {
        // 679 零色值改动：宋纸底/墨/青黛/朱砂/金原值，
        // 紫微恒紫、奇门恒棕页内配色未动，
        // 662 深色对比度实测（正文最低 5.03:1 ≥ AA）继续成立
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
