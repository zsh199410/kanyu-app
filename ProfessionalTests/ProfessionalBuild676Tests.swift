import XCTest
@testable import Kanyu

final class ProfessionalBuild676Tests: XCTestCase {
    // 676 UI 精修：令牌阶梯（期望手算，不改色值/口径/文案）
    func testRadiusAndShadowLadder() {
        // 圆角阶梯：卡 20 > 按钮 16 > 内嵌 14，逐级收 2–4
        XCTAssertEqual(KanyuV6.Metric.cardRadius, 20)
        XCTAssertEqual(KanyuV6.Metric.buttonRadius, 16)
        XCTAssertEqual(KanyuV6.Metric.innerRadius, 14)
        XCTAssertGreaterThan(KanyuV6.Metric.cardRadius,
                             KanyuV6.Metric.buttonRadius)
        XCTAssertGreaterThan(KanyuV6.Metric.buttonRadius,
                             KanyuV6.Metric.innerRadius)
        // 卡间距入 8pt 网格：15 → 16，与 spaceM 同值
        XCTAssertEqual(KanyuV6.Metric.cardGap, 16)
        XCTAssertEqual(KanyuV6.Metric.cardGap, KanyuV6.Metric.spaceM)
        // 双层柔影：环境层 14/4，接触层 2/1，环境层更宽更低
        XCTAssertEqual(KanyuV6.Metric.cardShadowRadius, 14)
        XCTAssertEqual(KanyuV6.Metric.cardShadowY, 4)
        XCTAssertEqual(KanyuV6.Metric.contactShadowRadius, 2)
        XCTAssertEqual(KanyuV6.Metric.contactShadowY, 1)
        XCTAssertGreaterThan(KanyuV6.Metric.cardShadowRadius,
                             KanyuV6.Metric.contactShadowRadius)
        // 阴影不透明度：浅色 0.07、深色 0.32（深色底需更重才可见）
        XCTAssertEqual(KanyuV6.Metric.cardShadowOpacityLight, 0.07,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.cardShadowOpacityDark, 0.32,
                       accuracy: 0.0001)
        XCTAssertGreaterThan(KanyuV6.Metric.cardShadowOpacityDark,
                             KanyuV6.Metric.cardShadowOpacityLight)
    }

    func testSharedChromeTokens() {
        // 图标底衬统一 44，与最小触控区同值
        XCTAssertEqual(KanyuV6.Metric.iconTile, 44)
        XCTAssertEqual(KanyuV6.Metric.iconTile,
                       KanyuV6.Metric.minimumHitTarget)
        // 徽章内边距横 10 纵 5，与 KyBadge 既有横距同源
        XCTAssertEqual(KanyuV6.Metric.badgePaddingH, 10)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingV, 5)
        XCTAssertEqual(KanyuV6.Metric.badgePaddingH,
                       KyV2.badgeHorizontalPadding)
        // 章节眉题竖柱 4×18（KySectionTitle 与
        // KanyuV6SectionHeader 共用同一令牌）
        XCTAssertEqual(KanyuV6.Metric.sectionTickWidth, 4)
        XCTAssertEqual(KanyuV6.Metric.sectionTickHeight, 18)
        // 按压不透明度全按钮统一 0.92
        XCTAssertEqual(KanyuV6.Metric.pressedOpacity, 0.92,
                       accuracy: 0.0001)
        // 间距阶梯不变：[4,8,12,16,24,32]
        XCTAssertEqual(KanyuV6.Metric.spacingScale,
                       [4, 8, 12, 16, 24, 32])
    }

    func testPaletteUnchanged() {
        // 676 不改任何色值：宋纸底/墨/青黛/朱砂/金原值，
        // 故 662 深色对比度实测（正文最低 5.03:1 ≥ AA）继续成立
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
