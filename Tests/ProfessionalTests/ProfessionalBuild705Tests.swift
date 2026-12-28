import XCTest
@testable import Kanyu

final class ProfessionalBuild705Tests: XCTestCase {
    // 705 UI 第三十批里程碑收官复扫
    // 染色描边 0.28 与紧凑圆角 10 令牌化、
    // 裸行距 3 并入 callout 行距令牌、繁简
    // 与无障碍残余补齐、手相照片写失败明示、
    // Picker/Toggle 触觉配对（零色值，数据
    // 原文与古籍引文不转）
    func testMilestoneTokens() {
        // 紧凑圆角 10 = spaceS 8 + 2（手算），
        // 小于内层圆角 14；描边不透明度 0.28
        // 介于染色底 0.13 与徽章描边 0.42 之间
        XCTAssertEqual(KanyuV6.Metric.compactRadius,
                       KanyuV6.Metric.spaceS + 2)
        XCTAssertLessThan(KanyuV6.Metric.compactRadius,
                          KanyuV6.Metric.innerRadius)
        XCTAssertEqual(KanyuV6.Metric.cardStrokeOpacity,
                       0.28, accuracy: 0.0001)
        XCTAssertGreaterThan(KanyuV6.Metric.cardStrokeOpacity,
                             KanyuV6.Metric.tintFillOpacity)
        XCTAssertLessThan(KanyuV6.Metric.cardStrokeOpacity,
                          KanyuV6.Metric.badgeStrokeOpacity)
    }

    func testLineSpacingToken() {
        // callout 行距 3：正文行距 5 减 2（手算），
        // 大于 caption 行距 2.5，裸 3 并入后等值
        XCTAssertEqual(KanyuV6.Typography.calloutLineSpacing,
                       KanyuV6.Typography.bodyLineSpacing - 2)
        XCTAssertGreaterThan(KanyuV6.Typography.calloutLineSpacing,
                             KanyuV6.Typography.captionLineSpacing)
    }

    func testPriorBatchTokens() {
        // 前批令牌原值未动：702 海报宽 540、
        // 699 禁用变暗 0.55、695 染色底 0.13
        // 与缩放下限 0.85、704 无新令牌
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Metric.disabledOpacity, 0.55,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.tintFillOpacity, 0.13,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
    }

    func testPaletteUnchanged() {
        // 705 只令牌化等值裸值、补转换/触觉/
        // 失败提示，零色值，紫微恒紫、奇门恒棕
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
