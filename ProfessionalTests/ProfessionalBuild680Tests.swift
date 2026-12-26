import XCTest
@testable import Kanyu

final class ProfessionalBuild680Tests: XCTestCase {
    // 680 UI 第五批：解读/梅花/合盘/前瞻/海报编辑/首页深层/
    // 设置关于/命盘深度/全部工具内部对齐 676 令牌
    // （期望手算，不新增令牌、不改色值/口径/文案/导出图）
    func testCapsuleAndSearchChrome() {
        // 解读分类/术语胶囊与验真胶囊统一 badge 内边距横 10 纵 5，
        // 手算横为纵两倍；搜索栏/定位行内距 rowGap 12 / spaceS 8，
        // 圆角 innerRadius 14
        XCTAssertEqual(KanyuV6.Metric.badgePaddingH, 10)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingV, 5)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingH,
                       KanyuV6.Metric.badgePaddingV * 2)
        XCTAssertEqual(KanyuV6.Metric.rowGap, 12)
        XCTAssertEqual(KanyuV6.Metric.spaceS, 8)
        XCTAssertEqual(KanyuV6.Metric.rowGap
                       - KanyuV6.Metric.spaceS, 4)
        XCTAssertEqual(KanyuV6.Metric.innerRadius, 14)
    }

    func testCardInsetAndRadiusLadder() {
        // 梅花卦卡/收据卡与解读导读卡内距 cardInset 16；
        // 梅花圆角 innerRadius 14、导读卡 buttonRadius 16、
        // 主卡 cardRadius 20，手算差 2 与 4
        XCTAssertEqual(KanyuV6.Metric.cardInset, 16)
        XCTAssertEqual(KanyuV6.Metric.buttonRadius, 16)
        XCTAssertEqual(KanyuV6.Metric.cardRadius, 20)
        XCTAssertEqual(KanyuV6.Metric.buttonRadius
                       - KanyuV6.Metric.innerRadius, 2)
        XCTAssertEqual(KanyuV6.Metric.cardRadius
                       - KanyuV6.Metric.buttonRadius, 4)
        // 海报编辑预览描边与多盘对比未选描边统一 hairline 0.7，
        // 选中强调线宽 1.2 保留不令牌化
        XCTAssertEqual(KanyuV6.Metric.hairline, 0.7, accuracy: 0.0001)
        XCTAssertLessThan(KanyuV6.Metric.hairline, 1.2)
    }

    func testSpacingScaleAlignment() {
        // 第五批间距全部落阶梯：spaceXS 4 / spaceS 8 /
        // rowGap 12 / cardGap 16 / pageInset 20 / sectionGap 24
        XCTAssertEqual(KanyuV6.Metric.spaceXS, 4)
        XCTAssertEqual(KanyuV6.Metric.spaceS, 8)
        XCTAssertEqual(KanyuV6.Metric.cardGap, 16)
        XCTAssertEqual(KanyuV6.Metric.pageInset, 20)
        XCTAssertEqual(KanyuV6.Metric.sectionGap, 24)
        // 相邻差手算：8-4=4，12-8=4，20-16=4，24-20=4
        XCTAssertEqual(KanyuV6.Metric.spaceS
                       - KanyuV6.Metric.spaceXS, 4)
        XCTAssertEqual(KanyuV6.Metric.pageInset
                       - KanyuV6.Metric.cardGap, 4)
        XCTAssertEqual(KanyuV6.Metric.sectionGap
                       - KanyuV6.Metric.pageInset, 4)
        XCTAssertEqual(KanyuV6.Metric.spacingScale,
                       [4, 8, 12, 16, 24, 32])
    }

    func testPaletteUnchanged() {
        // 680 零色值改动：宋纸底/墨/青黛/朱砂/金原值，
        // 紫微恒紫、奇门恒棕页内配色未动，
        // 662 深色对比度实测（正文最低 5.03:1 ≥ AA）继续成立
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
