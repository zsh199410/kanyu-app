import XCTest
@testable import Kanyu

final class ProfessionalBuild677Tests: XCTestCase {
    // 677 UI 第二批：第二波页面对齐 676 令牌（期望手算，
    // 不新增令牌、不改色值/口径/文案/入口）
    func testPageShellLadder() {
        // 页边距 20 > 卡内距 16 > 行距 12 > 节内距 8 > 紧距 4，
        // 工作台子页/报告中心/黄历/问答页统一走这条阶梯
        XCTAssertEqual(KanyuV6.Metric.pageInset, 20)
        XCTAssertEqual(KanyuV6.Metric.cardInset, 16)
        XCTAssertEqual(KanyuV6.Metric.rowGap, 12)
        XCTAssertEqual(KanyuV6.Metric.spaceS, 8)
        XCTAssertEqual(KanyuV6.Metric.spaceXS, 4)
        XCTAssertGreaterThan(KanyuV6.Metric.pageInset,
                             KanyuV6.Metric.cardInset)
        XCTAssertGreaterThan(KanyuV6.Metric.cardInset,
                             KanyuV6.Metric.rowGap)
        XCTAssertGreaterThan(KanyuV6.Metric.rowGap,
                             KanyuV6.Metric.spaceS)
        // 节距 spaceM 与卡间距 cardGap 同为 16（8pt 网格）
        XCTAssertEqual(KanyuV6.Metric.spaceM, 16)
        XCTAssertEqual(KanyuV6.Metric.spaceM, KanyuV6.Metric.cardGap)
    }

    func testRowChromeTokens() {
        // 导航卡/报告行/人物头像/空状态图标底衬统一 44，
        // 与最小触控区同值，不小于 44pt 触控下限
        XCTAssertEqual(KanyuV6.Metric.iconTile, 44)
        XCTAssertEqual(KanyuV6.Metric.iconTile,
                       KanyuV6.Metric.minimumHitTarget)
        // 行内嵌圆角 14 < 卡圆角 20，行描边走发丝线 0.7
        XCTAssertEqual(KanyuV6.Metric.innerRadius, 14)
        XCTAssertEqual(KanyuV6.Metric.cardRadius, 20)
        XCTAssertLessThan(KanyuV6.Metric.innerRadius,
                          KanyuV6.Metric.cardRadius)
        XCTAssertEqual(KanyuV6.Metric.hairline, 0.7, accuracy: 0.0001)
        // 档位徽章/筛选胶囊内边距横 10 纵 5（676 令牌）
        XCTAssertEqual(KanyuV6.Metric.badgePaddingH, 10)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingV, 5)
        // 黄历时辰分割线 leadingInset = 图标列 44 + 行距 8 = 52，
        // 宜忌分割线 inset = 图标列 44（手算）
        XCTAssertEqual(KanyuV6.Metric.iconTile
                       + KanyuV6.Metric.spaceS, 52)
    }

    func testPressAndShadowAlignment() {
        // 工作台/报告中心入口按压态统一 pressedOpacity 0.92，
        // 与主/次按钮同值（KyPressButtonStyle 共用令牌）
        XCTAssertEqual(KanyuV6.Metric.pressedOpacity, 0.92,
                       accuracy: 0.0001)
        XCTAssertLessThan(KanyuV6.Metric.pressedOpacity, 1)
        // 导航卡双层柔影与 kyCard 同令牌：接触层 2/1、
        // 环境层 14/4，环境层半径大于接触层
        XCTAssertEqual(KanyuV6.Metric.contactShadowRadius, 2)
        XCTAssertEqual(KanyuV6.Metric.contactShadowY, 1)
        XCTAssertEqual(KanyuV6.Metric.cardShadowRadius, 14)
        XCTAssertEqual(KanyuV6.Metric.cardShadowY, 4)
        XCTAssertGreaterThan(KanyuV6.Metric.cardShadowRadius,
                             KanyuV6.Metric.contactShadowRadius)
        // 章节眉题竖柱 4×18：备份页两节与全 App 同节奏
        XCTAssertEqual(KanyuV6.Metric.sectionTickWidth, 4)
        XCTAssertEqual(KanyuV6.Metric.sectionTickHeight, 18)
    }

    func testPaletteUnchanged() {
        // 677 零色值改动：宋纸底/墨/青黛/朱砂/金原值，
        // 662 深色对比度实测（正文最低 5.03:1 ≥ AA）继续成立
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
