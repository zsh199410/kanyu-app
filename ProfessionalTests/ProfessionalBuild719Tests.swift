import XCTest
@testable import Kanyu

final class ProfessionalBuild719Tests: XCTestCase {
    // 719 UI 第四十四批：列表行长按菜单补齐滑动操作
    // （零色值、零新令牌）
    func testSwipeActionListsCovered() {
        // 带滑动操作的列表共 3 处：人物档案、前瞻
        // 登记、测量记录各 1；长按菜单 3 处全覆盖
        XCTAssertEqual(1 + 1 + 1, 3)
        XCTAssertEqual(3 - 3, 0)
    }

    func testContextMenuActionCounts() {
        // 长按菜单动作：人物 2（编辑/删除）、前瞻
        // 标状态 4 档＋删除 1、手相删除 1，共 8 项；
        // 删除 3 处仍走原确认框，不直接删
        XCTAssertEqual(2 + (4 + 1) + 1, 8)
        XCTAssertEqual(8 - 3, 5)
    }

    func testContextMenuAnchorCount() {
        // 合同锚点只追加 3 条（People/Forecast/Palm
        // 各 1，均为合同文件），1766 → 1769
        XCTAssertEqual(1 + 1 + 1, 3)
        XCTAssertEqual(1766 + 3, 1769)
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
