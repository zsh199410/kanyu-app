import XCTest
@testable import Kanyu

final class ProfessionalBuild703Tests: XCTestCase {
    // 703 UI 第二十八批：系统面与未覆盖页
    // 通知标题/正文与开关繁简转换、通知权限
    // 被拒时明示并给去系统设置入口、人物导入
    // 失败不再静默、资料报告归档/备份自检/
    // 性能记录/离线古籍智库四整面界面标签
    // scriptConverted（数据原文、人名、检索词、
    // 古籍原文不转，零色值、无新令牌）
    func testNotificationSurfaceTokens() {
        // 去系统设置按钮最小高 44 与卡片内距
        // 16 之差 28（44-16，手算）；页边距
        // 20 为行距 12 加间距 8（12+8，手算）
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget, 44)
        XCTAssertEqual(KanyuV6.Metric.minimumHitTarget
                       - KanyuV6.Metric.cardInset, 28)
        XCTAssertEqual(KanyuV6.Metric.pageInset,
                       KanyuV6.Metric.rowGap
                       + KanyuV6.Metric.spaceS)
    }

    func testArchiveAndCheckTokens() {
        // 归档胶囊横内距与徽章同令牌；卡片
        // 圆角 20 与内层圆角差为间距档
        // （手算关系，只守令牌未被本批改动）
        XCTAssertEqual(KanyuV6.Metric.cardRadius, 20)
        XCTAssertGreaterThan(KanyuV6.Metric.cardRadius,
                             KanyuV6.Metric.innerRadius)
        XCTAssertEqual(KanyuV6.Metric.spaceM, 16)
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
        // 703 只补系统面与四整面标签转换，
        // 零色值，紫微恒紫、奇门恒棕未动
        XCTAssertEqual(KanyuV6.Hex.paper, 0xF6F1E6)
        XCTAssertEqual(KanyuV6.Hex.ink, 0x2B2723)
        XCTAssertEqual(KanyuV6.Hex.indigo, 0x1F4959)
        XCTAssertEqual(KanyuV6.Hex.cinnabar, 0x9A2A22)
        XCTAssertEqual(KanyuV6.Hex.bronze, 0x9E782F)
    }
}
