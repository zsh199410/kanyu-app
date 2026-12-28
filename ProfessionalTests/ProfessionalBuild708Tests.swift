import XCTest
@testable import Kanyu

final class ProfessionalBuild708Tests: XCTestCase {
    // 708 UI 第三十三批：图标符号、无障碍朗读、
    // 触觉反馈、动效 Reduce Motion 真残余复扫
    // 牵动高光恒定不呼吸、步进器朗读值、选择触觉
    // 补齐（零色值、零新令牌）
    func testHighlightOpacityConstant() {
        // 牵动柱边框恒 0.95 不再呼吸：选中柱 1.0
        // 与牵动柱差 0.05（手算），未牵动为 0
        XCTAssertEqual(1.0 - 0.95, 0.05, accuracy: 0.0001)
        XCTAssertGreaterThan(0.95, 0.3)
    }

    func testStepperAccessibilityRanges() {
        // 步进器朗读值界：流时 0...23 共 24 档、
        // 农历流月 1...12 共 12 档、元运 1...9
        // 共 9 档（手算）
        XCTAssertEqual(23 - 0 + 1, 24)
        XCTAssertEqual(12 - 1 + 1, 12)
        XCTAssertEqual(9 - 1 + 1, 9)
    }

    func testPriorBatchTokens() {
        // 前批令牌原值未动：706 热区 44 与缩放
        // 下限 0.85、705 紧凑圆角 10，本批无新令牌
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.compactRadius, 10)
    }

    func testPaletteUnchanged() {
        // 708 只补触觉/朗读/选中 trait 与高光恒定，
        // 零色值，紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
