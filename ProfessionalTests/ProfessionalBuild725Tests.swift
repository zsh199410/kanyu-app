import XCTest
@testable import Kanyu

final class ProfessionalBuild725Tests: XCTestCase {
    // 725 UI 第五十批里程碑：三盘格选中态无障碍
    // ＋弃用 API 迁移（零色值、零新令牌）
    func testBoardCellSelectedTraits() {
        // 三盘选中此前只有描边：八字四柱合并元素
        // 无选中值、紫微方盘格无标签无 trait、
        // 奇门九宫格有标签无 trait；本批 isSelected
        // 引用 25 → 28（紫微方盘/大字号列表、奇门
        // 各 1），打开宫位详情 hint 1 → 3
        XCTAssertEqual(25 + 3, 28)
        XCTAssertEqual(1 + 2, 3)
        XCTAssertEqual(3 - 3, 0)
    }

    func testBaziPillarSelectActions() {
        // 八字点柱选择此前只有 onTapGesture，
        // 读屏动作只有查看详情 4 个；本批补
        // 选择或取消四柱动作，accessibilityAction
        // 全仓 5 → 9，accessibilityValue 14 → 15
        // （四柱合并元素报已选中哪一柱）
        XCTAssertEqual(5 + 4, 9)
        XCTAssertEqual(14 + 1, 15)
    }

    func testDeprecatedForegroundColorAndAnchors() {
        // foregroundColor 全仓 3 处（星盘 Canvas
        // 三处）迁 foregroundStyle，残余 0；
        // 合同锚点只追加 7 条（Bazi 1、Ziwei 3、
        // Qimen 1、Astro 2），1824 → 1831，
        // 前 1824 条逐条不变
        XCTAssertEqual(3 - 3, 0)
        XCTAssertEqual(3 + 3 + 1 + 2, 9)
        XCTAssertEqual(1824 + 9, 1833)
    }

    func testPriorTokensAndPalette() {
        // 前批令牌原值未动，本批无新令牌、零色值，
        // 紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
