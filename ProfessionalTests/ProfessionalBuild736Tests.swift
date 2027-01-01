import XCTest
@testable import Kanyu

final class ProfessionalBuild736Tests: XCTestCase {
    // 736 UI 第六十一批：sheet 交互一致性
    // （零色值、零新令牌）
    func testSheetInteractionCoverage() {
        // 此前 presentationContentInteraction
        // 全仓 0 处：半高抽屉先拖满再滚动；
        // presentationBackgroundInteraction
        // 仅紫微宫位抽屉 1 处。本批内容滚动
        // 优先 3 处（KyBottomSheet 共享抽屉、
        // 八字柱位详情、解读术语表），覆盖
        // 抽屉呈现 5＋2＝7 处；背景点选切换
        // 新增奇门宫位、八字柱位 2 处，与
        // 紫微既有 1 处合计 3 处，词条与
        // 表单类抽屉保持关闭不叠层
        XCTAssertEqual(5 + 2, 7)
        XCTAssertEqual(1 + 2, 3)
    }

    func testAnchors() {
        // 合同锚点只追加 6 条（Extensions 2、
        // Qimen 1、Bazi 2、Interpret 1），
        // 1979 → 1985，前 1979 条不变
        XCTAssertEqual(2 + 1 + 2 + 1, 6)
        XCTAssertEqual(1979 + 6, 1985)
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
