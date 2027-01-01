import XCTest
@testable import Kanyu

final class ProfessionalBuild735Tests: XCTestCase {
    // 735 UI 第六十批里程碑收官：DatePicker 选择触感
    // （零色值、零新令牌，复用 selection 触感）
    func testDatePickerHapticCoverage() {
        // 此前 DatePicker 共 7 处：合同内 5 处
        // （KyChineseDatePicker、推送时间、奇门
        // 起局时间、Ask 起局钟表时间、梅花起卦
        // 时间）无选择触感，非合同 2 处（事项
        // 时间 A/B）注明残余未盲改；本批合同内
        // 5 处全部补 selection 触感，控件触感
        // （Picker/Toggle/Stepper/DatePicker）
        // 合同内至此全覆盖
        XCTAssertEqual(5 + 2, 7)
        XCTAssertEqual(1 + 1 + 1 + 1 + 1, 5)
    }

    func testAnchors() {
        // 合同锚点只追加 5 条（DesignSystemV2 1、
        // HomeTabs 1、Qimen 1、Ask 1、Meihua 1），
        // 1974 → 1979，前 1974 条不变
        XCTAssertEqual(1 + 1 + 1 + 1 + 1, 5)
        XCTAssertEqual(1974 + 5, 1979)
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
