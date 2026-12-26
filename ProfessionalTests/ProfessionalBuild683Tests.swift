import XCTest
@testable import Kanyu

final class ProfessionalBuild683Tests: XCTestCase {
    // 683 UI 第八批：空/加载/错误状态一致性与键盘收起
    // （裸空提示换 KyEmptyState 或统一 rowDetail 字阶、
    // 错误朱砂、scrollDismissesKeyboard、键盘完成钮；
    // 期望手算，不新增令牌、不改色值/口径/导出图）
    func testEmptyStateMetrics() {
        // KyEmptyState 纵向 sectionGap 24、内距 rowGap 12，
        // 手算上下留白合计 48、比 cardGap 16 多 32；
        // 图标底衬 iconTile 44 与热区下限同值
        XCTAssertEqual(KanyuV6.Metric.sectionGap, 24)
        XCTAssertEqual(KanyuV6.Metric.sectionGap * 2, 48)
        XCTAssertEqual(KanyuV6.Metric.sectionGap * 2
                       - KanyuV6.Metric.cardGap, 32)
        XCTAssertEqual(KanyuV6.Metric.rowGap, 12)
        XCTAssertEqual(KanyuV6.Metric.iconTile,
                       KanyuV6.Metric.minimumHitTarget)
    }

    func testListEmptyRowInsets() {
        // List 内空状态行：上下 spaceS 8、左右 pageInset 20，
        // 手算纵向合计 16（cardGap）、横向合计 40，
        // 左右比上下单边多 12（rowGap）
        XCTAssertEqual(KanyuV6.Metric.spaceS * 2,
                       KanyuV6.Metric.cardGap)
        XCTAssertEqual(KanyuV6.Metric.pageInset * 2, 40)
        XCTAssertEqual(KanyuV6.Metric.pageInset
                       - KanyuV6.Metric.spaceS,
                       KanyuV6.Metric.rowGap)
    }

    func testStateTypographyLadder() {
        // 空/错误提示统一 rowDetail（subheadline），
        // 标题 rowTitle（body semibold）；字阶语义样式
        // 随 Dynamic Type 缩放，手算 detail 与 rowDetail 同值
        XCTAssertEqual(KanyuV6.Typography.rowDetail, .subheadline)
        XCTAssertEqual(KanyuV6.Typography.detail,
                       KanyuV6.Typography.rowDetail)
        XCTAssertEqual(KanyuV6.Typography.rowTitle,
                       .body.weight(.semibold))
    }

    func testPaletteUnchanged() {
        // 683 零色值改动：错误提示由系统红改既有朱砂
        // cinnabar 0x9A2A22，宋纸底/墨/青黛/金原值，
        // 紫微恒紫、奇门恒棕页内配色未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
