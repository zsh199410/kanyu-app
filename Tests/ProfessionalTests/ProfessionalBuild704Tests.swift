import XCTest
@testable import Kanyu

final class ProfessionalBuild704Tests: XCTestCase {
    // 704 UI 第二十九批：全仓真残余复扫
    // 长拼接（≥5 段）拆 joined() 防 type-check
    // 超时、导出写临时文件失败不再静默（人物/
    // 测量记录/前瞻登记/全家盘海报）、纯界面
    // 字面量与无障碍标签繁简转换补齐（数据
    // 原文、人名、引擎串不转，零色值、无新令牌）
    func testExportNoticeTokens() {
        // 导出失败提示与卡片内距 16、行距 12
        // 构成页边距 20（12+8，手算）；最小
        // 热区 44 与内距差 28（44-16，手算）
        XCTAssertEqual(KanyuV6.Metric.pageInset,
                       KanyuV6.Metric.rowGap
                       + KanyuV6.Metric.spaceS)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget
                       - KanyuV6.Metric.cardInset, 28)
        XCTAssertEqual(KanyuV6.Metric.spaceM, 16)
    }

    func testConcatSplitTokens() {
        // 拆拼接不改版式：卡片圆角 20 大于
        // 内层圆角，间距档原值未动（手算关系，
        // 只守令牌未被本批改动）
        XCTAssertEqual(KanyuV6.Metric.cardRadius, 20)
        XCTAssertGreaterThan(KanyuV6.Metric.cardRadius,
                             KanyuV6.Metric.innerRadius)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
    }

    func testPriorBatchTokens() {
        // 前批令牌原值未动：702 海报宽 540、
        // 699 禁用变暗 0.55、695 染色底 0.13
        // 与缩放下限 0.85
        XCTAssertEqual(KanyuV6.Metric.posterWidth, 540)
        XCTAssertEqual(KanyuV6.Metric.disabledOpacity, 0.55,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.tintFillOpacity, 0.13,
                       accuracy: 0.0001)
        XCTAssertEqual(KanyuV6.Metric.minimumScaleFactor, 0.85,
                       accuracy: 0.0001)
    }

    func testPaletteUnchanged() {
        // 704 只拆拼接、补失败提示与标签转换，
        // 零色值，紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
