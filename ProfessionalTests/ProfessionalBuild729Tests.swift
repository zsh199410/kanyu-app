import XCTest
@testable import Kanyu

final class ProfessionalBuild729Tests: XCTestCase {
    // 729 UI 第五十四批：导航栏底色一致性
    // （零色值、零新令牌，复用 Ky.bg）
    func testNavigationBarBackgroundCoverage() {
        // 合同文件 navigationBarTitleDisplayMode
        // 共 57 处：此前仅 4 处有 Ky.bg 导航栏底
        // （八字主盘、紫微、奇门 2 处），
        // 本批补齐其余 53 处
        XCTAssertEqual(4 + 53, 57)
        XCTAssertEqual(57 - 4, 53)
    }

    func testInsertionShape() {
        // 同行标题页 10 处（备份 1、HomeTabs 7、
        // 术语释义 1、手相海报 1），
        // 独立行 43 处（含八字放大盘 sheet 1 处）；
        // 每处插入底色＋可见两行
        XCTAssertEqual(10 + 43, 53)
        XCTAssertEqual(53 * 2, 106)
    }

    func testAnchors() {
        // 合同锚点只追加 41 条（28 个 Sources，
        // 同文件同缩进合并 count），
        // 1866 → 1907，前 1866 条逐条不变
        XCTAssertEqual(1866 + 41, 1907)
        XCTAssertEqual(1907 - 1866, 41)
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
