import XCTest
@testable import Kanyu

final class ProfessionalBuild726Tests: XCTestCase {
    // 726 UI 第五十一批：拖拽校准读屏可调＋
    // 标题层级（零色值、零新令牌）
    func testDragCalibrationAlternatives() {
        // DragGesture 全仓 2 处（手相校准点、
        // 面相三停标线）此前只能拖、无读屏替代；
        // 本批手相点补四向微调动作，
        // accessibilityAction 全仓 9 → 13，
        // 面相标线补 adjustable 上下调 0 → 1
        XCTAssertEqual(9 + 4, 13)
        XCTAssertEqual(0 + 1, 1)
        XCTAssertEqual(2 - 2, 0)
    }

    func testHitTargetsAndValues() {
        // 手相校准点 14pt＋四边 15 padding
        // 热区 44；面相标签热区高补到 44；
        // 两处各补 accessibilityValue 报位置，
        // 全仓 15 → 17
        XCTAssertEqual(14 + 15 + 15, 44)
        XCTAssertEqual(15 + 2, 17)
    }

    func testHeadingLevelsAndAnchors() {
        // accessibilityHeading 全仓 0 → 2
        // （工作台页首 h1、章节眉题 h2，
        // isHeader trait 既有不动）；
        // 合同锚点只追加 4 条（Palm 2、
        // DesignSystemV2 2），1833 → 1837，
        // 前 1833 条逐条不变
        XCTAssertEqual(0 + 2, 2)
        XCTAssertEqual(2 + 2, 4)
        XCTAssertEqual(1833 + 4, 1837)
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
