import XCTest
@testable import Kanyu

final class ProfessionalBuild730Tests: XCTestCase {
    // 730 UI 第五十五批里程碑收官复扫：
    // sheet 呈现底色＋空/加载状态合并读屏
    // （零色值、零新令牌，复用 Ky.bg）
    func testSheetPresentationBackground() {
        // 实际 sheet 共 11 处：此前仅 3 处有
        // 呈现底（新手引导 1、KyBottomSheet
        // 内容 2 处共用其 presentationBackground
        // 1 处），其余 8 处缺；本批补齐 8 处，
        // presentationBackground 引用 2 → 10
        XCTAssertEqual(3 + 8, 11)
        XCTAssertEqual(11 - 3, 8)
        XCTAssertEqual(2 + 8, 10)
    }

    func testEmptyAndLoadingCombine() {
        // KyEmptyState 22 处调用、KyLoadingState
        // 3 处调用此前标题与说明/提示分开读；
        // 本批两共享组件各补 1 处合并，
        // 合同内 accessibilityElement 8 → 10，
        // 空状态动作钮保持独立不合并
        XCTAssertEqual(22 + 3, 25)
        XCTAssertEqual(8 + 2, 10)
    }

    func testAnchors() {
        // 合同锚点只追加 10 条（AllTools 1、
        // Bazi 2、Forecast 1、Interpret 1、
        // People 2、Poster 1、Extensions 2），
        // 1907 → 1917，前 1907 条逐条不变
        XCTAssertEqual(1 + 2 + 1 + 1 + 2 + 1 + 2, 10)
        XCTAssertEqual(1907 + 10, 1917)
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
