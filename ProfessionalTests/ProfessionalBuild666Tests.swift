import XCTest
@testable import Kanyu

final class ProfessionalBuild666Tests: XCTestCase {
    // 666 UI 第四轮：Palm/People/ReportCenter/PosterEditor/Almanac
    // 页面外壳令牌（期望手算）
    func testChromeTokens() {
        // 页边距 pageInset=20（Palm/People 由 16 统一到 20，
        // 与首页/五屏/Backup 同一把尺）
        XCTAssertEqual(KanyuV6.Metric.pageInset, 20)
        // 节间距 spaceM=16（Palm 海报页 LazyVStack）
        XCTAssertEqual(KanyuV6.Metric.spaceM, 16)
        // 内圆角 innerRadius=12（报告中心卡/海报编辑预览/黄历卡，
        // 值不变仅令牌化）
        XCTAssertEqual(KanyuV6.Metric.innerRadius, 14) // 676 圆角阶梯
        // 间距阶梯含 spaceM：[4,8,12,16,24,32]
        XCTAssertEqual(KanyuV6.Metric.spacingScale,
                       [4, 8, 12, 16, 24, 32])
    }
}
