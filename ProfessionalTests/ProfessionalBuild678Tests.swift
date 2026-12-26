import XCTest
@testable import Kanyu

final class ProfessionalBuild678Tests: XCTestCase {
    // 678 UI 第三批：八字/紫微/奇门三屏内部卡片层对齐 676 令牌
    // （期望手算，不新增令牌、不改色值/口径/文案/盘面几何）
    func testInnerCardLadder() {
        // 三屏卡内节距统一 rowGap 12，卡内距 cardInset 16，
        // 内嵌圆角 innerRadius 14 介于行距与卡内距之间
        XCTAssertEqual(KanyuV6.Metric.rowGap, 12)
        XCTAssertEqual(KanyuV6.Metric.cardInset, 16)
        XCTAssertEqual(KanyuV6.Metric.innerRadius, 14)
        XCTAssertLessThan(KanyuV6.Metric.rowGap,
                          KanyuV6.Metric.innerRadius)
        XCTAssertLessThan(KanyuV6.Metric.innerRadius,
                          KanyuV6.Metric.cardInset)
        // 卡圆角 20 > 内嵌 14：紫微大字号列表卡 overlay
        // 由旧 18 对齐 cardRadius，与 kyCard 本体同圆角
        XCTAssertEqual(KanyuV6.Metric.cardRadius, 20)
        XCTAssertGreaterThan(KanyuV6.Metric.cardRadius,
                             KanyuV6.Metric.innerRadius)
    }

    func testEntryRowChrome() {
        // 八字/紫微海报入口图标底衬由 34 对齐 iconTile 44，
        // 与最小触控区同值；行内距 rowGap 12、描边发丝线 0.7
        XCTAssertEqual(KanyuV6.Metric.iconTile, 44)
        XCTAssertEqual(KanyuV6.Metric.iconTile,
                       KanyuV6.Metric.minimumHitTarget)
        XCTAssertEqual(KanyuV6.Metric.hairline, 0.7, accuracy: 0.0001)
        // 改生辰/速选胶囊内边距横 10 纵 5（badge 令牌），
        // 横大于纵两倍，胶囊横向呼吸感成立（手算 10 = 5×2）
        XCTAssertEqual(KanyuV6.Metric.badgePaddingH, 10)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingV, 5)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingH,
                       KanyuV6.Metric.badgePaddingV * 2)
    }

    func testSpacingScaleAlignment() {
        // 三屏内部间距全部落 8pt 阶梯：spaceXS 4 / spaceS 8 /
        // rowGap 12 / spaceM 16，相邻差恒为 4（手算）
        XCTAssertEqual(KanyuV6.Metric.spaceXS, 4)
        XCTAssertEqual(KanyuV6.Metric.spaceS, 8)
        XCTAssertEqual(KanyuV6.Metric.spaceS
                       - KanyuV6.Metric.spaceXS, 4)
        XCTAssertEqual(KanyuV6.Metric.rowGap
                       - KanyuV6.Metric.spaceS, 4)
        XCTAssertEqual(KanyuV6.Metric.spaceM
                       - KanyuV6.Metric.rowGap, 4)
        // spacingScale 含本批用到的四档且升序
        XCTAssertEqual(KanyuV6.Metric.spacingScale,
                       [4, 8, 12, 16, 24, 32])
    }

    func testPaletteUnchanged() {
        // 678 零色值改动：宋纸底/墨/青黛/朱砂/金原值，
        // 紫微恒紫、奇门恒棕页内配色未动，
        // 662 深色对比度实测（正文最低 5.03:1 ≥ AA）继续成立
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
