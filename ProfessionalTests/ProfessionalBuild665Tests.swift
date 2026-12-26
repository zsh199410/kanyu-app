import XCTest
@testable import Kanyu

final class ProfessionalBuild665Tests: XCTestCase {
    // 665 UI 第三轮：Poster/Backup/Ask 页面外壳令牌（期望手算）
    func testChromeTokens() {
        // 节间距 spaceM=16，页边距 pageInset=20（与首页/五屏同一把尺）
        XCTAssertEqual(KanyuV6.Metric.spaceM, 16)
        XCTAssertEqual(KanyuV6.Metric.pageInset, 20)
        // Ask 卡片圆角 cardRadius=18（与 kyCard 一致），
        // Poster 预览图内圆角 innerRadius=12
        XCTAssertEqual(KanyuV6.Metric.cardRadius, 20) // 676 圆角阶梯
        XCTAssertEqual(KanyuV6.Metric.innerRadius, 14) // 676 圆角阶梯
        // 圆角层级：内 12 < 卡 18
        XCTAssertLessThan(KanyuV6.Metric.innerRadius,
                          KanyuV6.Metric.cardRadius)
    }
}
