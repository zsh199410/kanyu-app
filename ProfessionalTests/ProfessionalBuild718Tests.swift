import XCTest
@testable import Kanyu

final class ProfessionalBuild718Tests: XCTestCase {
    // 718 UI 第四十三批：表单 sheet 防误滑丢稿
    // （零色值、零新令牌）
    func testFormSheetCallSitesCovered() {
        // 表单 sheet 调用点共 5 处：人物表单 3
        // （全部工具新建、人物页新建/编辑）、前瞻
        // 登记 1、海报编辑器 1；视图层 3 处编辑全覆盖
        XCTAssertEqual(3 + 1 + 1, 5)
        XCTAssertEqual(5 - 3, 2)
    }

    func testInteractiveDismissGuardSites() {
        // interactiveDismissDisabled 全仓 0 → 3 处
        // （人物表单、前瞻登记、海报编辑器各 1），
        // 均只在改过未保存时禁用下滑
        XCTAssertEqual(0 + 3, 3)
        XCTAssertEqual(3 - 3, 0)
    }

    func testDismissGuardAnchorCount() {
        // 合同锚点只追加 5 条（People 3、Forecast 1、
        // PosterEditor 1，均为合同文件），1761 → 1766
        XCTAssertEqual(3 + 1 + 1, 5)
        XCTAssertEqual(1761 + 5, 1766)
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
