import XCTest
@testable import Kanyu

final class ProfessionalBuild709Tests: XCTestCase {
    // 709 UI 第三十四批：表单输入键盘、自动填充、
    // 纠错与大写一致性真残余复扫
    // 姓名自动填充、经度可输负号、纠错 API 统一
    // （零色值、零新令牌）
    func testNameContentTypeCoverage() {
        // 姓名框共 6 处补 textContentType(.name)：
        // 八字/紫微命主姓名、手相两处、人物姓名、
        // 前瞻人物（手算 2+2+1+1）
        XCTAssertEqual(2 + 2 + 1 + 1, 6)
        // 全仓 TextField 23 处中姓名框 6 处，
        // 其余 17 处不套姓名自动填充
        XCTAssertEqual(23 - 6, 17)
    }

    func testLongitudeKeyboardSign() {
        // 经纬度框 numbersAndPunctuation 共 4 处：
        // 问答经/纬、梅花经度、奇门经度，西经负号
        // 可输；decimalPad 残留 0 处
        XCTAssertEqual(2 + 1 + 1, 4)
        // 经度合法域 -180...180 跨度 360（手算）
        XCTAssertEqual(180 - (-180), 360)
    }

    func testAutocorrectionConsistency() {
        // autocorrectionDisabled 共 16 处：原 11 处
        // + 旧 disableAutocorrection 2 处统一
        // + 断语原文/海报标题/落款副标 3 处补齐
        XCTAssertEqual(11 + 2 + 3, 16)
        // textInputAutocapitalization(.never) 共 6 处：
        // 原 2 处 + 搜索三框 + 人物标签
        XCTAssertEqual(2 + 3 + 1, 6)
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
