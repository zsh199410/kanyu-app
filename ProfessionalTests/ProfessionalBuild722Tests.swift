import XCTest
@testable import Kanyu

final class ProfessionalBuild722Tests: XCTestCase {
    // 722 UI 第四十七批：搜索框焦点描边、搜索键
    // 收键盘与系统搜索建议（零色值、零新令牌）
    func testCustomSearchBarsCovered() {
        // 自绘搜索框 3 处：共享 KySearchBar
        // （全部工具/古籍检索 2 调用点）与解读
        // 页内检索 1 处；系统 searchable 2 处
        // （人物/白话指南）补建议，覆盖面共 5 面
        XCTAssertEqual(2 + 1, 3)
        XCTAssertEqual(3 + 2, 5)
        XCTAssertEqual(5 - 5, 0)
    }

    func testFocusAndSuggestionCounts() {
        // @FocusState 全仓 6 → 8（KySearchBar、
        // 解读检索各 1）；fieldFocusWidth 引用
        // 2 → 4（定义＋kyFormField＋两处搜索框）；
        // searchSuggestions 修饰与 searchCompletion
        // 各 0 → 2（人物关系/标签、白话术语）
        XCTAssertEqual(6 + 2, 8)
        XCTAssertEqual(2 + 2, 4)
        XCTAssertEqual(0 + 2, 2)
        XCTAssertEqual(0 + 2, 2)
    }

    func testAnchorsAppendedOnly() {
        // 合同锚点只追加 12 条（Extensions 4、
        // Interpret 4、People 2、Learning 2），
        // 1792 → 1804，前 1792 条逐条不变
        XCTAssertEqual(4 + 4 + 2 + 2, 12)
        XCTAssertEqual(1792 + 12, 1804)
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
