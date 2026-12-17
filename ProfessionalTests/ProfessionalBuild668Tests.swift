import XCTest
@testable import Kanyu

final class ProfessionalBuild668Tests: XCTestCase {
    // 668 UI 第六轮：剩余受保护页外壳令牌（期望手算）
    func testRemainingChromeTokens() {
        // 页边距 pageInset=20（BlindTest/Interpret 由 16 统一）
        XCTAssertEqual(KanyuV6.Metric.pageInset, 20)
        // 节间距 spaceM=16（BlindTest/ChartDepth/Forecast 工具栏/
        // Learning/LuckyGuide/Interpret 由 14 入 8pt 网格）
        XCTAssertEqual(KanyuV6.Metric.spaceM, 16)
        // Backtest 节间距 rowGap=12（原 12 仅令牌化、值不变）
        XCTAssertEqual(KanyuV6.Metric.rowGap, 12)
        // 间距阶梯：[4,8,12,16,24,32]，rowGap 在阶梯内
        XCTAssertEqual(KanyuV6.Metric.spacingScale,
                       [4, 8, 12, 16, 24, 32])
        XCTAssertTrue(KanyuV6.Metric.spacingScale
            .contains(KanyuV6.Metric.rowGap))
    }
}
