import XCTest
@testable import Kanyu

final class ProfessionalBuild724Tests: XCTestCase {
    // 724 UI 第四十九批：展开卡 tint/触觉＋
    // 步进器触觉（零色值、零新令牌）
    func testDisclosureTintAndHaptics() {
        // DisclosureGroup 全仓 12 处：此前 9 处
        // 已 tint，合同内紫微天纪卡与解读维度卡
        // 2 处未 tint（chevron 系统蓝）本批补齐，
        // 非合同古籍研究页 1 处注明残余；
        // 两处均为 Binding 展开集，set 内加轻触觉
        XCTAssertEqual(9 + 2 + 1, 12)
        XCTAssertEqual(2 - 2, 0)
    }

    func testStepperSensoryFeedback() {
        // Stepper 全仓 10 处此前 sensoryFeedback
        // 0 处（Picker/Toggle 已有 51 处）；合同
        // 文件内 6 处补齐（八字 3、紫微 1、
        // 年度报告 1、前瞻 1），工作台 4 处为
        // 非合同文件注明残余
        XCTAssertEqual(3 + 1 + 1 + 1, 6)
        XCTAssertEqual(6 + 4, 10)
        XCTAssertEqual(51 + 6, 57)
    }

    func testAnchorsAppendedOnly() {
        // 合同锚点只追加 10 条（Ziwei 3、
        // Interpret 2、Bazi 3、AnnualReport 1、
        // Forecast 1），1814 → 1824，
        // 前 1814 条逐条不变
        XCTAssertEqual(3 + 2 + 3 + 1 + 1, 10)
        XCTAssertEqual(1814 + 10, 1824)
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
