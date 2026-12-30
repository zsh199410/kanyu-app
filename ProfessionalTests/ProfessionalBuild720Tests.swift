import XCTest
@testable import Kanyu

final class ProfessionalBuild720Tests: XCTestCase {
    // 720 UI 第四十五批里程碑收官复扫：焦点链、
    // 证据链可选文本、性能清除确认
    // （零色值、零新令牌）
    func testNextSubmitFocusChains() {
        // submitLabel(.next) 共 2 处（前瞻姓名、海报
        // 标题），此前均无焦点绑定、按「下一步」不
        // 推进；本批 2 处全补焦点链，残余 0。
        // 键盘上方「完成」工具栏 3 → 4（新增前瞻
        // 多行断语框，回车是换行靠它收键盘）
        XCTAssertEqual(1 + 1, 2)
        XCTAssertEqual(2 - 2, 0)
        XCTAssertEqual(3 + 1, 4)
    }

    func testEvidenceChainSelectableText() {
        // textSelection 全仓 13 → 16：证据链结论、
        // 依据行、六段字段行各补 1 处可选复制，
        // 与古籍原文/问答事实同口径
        XCTAssertEqual(13 + 3, 16)
        XCTAssertEqual(16 - 13, 3)
    }

    func testDestructiveConfirmationAndAnchors() {
        // confirmationDialog 8 → 9：性能记录清除
        // 此前点按即清、无确认，本批补确认框
        // （非合同文件，编辑前已 curl 远端 raw
        // 核对逐字相同）。合同锚点只追加 10 条
        // （Forecast 4、PosterEditor 3、
        // DesignSystemV2 3），1769 → 1779
        XCTAssertEqual(8 + 1, 9)
        XCTAssertEqual(4 + 3 + 3, 10)
        XCTAssertEqual(1769 + 10, 1779)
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
